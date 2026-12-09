import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';
import 'home_screen.dart';
import 'lupa_password_screen.dart';
import 'register_screen.dart';

// Halaman Login, yang pertama muncul pas app dibuka.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Kunci form, buat ngecek semua kolom sekaligus.
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  // true = password disensor (titik-titik).
  bool _isObscure = true;
  bool _ingatSaya = true;
  // true = lagi nunggu jawaban Supabase, tombolnya dimatikan dulu.
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // Email langsung keisi kalau login sebelumnya nyentang "Ingat saya".
    _emailController.text = emailDiingat;
  }

  // Controller dibersihin pas halaman ditutup biar nggak boros memori.
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Jalan pas tombol "Masuk Sekarang" ditekan.
  void _login() async {
    // Ada kolom yang salah -> berhenti di sini, pesan error muncul di kolomnya.
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _loading = true;
    });
    try {
      await masuk(_emailController.text.trim(), _passwordController.text);
    } catch (e) {
      // Gagal (password salah, tidak ada internet, dll) -> tampilkan pesannya.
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
    if (_ingatSaya) {
      emailDiingat = _emailController.text.trim();
    } else {
      emailDiingat = '';
    }
    //pushReplacement = Login diganti Home,
    // jadi tombol back di Home nggak balik ke Login.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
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
              HeaderAuth(tinggi: MediaQuery.of(context).size.height * 0.4),
              KartuAuth(
                judul: 'Masuk Akun',
                keterangan: 'Siap dengerin kebenaran pahit tentang tugas-tugasmu hari ini?',
                isi: [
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
                    validator: (isi) {
                      if (isi == null || isi.isEmpty) {
                        return 'Password wajib diisi';
                      }
                      return null;
                    },
                  ),
                  // "Ingat saya" di kiri, "Lupa password?" di kanan.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: _ingatSaya,
                            visualDensity: VisualDensity.compact,
                            onChanged: (nilai) {
                              setState(() {
                                _ingatSaya = nilai ?? false;
                              });
                            },
                          ),
                          const Text('Ingat saya'),
                        ],
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LupaPasswordScreen(),
                            ),
                          );
                        },
                        child: const Text('Lupa password?'),
                      ),
                    ],
                  ),
                  TombolBesar(
                    teks: _loading ? 'Tunggu sebentar...' : 'Masuk Sekarang',
                    onPressed: _loading ? null : _login,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Belum punya akun?'),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const RegisterScreen(),
                            ),
                          );
                        },
                        child: const Text('Daftar'),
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
