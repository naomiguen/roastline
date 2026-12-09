import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roastline/data.dart';
import 'package:roastline/database.dart';
import 'package:roastline/pengingat.dart';
import 'package:roastline/screens/dashboard_screen.dart';
import 'package:roastline/screens/detail_tugas_screen.dart';
import 'package:roastline/screens/form_tugas_screen.dart';
import 'package:roastline/screens/jadwal_screen.dart';
import 'package:roastline/screens/login_screen.dart';
import 'package:roastline/screens/notifikasi_screen.dart';
import 'package:roastline/screens/riwayat_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Test tidak tersambung ke Supabase, jadi data contoh diisi langsung
// ke variabel global. Yang dites: logika di data.dart dan tampilan
// halaman yang tidak butuh database.

List<Tugas> contohTugas() {
  DateTime sekarang = DateTime.now();
  return [
    Tugas(
      id: 'a',
      judul: 'Laporan Praktikum Fisika',
      mataKuliah: 'Fisika Dasar',
      deadline: sekarang.subtract(const Duration(hours: 5)),
      catatan: 'Bab 3 & 4',
    ),
    Tugas(
      id: 'b',
      judul: 'Kuis Online Basis Data',
      mataKuliah: 'Basis Data',
      deadline: sekarang.add(const Duration(hours: 3)),
    ),
    Tugas(
      id: 'c',
      judul: 'Resume Jurnal',
      mataKuliah: 'Metodologi Penelitian',
      deadline: sekarang.add(const Duration(days: 9)),
    ),
    Tugas(
      id: 'd',
      judul: 'Latihan Soal Kalkulus',
      mataKuliah: 'Kalkulus',
      deadline: sekarang.subtract(const Duration(days: 1)),
      selesai: true,
      waktuSelesai: sekarang.subtract(const Duration(days: 1, hours: 2)),
    ),
  ];
}

List<Notifikasi> contohNotifikasi() {
  return [
    Notifikasi(
      id: '1',
      idTugas: 'b',
      pesan: '6 JAM buat "Kuis Online Basis Data". TUTUP HP-NYA, KERJAKAN.',
      jenis: 'reminder_6h',
      waktu: DateTime.now(),
    ),
    Notifikasi(
      id: '2',
      idTugas: 'd',
      pesan: 'Mantap, "Latihan Soal Kalkulus" ditandai selesai.',
      jenis: 'completed',
      waktu: DateTime.now(),
      sudahDibaca: true,
    ),
  ];
}

