import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';
import 'login_screen.dart';

// Halaman bikin password baru. Terbuka otomatis pas link reset
// dari email diklik (lihat main.dart).
class PasswordBaruScreen extends StatefulWidget {
  const PasswordBaruScreen({super.key});

  @override
  State<PasswordBaruScreen> createState() => _PasswordBaruScreenState();
}

class _PasswordBaruScreenState extends State<PasswordBaruScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  // true = password disensor.
  bool _isObscure = true;
  bool _loading = false;

  // Controller dibersihin pas halaman ditutup.
  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  // Simpan password baru, lalu logout supaya login ulang pakai
  // password yang baru.
  void _simpan() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _loading = true;
    });
    try {
      await gantiPassword(_passwordController.text);
      await keluarAkun();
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
    tampilkanPesan(context, 'Password berhasil diubah. Silakan login.');
    _keLogin();
  }

  // Semua halaman sebelumnya dibuang, jadi tinggal halaman Login.
  void _keLogin() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  // Batal juga logout, karena link reset tadi bikin akun ikut masuk.
  void _batal() async {
    await keluarAkun();
    if (mounted) {
      _keLogin();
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
                judul: 'Buat Password Baru',
                keterangan: 'Masukkan password baru untuk akunmu. Jangan lupa lagi ya kali ini.',
                isi: [
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _isObscure,
                    decoration: InputDecoration(
                      labelText: 'Password Baru',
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
                    teks: _loading ? 'Menyimpan...' : 'Simpan Password',
                    onPressed: _loading ? null : _simpan,
                  ),
                  Center(
                    child: TextButton(
                      onPressed: _batal,
                      child: const Text('Batal, kembali ke Login'),
                    ),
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
