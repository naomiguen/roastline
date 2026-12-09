import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';

// Halaman Lupa Password: isi email buat dikirimi link reset.
class LupaPasswordScreen extends StatefulWidget {
  const LupaPasswordScreen({super.key});

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  // Supabase kirim email berisi link. Link itu membuka aplikasi lagi
  // langsung ke halaman Password Baru (diatur di main.dart).
  void _kirim() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _loading = true;
    });
    try {
      await kirimLinkReset(_emailController.text.trim());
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
    tampilkanPesan(
      context,
      'Link reset password sudah dikirim. Buka email-nya di HP ini.',
    );
    Navigator.pop(context);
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
                judul: 'Lupa Password?',
                keterangan: 'Tenang, kami bantu reset password kamu biar nggak ketinggalan roasting harian.',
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
                  TombolBesar(
                    teks: _loading ? 'Mengirim...' : 'Kirim Link Reset',
                    onPressed: _loading ? null : _kirim,
                  ),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Ingat password-mu? Kembali ke Login'),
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
