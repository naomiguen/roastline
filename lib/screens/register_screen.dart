import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';
import 'home_screen.dart';

// Halaman Daftar akun baru.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  // true = password disensor.
  bool _isObscure = true;
  bool _loading = false;

  // Controller dibersihin pas halaman ditutup.
  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Jalan pas tombol "Daftar Sekarang" ditekan.
  void _daftar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _loading = true;
    });
    bool langsungMasuk;
    try {
      langsungMasuk = await daftarAkun(
        _namaController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text,
      );
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
        setState(() {
          _loading = false;
        });
      }
      return;
    }
    if (!mounted) {
      return;
    }
    if (langsungMasuk) {
      // Konfirmasi email dimatikan di Supabase -> langsung masuk ke Home.
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
        (route) => false,
      );
    } else {
      // Harus klik link konfirmasi di email dulu, baru bisa login.
      tampilkanPesan(
        context,
        'Registrasi berhasil. Cek email untuk konfirmasi, lalu login.',
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const HeaderAuth(tinggi: 210),
              KartuAuth(
                judul: 'Daftar Akun Baru',
                keterangan: 'Isi data dulu biar RoastBot bisa panggil nama aslimu pas nyindir!',
                isi: [
                  TextFormField(
                    controller: _namaController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (isi) {
                      if (isi == null || isi.trim().isEmpty) {
                        return 'Nama wajib diisi';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      hintText: 'nama@email.com',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: cekEmail,
                  ),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _isObscure,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _isObscure ? Icons.visibility_off : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            _isObscure = !_isObscure;
                          });
                        },
                      ),
                    ),
                    validator: cekPasswordBaru,
                  ),
                  // Harus sama persis dengan password di atasnya.
                  TextFormField(
                    obscureText: _isObscure,
                    decoration: const InputDecoration(
                      labelText: 'Konfirmasi Password',
                      prefixIcon: Icon(Icons.verified_user_outlined),
                    ),
                    validator: (isi) {
                      if (isi != _passwordController.text) {
                        return 'Password tidak sama';
                      }
                      return null;
                    },
                  ),
                  TombolBesar(
                    teks: _loading ? 'Tunggu sebentar...' : 'Daftar Sekarang',
                    onPressed: _loading ? null : _daftar,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Sudah punya akun?'),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Masuk'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
