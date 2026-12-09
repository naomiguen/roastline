import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';
import 'login_screen.dart';

// Halaman Profil: data pengguna, menu, dan tombol logout.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  // Dialog ganti nama. Kolomnya langsung keisi nama yang sekarang.
  void _editNama() async {
    TextEditingController namaController = TextEditingController(
      text: namaPengguna,
    );
    String? namaBaru = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Nama'),
        content: TextField(
          controller: namaController,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Nama lengkap'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, namaController.text.trim());
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    // null = pilih Batal. Kosong juga nggak disimpan.
    if (namaBaru == null || namaBaru.isEmpty || !mounted) {
      return;
    }
    try {
      await simpanNama(namaBaru);
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
      }
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() {});
    tampilkanPesan(context, 'Nama diperbarui');
  }

  // Dialog ganti password. Kalau isiannya benar, password di Supabase
  // langsung diganti.
  void _gantiPassword() async {
    final formKey = GlobalKey<FormState>();
    TextEditingController passwordController = TextEditingController();

    bool? berhasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ganti Password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              TextFormField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password baru'),
                validator: cekPasswordBaru,
              ),
              TextFormField(
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Ulangi password baru',
                ),
                validator: (isi) {
                  if (isi != passwordController.text) {
                    return 'Password tidak sama';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              // Dialog baru ditutup kalau isiannya benar.
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (berhasil != true || !mounted) {
      return;
    }
    try {
      await gantiPassword(passwordController.text);
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
      }
      return;
    }
    if (mounted) {
      tampilkanPesan(context, 'Password berhasil diganti');
    }
  }

  // Logout, tapi tanya dulu lewat dialog konfirmasi.
  void _keluar() async {
    bool yakin = await tampilkanKonfirmasi(
      context,
      ikon: Icons.priority_high_rounded,
      judul: 'Yakin mau log out?',
      pesan:
          'Deadline-mu masih nunggu lho! Nanti dicariin RoastBot pas '
          'telat ngumpulin, baru tau rasa... 😅',
      tombolYa: 'Keluar Saja',
      tombolBatal: 'Batal (Lanjut Kerja)',
    );
    if (!yakin) {
      return;
    }
    // Pengingat di HP dibatalkan, data dikosongkan, lalu logout dari Supabase.
    await keluarAkun();
    if (!mounted) {
      return;
    }
    // Semua halaman sebelumnya dibuang supaya tombol back tidak bisa
    // kembali ke Home setelah logout.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  // Hapus akun permanen. Wajib ada karena aturan Google Play untuk
  // aplikasi yang punya fitur daftar akun.
  void _hapusAkun() async {
    bool yakin = await tampilkanKonfirmasi(
      context,
      ikon: Icons.delete_forever_outlined,
      judul: 'Hapus akun?',
      pesan:
          'Akun, semua tugas, dan notifikasimu akan dihapus permanen. '
          'Tidak bisa dibatalkan.',
      tombolYa: 'Hapus Akun',
    );
    if (!yakin) {
      return;
    }
    try {
      await hapusAkun();
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
      }
      return;
    }
    if (!mounted) {
      return;
    }
    tampilkanPesan(context, 'Akun berhasil dihapus');
    // Sama seperti logout: kembali ke Login tanpa bisa back.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    Color maroon = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Pengguna'), centerTitle: true),
      body: SingleChildScrollView(
        // Bawahnya 100 supaya tombol Keluar tidak ketutup tombol +.
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            // Kartu profil: inisial, nama, email, tombol edit nama.
            // Semua Card di halaman ini border-nya ikut cardTheme (main.dart).
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: CircleAvatar(
                  radius: 28,
                  backgroundColor: maroon,
                  child: Text(
                    inisial(namaPengguna),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                title: Text(
                  namaPengguna,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(emailPengguna),
                trailing: IconButton(
                  tooltip: 'Edit nama',
                  icon: Icon(Icons.edit_outlined, color: maroon),
                  onPressed: _editNama,
                ),
              ),
            ),
            // Menu-menu. Notifikasi ada di lonceng halaman Utama.
            Card(
              child: ListTile(
                leading: Icon(Icons.lock_outline, color: maroon),
                title: const Text('Ganti Password'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _gantiPassword,
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(Icons.info_outline, color: maroon),
                title: const Text('Tentang Aplikasi'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'Julidline',
                    applicationVersion: '1.0.0',
                    applicationIcon: Icon(
                      Icons.local_fire_department,
                      color: maroon,
                      size: 36,
                    ),
                    children: [
                      const Text(
                        'Aplikasi manajemen deadline yang nge-roast kamu kalau '
                        'nunda tugas. Dibuat untuk tugas Pemrograman Aplikasi '
                        '& Perangkat Bergerak.',
                      ),
                    ],
                  );
                },
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(Icons.delete_forever_outlined, color: maroon),
                title: const Text('Hapus Akun'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _hapusAkun,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: TombolBesar(teks: 'Keluar Akun', onPressed: _keluar),
            ),
          ],
        ),
      ),
    );
  }
}
