import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data.dart';
import 'pengingat.dart';

// Semua yang berhubungan dengan Supabase ada di sini: akun (login, daftar,
// reset password), tabel profiles, tasks, dan notifications.

// Pintu masuk ke Supabase. Baru boleh dipakai setelah mulaiSupabase().
final supabase = Supabase.instance.client;

// Link di email (reset password & konfirmasi daftar) yang membuka aplikasi
// ini. Harus sama dengan intent-filter di AndroidManifest.xml dan
// Redirect URLs di Supabase.
const String linkAplikasi = 'io.supabase.roastline://login-callback/';

// Baca alamat & kunci dari assets/env.json, lalu sambungkan ke Supabase.
// Hasilnya pesan error, atau null kalau berhasil.
Future<String?> mulaiSupabase() async {
  try {
    String isiFile = await rootBundle.loadString('assets/env.json');
    Map<String, dynamic> env = jsonDecode(isiFile);
    await Supabase.initialize(
      url: env['SUPABASE_URL'],
      publishableKey: env['SUPABASE_ANON_KEY'],
    );
    return null;
  } catch (e) {
    return 'Cek isi assets/env.json dan koneksi internet.\n$e';
  }
}

// id pengguna yang sedang login (kolom id_profile di semua tabel).
String get idPengguna => supabase.auth.currentUser!.id;

// Ubah error dari Supabase jadi pesan bahasa Indonesia buat SnackBar.
String pesanError(Object error) {
  if (error is AuthException) {
    if (error.code == 'invalid_credentials') {
      return 'Email atau password salah';
    }
    if (error.code == 'email_not_confirmed') {
      return 'Email belum dikonfirmasi. Cek inbox kamu dulu.';
    }
    if (error.code == 'user_already_exists') {
      return 'Email sudah terdaftar';
    }
    if (error.code == 'same_password') {
      return 'Password baru tidak boleh sama dengan yang lama';
    }
    if (error.code == 'over_email_send_rate_limit') {
      return 'Terlalu sering, coba lagi beberapa menit lagi';
    }
  }
  String teks = error.toString();
  if (teks.contains('SocketException') ||
      teks.contains('ClientException') ||
      teks.contains('Failed host lookup')) {
    return 'Tidak bisa terhubung ke server. Cek koneksi internet.';
  }
  if (error is AuthException) {
    return error.message;
  }
  return 'Terjadi kesalahan: $teks';
}

// Bagian akun: daftar, login, logout, reset & ganti password.

// Daftar akun baru. Nama disimpan di metadata, lalu trigger di database
// otomatis membuat barisnya di tabel profiles.
// Hasilnya true kalau langsung login (konfirmasi email dimatikan).
Future<bool> daftarAkun(String nama, String email, String password) async {
  AuthResponse respon = await supabase.auth.signUp(
    email: email,
    password: password,
    data: {'full_name': nama},
    // Link konfirmasi di email membuka aplikasi, bukan halaman web.
    emailRedirectTo: linkAplikasi,
  );
  return respon.session != null;
}

Future<void> masuk(String email, String password) async {
  await supabase.auth.signInWithPassword(email: email, password: password);
}

// Logout: pengingat di HP dibatalkan dan data di memori dikosongkan.
Future<void> keluarAkun() async {
  await batalkanSemuaPengingat();
  namaPengguna = '';
  emailPengguna = '';
  daftarTugas = [];
  daftarNotifikasi = [];
  try {
    await supabase.auth.signOut();
  } catch (_) {
    // Sesi di HP tetap dihapus walaupun internet mati, jadi aman diabaikan.
  }
}

// Kirim email berisi link reset. Link-nya membuka aplikasi lagi,
// lalu main.dart membuka halaman Password Baru.
Future<void> kirimLinkReset(String email) async {
  await supabase.auth.resetPasswordForEmail(email, redirectTo: linkAplikasi);
}

