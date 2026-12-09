import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'database.dart';
import 'pengingat.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/password_baru_screen.dart';

// Kunci Navigator, buat pindah halaman dari luar widget
// (misalnya pas link reset password dari email dibuka).
final navigatorKey = GlobalKey<NavigatorState>();

// Titik awal aplikasi, yang pertama jalan pas app dibuka.
// Pakai async karena harus nunggu Supabase & notifikasi siap dulu.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Sambungkan ke Supabase. Kalau gagal, tampilkan layar error.
  String? error = await mulaiSupabase();
  if (error != null) {
    runApp(LayarError(pesan: error));
    return;
  }

  // Notifikasi HP & push. Kalau gagal, aplikasi tetap jalan.
  await mulaiNotifikasiHp();
  await mulaiPush();

  runApp(const MyApp());

  // Link reset password dari email dibuka -> buka halaman Password Baru.
  supabase.auth.onAuthStateChange.listen((data) {
    if (data.event == AuthChangeEvent.passwordRecovery) {
      // Ditunggu sampai layar selesai digambar supaya Navigator-nya siap.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        navigatorKey.currentState?.push(
          MaterialPageRoute(builder: (context) => const PasswordBaruScreen()),
        );
      });
    }
  });
}

// Pengaturan umum aplikasi: judul, tema warna, dan halaman pertama.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const Color maroon = Color(0xFF8B1E24);
    const Color latar = Color(0xFFF7F5F3);
    // Garis border yang dipakai semua kotak & kolom isian.
    // Tebal 1.5 supaya tetap tegas, tidak pudar.
    const BorderSide garisMaroon = BorderSide(color: maroon, width: 1.5);

    return MaterialApp(
      title: 'Julidline',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      // Warna lain di aplikasi diambil dari tema ini lewat
      // Theme.of(context).colorScheme.primary.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: maroon, primary: maroon),
        scaffoldBackgroundColor: latar,
        appBarTheme: const AppBarTheme(backgroundColor: latar),
        // Style border semua kartu (Card): putih, garis maroon,
        // sudut 16, tanpa bayangan. Diatur sekali di sini supaya semua
        // halaman seragam.
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: garisMaroon,
          ),
        ),
        // Style border semua kolom isian: sama dengan kartu, latar putih
        // dan garis maroon. Pas diketik garisnya jadi lebih tebal (2.5).
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: garisMaroon,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: maroon, width: 2.5),
          ),
        ),
        useMaterial3: true,
      ),
      // Sudah pernah login (sesi tersimpan) -> langsung ke Home.
      home: supabase.auth.currentSession == null
          ? const LoginScreen()
          : const HomeScreen(),
    );
  }
}

// Muncul kalau aplikasi gagal tersambung ke Supabase, supaya tidak
// cuma layar kosong.
class LayarError extends StatelessWidget {
  final String pesan;

  const LayarError({super.key, required this.pesan});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 12,
            children: [
              const Icon(Icons.cloud_off, size: 64, color: Color(0xFF8B1E24)),
              const Text(
                'Gagal terhubung ke Supabase',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                pesan,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