// Layar dibuat 480 dp karena huruf di font bawaan test jauh lebih lebar
// dari font asli, jadi di layar 360 dp teks pendek pun bisa terpotong.
Future<void> bukaHalaman(WidgetTester tester, Widget halaman) async {
  tester.view.physicalSize = const Size(1440, 3000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: halaman));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  // Data global dikembalikan ke awal sebelum setiap test supaya
  // test tidak saling mempengaruhi.
  setUp(() {
    daftarTugas = contohTugas();
    daftarNotifikasi = contohNotifikasi();
    namaPengguna = 'Andi Pratama';
    emailPengguna = 'andi@email.com';
    emailDiingat = '';
  });

  group('Data', () {
    test('status tugas sesuai sisa waktunya', () {
      DateTime sekarang = DateTime.now();
      Tugas tugas = Tugas(judul: 'A', mataKuliah: 'B', deadline: sekarang);

      tugas.deadline = sekarang.subtract(const Duration(hours: 1));
      expect(statusTugas(tugas), 'TELAT');
      tugas.deadline = sekarang.add(const Duration(hours: 2));
      expect(statusTugas(tugas), 'KRITIS');
      tugas.deadline = sekarang.add(const Duration(hours: 30));
      expect(statusTugas(tugas), 'SEDANG');
      tugas.deadline = sekarang.add(const Duration(days: 5));
      expect(statusTugas(tugas), 'SANTAI');
      tugas.selesai = true;
      expect(statusTugas(tugas), 'SELESAI');
    });

    test('kalimat roast tidak kosong dan tetap untuk nomor yang sama', () {
      for (String status in ['TELAT', 'KRITIS', 'SEDANG', 'SANTAI']) {
        expect(kalimatRoast(status, 7), isNotEmpty);
        expect(kalimatRoast(status, 7), kalimatRoast(status, 7));
      }
    });

    test('tugas aktif urut dari deadline terdekat, tanpa yang selesai', () {
      List<Tugas> aktif = tugasAktif();
      expect(aktif.length, 3);
      for (int i = 1; i < aktif.length; i++) {
        expect(aktif[i - 1].deadline.isBefore(aktif[i].deadline), isTrue);
      }
    });

    test('tanggal panjang pakai nama hari & bulan Indonesia', () {
      expect(
        formatTanggalPanjang(DateTime(2026, 10, 24)),
        'Sabtu, 24 Oktober 2026',
      );
      expect(
        formatTanggalPanjang(DateTime(2026, 10, 19)),
        'Senin, 19 Oktober 2026',
      );
    });

    test('inisial dan nama depan', () {
      expect(inisial('Andi Pratama'), 'AP');
      expect(inisial('budi'), 'B');
      expect(inisial(''), '?');
      expect(namaDepan('Andi Pratama'), 'Andi');
    });

    test('baris tabel tasks jadi Tugas dan sebaliknya', () {
      Tugas tugas = Tugas.dariMap({
        'id_tasks': 'x1',
        'title': 'Makalah',
        'course': 'Pancasila',
        'deadline': '2026-10-24T15:59:00Z',
        'notes': null,
        'is_completed': false,
        'completed_at': null,
        'created_at': '2026-10-20T01:00:00Z',
      });
      expect(tugas.id, 'x1');
      expect(tugas.catatan, '');
      expect(tugas.selesai, isFalse);
      // Disimpan pakai UTC, ditampilkan pakai jam HP.
      expect(tugas.deadline.isUtc, isFalse);
      expect(tugas.keMap()['deadline'], '2026-10-24T15:59:00.000Z');
      expect(tugas.keMap()['title'], 'Makalah');
    });

    test('baris tabel notifications jadi Notifikasi', () {
      Notifikasi notifikasi = Notifikasi.dariMap({
        'id_notification': 'n1',
        'id_tasks': null,
        'message': 'Halo',
        'kind': 'push',
        'is_read': false,
        'created_at': '2026-10-24T01:00:00Z',
      });
      expect(notifikasi.jenis, 'push');
      expect(notifikasi.idTugas, isNull);
      expect(notifikasi.sudahDibaca, isFalse);
    });

    test('cek notifikasi yang sudah ada dan yang belum dibaca', () {
      expect(sudahAdaNotifikasi('b', 'reminder_6h'), isTrue);
      expect(sudahAdaNotifikasi('b', 'reminder_1h'), isFalse);
      expect(jumlahBelumDibaca(), 1);
    });

    test('pengingat: 5 waktu, pesannya menyebut judul tugas', () {
      expect(daftarPengingat.length, 5);
      for (Pengingat pengingat in daftarPengingat) {
        expect(pesanPengingat(pengingat, 'Makalah'), contains('Makalah'));
      }
      // Urut dari yang paling jauh sebelum deadline.
      for (int i = 1; i < daftarPengingat.length; i++) {
        expect(
          daftarPengingat[i - 1].sebelumDeadline >
              daftarPengingat[i].sebelumDeadline,
          isTrue,
        );
      }
    });

    test('pesan error Supabase jadi bahasa Indonesia', () {
      expect(
        pesanError(const AuthException('x', code: 'invalid_credentials')),
        'Email atau password salah',
      );
      expect(
        pesanError(const AuthException('x', code: 'user_already_exists')),
        'Email sudah terdaftar',
      );
      expect(
        pesanError(Exception('SocketException: Failed host lookup')),
        'Tidak bisa terhubung ke server. Cek koneksi internet.',
      );
    });
  });

  group('Tampilan', () {
    testWidgets('Login: form kosong tidak bisa masuk', (tester) async {
      await bukaHalaman(tester, const LoginScreen());
      await tap(tester, find.text('Masuk Sekarang'));

      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Password wajib diisi'), findsOneWidget);
    });

    testWidgets('Login ke Daftar lalu kembali', (tester) async {
      await bukaHalaman(tester, const LoginScreen());
      await tap(tester, find.text('Daftar'));
      expect(find.text('Daftar Akun Baru'), findsOneWidget);

      await tap(tester, find.text('Daftar Sekarang'));
      expect(find.text('Nama wajib diisi'), findsOneWidget);

      await tap(tester, find.text('Masuk'));
      expect(find.text('Masuk Akun'), findsOneWidget);
    });

    testWidgets('Login ke Lupa Password', (tester) async {
      await bukaHalaman(tester, const LoginScreen());
      await tap(tester, find.text('Lupa password?'));
      expect(find.text('Lupa Password?'), findsOneWidget);

      await tap(tester, find.text('Kirim Link Reset'));
      expect(find.text('Email wajib diisi'), findsOneWidget);
    });

    testWidgets('Dashboard: sapaan, statistik, dan tugas terdekat', (
      tester,
    ) async {
      await bukaHalaman(tester, const DashboardScreen());

      expect(find.text('Hai, Andi!'), findsOneWidget);
      expect(find.text('1 dari 4 selesai'), findsOneWidget);
      expect(find.text('Kuis Online Basis Data'), findsOneWidget);
      // Tugas yang sudah selesai tidak masuk "Tugas Terdekat".
      expect(find.text('Latihan Soal Kalkulus'), findsNothing);
      // Lonceng notifikasi, angkanya = 1 notifikasi belum dibaca.
      expect(find.byTooltip('Notifikasi'), findsOneWidget);
    });

    testWidgets('Jadwal: tugas dikelompokkan, tanpa yang selesai', (
      tester,
    ) async {
      await bukaHalaman(tester, const JadwalScreen(dariMenu: true));

      expect(find.text('Terlambat'), findsOneWidget);
      expect(find.text('Akan Datang'), findsOneWidget);
      expect(find.text('Latihan Soal Kalkulus'), findsNothing);
    });

    testWidgets('Riwayat: cuma tugas yang sudah selesai', (tester) async {
      await bukaHalaman(tester, const RiwayatScreen());

      expect(find.text('1 tugas sudah kamu selesaikan'), findsOneWidget);
      expect(find.text('Latihan Soal Kalkulus'), findsOneWidget);
      expect(find.text('Kuis Online Basis Data'), findsNothing);
    });

    testWidgets('Notifikasi: dibuka langsung ditandai dibaca', (tester) async {
      expect(jumlahBelumDibaca(), 1);
      await bukaHalaman(tester, const NotifikasiScreen());

      expect(find.textContaining('TUTUP HP-NYA'), findsOneWidget);
      expect(jumlahBelumDibaca(), 0);
      // Di test tidak ada database, jadi muncul SnackBar gagal simpan.
      // Ditunggu sampai SnackBar-nya hilang supaya timer-nya selesai.
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('Form tugas: kolom kosong ditolak', (tester) async {
      await bukaHalaman(tester, const FormTugasScreen());
      await tap(tester, find.text('Simpan Tugas'));

      expect(find.text('Nama tugas wajib diisi'), findsOneWidget);
      expect(find.text('Tanggal dan jam deadline wajib diisi'), findsOneWidget);
    });

    testWidgets('Form tugas mode edit terisi data lama', (tester) async {
      await bukaHalaman(tester, FormTugasScreen(tugas: daftarTugas[0]));

      expect(find.text('Edit Tugas'), findsOneWidget);
      expect(find.text('Laporan Praktikum Fisika'), findsOneWidget);
    });

    testWidgets('Detail tugas yang telat', (tester) async {
      await bukaHalaman(tester, DetailTugasScreen(tugas: daftarTugas[0]));

      expect(find.text('SUDAH TELAT'), findsOneWidget);
      expect(find.text('Tandai Selesai'), findsOneWidget);
      // Halaman ditutup supaya Timer hitung mundurnya berhenti.
      await tester.pumpWidget(Container());
    });
  });
}