// Dipakai di halaman Password Baru dan menu Ganti Password.
Future<void> gantiPassword(String passwordBaru) async {
  await supabase.auth.updateUser(UserAttributes(password: passwordBaru));
}

// Hapus akun lewat fungsi hapus_akun di Supabase (lihat schema.sql).
// Profil, tugas, dan notifikasinya ikut terhapus di database, lalu sesi
// di HP dibersihkan seperti logout.
Future<void> hapusAkun() async {
  await supabase.rpc('hapus_akun');
  await keluarAkun();
}

// Bagian profil (tabel profiles).

Future<void> muatProfil() async {
  User user = supabase.auth.currentUser!;
  Map<String, dynamic>? baris = await supabase
      .from('profiles')
      .select()
      .eq('id_profile', user.id)
      .maybeSingle();
  // Kalau barisnya belum ada, pakai data dari akun login.
  namaPengguna = baris?['full_name'] ?? user.userMetadata?['full_name'] ?? '';
  emailPengguna = baris?['email'] ?? user.email ?? '';
}

Future<void> simpanNama(String nama) async {
  await supabase
      .from('profiles')
      .update({'full_name': nama})
      .eq('id_profile', idPengguna);
  namaPengguna = nama;
}

// Bagian tugas (tabel tasks).

// Ambil semua tugas milik pengguna, urut dari deadline terdekat.
Future<void> muatTugas() async {
  List<Map<String, dynamic>> semuaBaris = await supabase
      .from('tasks')
      .select()
      .eq('id_profile', idPengguna)
      .order('deadline');
  List<Tugas> hasil = [];
  for (Map<String, dynamic> baris in semuaBaris) {
    hasil.add(Tugas.dariMap(baris));
  }
  daftarTugas = hasil;
}

// Simpan tugas baru, catat notifikasinya, lalu jadwalkan pengingatnya.
Future<void> tambahTugas(Tugas tugas) async {
  Map<String, dynamic> isi = tugas.keMap();
  isi['id_profile'] = idPengguna;
  // select().single() = minta baris yang baru disimpan (sudah ada id-nya).
  Map<String, dynamic> baris = await supabase
      .from('tasks')
      .insert(isi)
      .select()
      .single();
  Tugas tugasBaru = Tugas.dariMap(baris);
  daftarTugas.add(tugasBaru);

  await tambahNotifikasi(
    'Tugas baru ditambahkan: ${tugasBaru.judul}',
    'task_added',
    idTugas: tugasBaru.id,
  );
  await jadwalkanPengingat(tugasBaru);
}

// Simpan hasil edit. Data di memori baru diubah setelah database berhasil.
Future<void> ubahTugas(Tugas tugas, Tugas dataBaru) async {
  await supabase
      .from('tasks')
      .update(dataBaru.keMap())
      .eq('id_tasks', tugas.id!);
  tugas.judul = dataBaru.judul;
  tugas.mataKuliah = dataBaru.mataKuliah;
  tugas.deadline = dataBaru.deadline;
  tugas.catatan = dataBaru.catatan;
  // Deadline bisa berubah, jadi pengingatnya dijadwalkan ulang.
  await jadwalkanPengingat(tugas);
}

// Dipakai untuk "Tandai Selesai" dan "Batalkan Selesai".
Future<void> ubahStatusSelesai(Tugas tugas) async {
  bool selesai = !tugas.selesai;
  DateTime? waktuSelesai;
  if (selesai) {
    waktuSelesai = DateTime.now();
  }
  await supabase
      .from('tasks')
      .update({
        'is_completed': selesai,
        'completed_at': waktuSelesai?.toUtc().toIso8601String(),
      })
      .eq('id_tasks', tugas.id!);
  tugas.selesai = selesai;
  tugas.waktuSelesai = waktuSelesai;

  if (selesai) {
    await batalkanPengingat(tugas);
    await tambahNotifikasi(
      'Mantap, "${tugas.judul}" ditandai selesai.',
      'completed',
      idTugas: tugas.id,
    );
  } else {
    await jadwalkanPengingat(tugas);
  }
}

