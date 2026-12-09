// Bentuk data satu tugas kuliah (satu baris di tabel tasks).
class Tugas {
  // id_tasks dari database. null kalau tugasnya belum disimpan.
  String? id;
  String judul;
  String mataKuliah;
  DateTime deadline;
  String catatan;
  bool selesai;
  // Kapan ditandai selesai. null kalau belum selesai.
  DateTime? waktuSelesai;
  // Kapan tugas dibuat, dipakai buat ngecek pengingat yang terlewat.
  DateTime? dibuat;

  Tugas({
    this.id,
    required this.judul,
    required this.mataKuliah,
    required this.deadline,
    this.catatan = '',
    this.selesai = false,
    this.waktuSelesai,
    this.dibuat,
  });

  // Ubah satu baris dari tabel tasks jadi objek Tugas.
  // Waktu di database pakai UTC, jadi diubah dulu ke jam HP (toLocal).
  factory Tugas.dariMap(Map<String, dynamic> baris) {
    return Tugas(
      id: baris['id_tasks'],
      judul: baris['title'] ?? '',
      mataKuliah: baris['course'] ?? '',
      deadline: DateTime.parse(baris['deadline']).toLocal(),
      catatan: baris['notes'] ?? '',
      selesai: baris['is_completed'] ?? false,
      waktuSelesai: baris['completed_at'] == null
          ? null
          : DateTime.parse(baris['completed_at']).toLocal(),
      dibuat: baris['created_at'] == null
          ? null
          : DateTime.parse(baris['created_at']).toLocal(),
    );
  }

  // Kebalikannya: kolom-kolom yang dikirim ke tabel tasks saat simpan.
  Map<String, dynamic> keMap() {
    return {
      'title': judul,
      'course': mataKuliah,
      'deadline': deadline.toUtc().toIso8601String(),
      'notes': catatan,
    };
  }
}

// Bentuk data satu notifikasi (satu baris di tabel notifications).
class Notifikasi {
  String id;
  // Tugas yang dibahas notifikasi ini. null untuk push dari Firebase.
  String? idTugas;
  String pesan;
  // Jenis: task_added, completed, reminder_24h, reminder_6h, reminder_1h,
  // due, overdue, atau push.
  String jenis;
  DateTime waktu;
  bool sudahDibaca;

  Notifikasi({
    required this.id,
    this.idTugas,
    required this.pesan,
    required this.jenis,
    required this.waktu,
    this.sudahDibaca = false,
  });

  factory Notifikasi.dariMap(Map<String, dynamic> baris) {
    return Notifikasi(
      id: baris['id_notification'],
      idTugas: baris['id_tasks'],
      pesan: baris['message'] ?? '',
      jenis: baris['kind'] ?? 'info',
      waktu: DateTime.parse(baris['created_at']).toLocal(),
      sudahDibaca: baris['is_read'] ?? false,
    );
  }
}

// Pengguna yang sedang login. Diisi dari tabel profiles setelah login.
String namaPengguna = '';
String emailPengguna = '';

// Diisi saat login kalau "Ingat saya" dicentang.
String emailDiingat = '';

// Tempat nyimpen tugas & notifikasi yang sudah diambil dari database.
List<Tugas> daftarTugas = [];
List<Notifikasi> daftarNotifikasi = [];

// Cek notifikasi jenis ini untuk tugas ini sudah pernah dicatat atau belum,
// supaya pengingat yang sama tidak muncul dua kali.
bool sudahAdaNotifikasi(String idTugas, String jenis) {
  for (Notifikasi notifikasi in daftarNotifikasi) {
    if (notifikasi.idTugas == idTugas && notifikasi.jenis == jenis) {
      return true;
    }
  }
  return false;
}

// Dipakai buat angka merah di lonceng notifikasi (halaman Utama).
int jumlahBelumDibaca() {
  int jumlah = 0;
  for (Notifikasi notifikasi in daftarNotifikasi) {
    if (!notifikasi.sudahDibaca) {
      jumlah++;
    }
  }
  return jumlah;
}

// Tugas yang belum selesai, diurutkan dari deadline paling dekat.
// Tugas yang sudah telat otomatis ada di paling atas.
List<Tugas> tugasAktif() {
  List<Tugas> hasil = [];
  for (Tugas tugas in daftarTugas) {
    if (!tugas.selesai) {
      hasil.add(tugas);
    }
  }
  hasil.sort((a, b) => a.deadline.compareTo(b.deadline));
  return hasil;
}

// TELAT = deadline sudah lewat, KRITIS = kurang dari 6 jam,
// SEDANG = kurang dari 2 hari, SANTAI = masih lebih lama dari itu.
String statusTugas(Tugas tugas) {
  if (tugas.selesai) {
    return 'SELESAI';
  }
  Duration sisa = tugas.deadline.difference(DateTime.now());
  if (sisa.isNegative) {
    return 'TELAT';
  }
  if (sisa.inHours < 6) {
    return 'KRITIS';
  }
  if (sisa.inDays < 2) {
    return 'SEDANG';
  }
  return 'SANTAI';
}

