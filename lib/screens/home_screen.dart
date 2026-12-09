import 'dart:async';

import 'package:flutter/material.dart';

import '../database.dart';
import '../pengingat.dart';
import '../widgets.dart';
import 'dashboard_screen.dart';
import 'form_tugas_screen.dart';
import 'jadwal_screen.dart';
import 'notifikasi_screen.dart';
import 'profil_screen.dart';
import 'riwayat_screen.dart';

// Kerangka utama setelah login: menu bawah (Utama, Jadwal, Riwayat,
// Profil) dan tombol + di tengah buat nambah tugas.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// WidgetsBindingObserver = biar tahu kapan aplikasi dibuka lagi
// dari background.
class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  // Menu yang lagi dibuka: 0 = Utama, 1 = Jadwal.
  int _menuAktif = 0;
  // true = data dari Supabase belum pernah selesai diambil (loading awal).
  bool _memuat = true;
  // true = lagi ngambil data, jadi jangan ngambil lagi bersamaan.
  bool _sedangMengambil = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    notifikasiDiketuk.addListener(_bukaNotifikasi);
    mintaIzinNotifikasi();
    _muatData();
    // Tiap 1 menit: catat pengingat yang baru lewat, lalu refresh tampilan
    // (sisa waktu & status tugas ikut diperbarui).
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) async {
      try {
        await catatPengingatTerlewat();
      } catch (_) {
        // Gagal (misal internet mati) -> dicoba lagi menit berikutnya.
      }
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    notifikasiDiketuk.removeListener(_bukaNotifikasi);
    _timer?.cancel();
    super.dispose();
  }

  // Aplikasi dibuka lagi (misal habis lihat notifikasi) -> data diperbarui.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _muatData();
    }
  }

  void _muatData() async {
    if (_sedangMengambil) {
      return;
    }
    _sedangMengambil = true;
    try {
      await muatSemuaData();
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
      }
    }
    _sedangMengambil = false;
    if (!mounted) {
      return;
    }
    setState(() {
      _memuat = false;
    });
    // Kalau aplikasi dibuka dari notifikasi, langsung ke halaman Notifikasi.
    _bukaNotifikasi();
  }

  void _bukaNotifikasi() async {
    if (!notifikasiDiketuk.value || _memuat) {
      return;
    }
    notifikasiDiketuk.value = false;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotifikasiScreen()),
    );
    if (mounted) {
      setState(() {});
    }
  }

  // Buka form tambah tugas dari tombol +.
  void _tambahTugas() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const FormTugasScreen()),
    );
    // Setelah kembali, tampilan diperbarui karena ada tugas baru.
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Sengaja tanpa const supaya halaman ikut dibuat ulang setiap
    // HomeScreen diperbarui, jadi data yang tampil selalu terbaru.
    // Urutannya sama dengan nomor di _tombolMenu.
    List<Widget> halaman = [
      DashboardScreen(),
      JadwalScreen(dariMenu: true),
      RiwayatScreen(),
      ProfilScreen(),
    ];

    return Scaffold(
      // Selama data belum ada, tampilkan lingkaran loading.
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : halaman[_menuAktif],
      floatingActionButton: FloatingActionButton(
        onPressed: _tambahTugas,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 28),
      ),
      // centerDocked = tombol + nempel di tengah menu bawah.
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      // Menu bawah, ada lekukan (notch) buat tempat tombol +.
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        height: 62,
        padding: EdgeInsets.zero,
        // Dibagi dua sama lebar: 2 menu kiri & 2 menu kanan, jarak 60
        // di tengah untuk tempat tombol +. Jadi tombol + tetap di tengah.
        child: Row(
          spacing: 60,
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(child: _tombolMenu(0, Icons.home_rounded, 'Utama')),
                  Expanded(
                    child: _tombolMenu(
                      1,
                      Icons.calendar_month_rounded,
                      'Jadwal',
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _tombolMenu(2, Icons.history_rounded, 'Riwayat'),
                  ),
                  Expanded(
                    child: _tombolMenu(3, Icons.person_rounded, 'Profil'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Satu tombol di menu bawah. Yang lagi aktif warnanya maroon.
  Widget _tombolMenu(int nomor, IconData ikon, String label) {
    Color warna = Colors.grey.shade700;
    if (_menuAktif == nomor) {
      warna = Theme.of(context).colorScheme.primary;
    }

    return InkWell(
      onTap: () {
        setState(() {
          _menuAktif = nomor;
        });
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 2,
        children: [
          Icon(ikon, color: warna),
          Text(label, style: TextStyle(color: warna, fontSize: 11)),
        ],
      ),
    );
  }
}