// Notifikasi milik tugas ini ikut terhapus otomatis di database
// (on delete cascade), jadi di memori juga dibuang.
Future<void> hapusTugas(Tugas tugas) async {
  await supabase.from('tasks').delete().eq('id_tasks', tugas.id!);
  daftarTugas.remove(tugas);
  daftarNotifikasi.removeWhere((notifikasi) => notifikasi.idTugas == tugas.id);
  await batalkanPengingat(tugas);
}

// Bagian notifikasi (tabel notifications).

// Ambil 100 notifikasi terbaru, yang paling baru di atas.
Future<void> muatNotifikasi() async {
  List<Map<String, dynamic>> semuaBaris = await supabase
      .from('notifications')
      .select()
      .eq('id_profile', idPengguna)
      .order('created_at', ascending: false)
      .limit(100);
  List<Notifikasi> hasil = [];
  for (Map<String, dynamic> baris in semuaBaris) {
    hasil.add(Notifikasi.dariMap(baris));
  }
  daftarNotifikasi = hasil;
}

// Simpan notifikasi baru dan taruh di paling atas daftar.
Future<void> tambahNotifikasi(
  String pesan,
  String jenis, {
  String? idTugas,
}) async {
  if (idTugas != null && sudahAdaNotifikasi(idTugas, jenis)) {
    return;
  }
  try {
    Map<String, dynamic> baris = await supabase
        .from('notifications')
        .insert({
          'id_profile': idPengguna,
          'id_tasks': idTugas,
          'message': pesan,
          'kind': jenis,
        })
        .select()
        .single();
    daftarNotifikasi.insert(0, Notifikasi.dariMap(baris));
  } catch (_) {
    // Gagal mencatat notifikasi (misal sudah pernah dicatat) tidak boleh
    // menggagalkan proses utamanya. Contoh: tugas sudah tersimpan, jangan
    // sampai muncul pesan gagal lalu tugasnya tersimpan dua kali.
  }
}

// Dipanggil saat halaman Notifikasi dibuka.
Future<void> tandaiSemuaDibaca() async {
  for (Notifikasi notifikasi in daftarNotifikasi) {
    notifikasi.sudahDibaca = true;
  }
  await supabase
      .from('notifications')
      .update({'is_read': true})
      .eq('id_profile', idPengguna)
      .eq('is_read', false);
}

// Pengingat yang waktunya sudah lewat dicatat ke halaman Notifikasi.
// Ini juga menangkap pengingat yang muncul saat aplikasi ditutup.
Future<void> catatPengingatTerlewat() async {
  DateTime sekarang = DateTime.now();
  for (Tugas tugas in tugasAktif()) {
    for (Pengingat pengingat in daftarPengingat) {
      DateTime waktu = tugas.deadline.subtract(pengingat.sebelumDeadline);
      bool sudahLewat = waktu.isBefore(sekarang);
      // Pengingat sebelum tugasnya dibuat tidak dicatat. Contoh: tugas
      // dibuat 3 jam sebelum deadline, jadi pengingat H-24 & H-6 dilewati.
      bool setelahDibuat = tugas.dibuat == null || waktu.isAfter(tugas.dibuat!);
      if (sudahLewat && setelahDibuat) {
        await tambahNotifikasi(
          pesanPengingat(pengingat, tugas.judul),
          pengingat.jenis,
          idTugas: tugas.id,
        );
      }
    }
  }
}

// Dipanggil saat Home dibuka, aplikasi dibuka lagi, atau layar ditarik
// ke bawah (refresh).
Future<void> muatSemuaData() async {
  await muatProfil();
  await muatTugas();
  await muatNotifikasi();
  await catatPengingatTerlewat();
  for (Tugas tugas in tugasAktif()) {
    await jadwalkanPengingat(tugas);
  }
}