// Kalimat roast sesuai status tugas. [nomor] menentukan kalimat yang dipilih,
// jadi nomor yang sama selalu menghasilkan kalimat yang sama.
String kalimatRoast(String status, int nomor) {
  List<String> kalimat;
  if (status == 'TELAT') {
    kalimat = [
      'KAMU TELAT. LAGI. MEMALUKAN.',
      'DEADLINE LEWAT, OTAKMU KEMANA?',
      'SELAMAT, KAMU GAGAL LAGI.',
      'NGUMPULIN KAPAN? TAHUN DEPAN?',
      'MALES BANGET SIH JADI ORANG.',
    ];
  } else if (status == 'KRITIS') {
    kalimat = [
      'KERJAKAN TUGASMU, BUKAN NGELAMUN.',
      'WAKTU HABIS, MASIH REBAHAN?',
      'PANIK? MAKANYA JANGAN NUNDA.',
      'GERAK SEKARANG, JANGAN CENGENG.',
      'MASIH SEMPET SCROLL? SERIUS?',
    ];
  } else if (status == 'SEDANG') {
    kalimat = [
      'JANGAN BERMALAS-MALASAN, KAUM REBAHAN.',
      'MULAI SEKARANG ATAU NYESEL.',
      'NANTI NANTI TERUS, KAPAN KELARNYA?',
      'TUGAS NGGAK KELAR SENDIRI, GENIUS.',
      'CICIL SEKARANG, JANGAN SOK SANTAI.',
    ];
  } else {
    kalimat = [
      'MULAI DARI SEKARANG, JANGAN SOK SIBUK.',
      'SANTAI BOLEH, MALES JANGAN.',
      'WAKTU BANYAK BUKAN BUAT REBAHAN.',
      'JANGAN TUNGGU MEPET, PEMALAS.',
      'KERJAKAN DIKIT, BIAR NGGAK NANGIS NANTI.',
    ];
  }
  // Sisa bagi (%) biar nomor berapa pun tetap masuk urutan list.
  return kalimat[nomor % kalimat.length];
}

List<String> namaBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

// weekday di Dart: Senin = 1, Minggu = 7, jadi urutannya mulai Senin.
List<String> namaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

// Contoh: "Sabtu, 24 Oktober 2026". Dipakai di bawah sapaan Dashboard.
String formatTanggalPanjang(DateTime waktu) {
  String hari = namaHari[waktu.weekday - 1];
  String bulan = namaBulan[waktu.month - 1];
  return '$hari, ${waktu.day} $bulan ${waktu.year}';
}

// Contoh: "15 Okt 2026". Nama bulan pendek diambil 3 huruf pertama.
String formatTanggalPendek(DateTime waktu) {
  String bulan = namaBulan[waktu.month - 1].substring(0, 3);
  return '${waktu.day} $bulan ${waktu.year}';
}

// Contoh: "15 Okt 2026, 23:59".
String formatTanggal(DateTime waktu) {
  String jam = waktu.hour.toString().padLeft(2, '0');
  String menit = waktu.minute.toString().padLeft(2, '0');
  return '${formatTanggalPendek(waktu)}, $jam:$menit';
}

// Contoh: "3 jam lagi" atau "Telat 2 hari".
String sisaWaktu(DateTime deadline) {
  Duration sisa = deadline.difference(DateTime.now());
  // Minus berarti deadline-nya udah lewat.
  if (sisa.isNegative) {
    Duration lewat = sisa.abs();
    if (lewat.inDays > 0) {
      return 'Telat ${lewat.inDays} hari';
    }
    if (lewat.inHours > 0) {
      return 'Telat ${lewat.inHours} jam';
    }
    return 'Telat ${lewat.inMinutes} menit';
  }
  if (sisa.inDays > 0) {
    return '${sisa.inDays} hari lagi';
  }
  if (sisa.inHours > 0) {
    return '${sisa.inHours} jam lagi';
  }
  if (sisa.inMinutes > 0) {
    return '${sisa.inMinutes} menit lagi';
  }
  return 'Sekarang juga!';
}

// Cek dua waktu ada di tanggal yang sama atau nggak (jamnya diabaikan).
bool samaTanggal(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

// Contoh: "Andi Pratama" menjadi "AP".
String inisial(String nama) {
  List<String> kata = nama.trim().split(' ');
  // Buang yang kosong kalau ada spasi dobel.
  kata.removeWhere((k) => k.isEmpty);
  if (kata.isEmpty) {
    return '?';
  }
  if (kata.length == 1) {
    return kata[0][0].toUpperCase();
  }
  return (kata[0][0] + kata[1][0]).toUpperCase();
}

// Contoh: "Andi Pratama" menjadi "Andi".
String namaDepan(String nama) {
  List<String> kata = nama.trim().split(' ');
  if (kata[0].isEmpty) {
    return 'Kamu';
  }
  return kata[0];
}

// Validasi form. Hasilnya pesan error, atau null kalau isinya benar.
String? cekEmail(String? isi) {
  if (isi == null || isi.trim().isEmpty) {
    return 'Email wajib diisi';
  }
  if (!isi.contains('@')) {
    return 'Format email tidak valid';
  }
  return null;
}

// Dipakai di Daftar, Password Baru, dan Ganti Password.
String? cekPasswordBaru(String? isi) {
  if (isi == null || isi.length < 6) {
    return 'Minimal 6 karakter';
  }
  return null;
}
