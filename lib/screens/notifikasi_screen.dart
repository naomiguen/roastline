import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';

// Daftar notifikasi dari tabel notifications. Begitu halaman ini dibuka,
// semua notifikasi langsung ditandai sudah dibaca.
class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  // id notifikasi yang masih baru (belum dibaca) waktu halaman dibuka.
  // Tetap diberi latar merah muda selama halaman ini terbuka, supaya
  // kelihatan mana yang baru walaupun sudah ditandai dibaca.
  final List<String> _idBaru = [];

  @override
  void initState() {
    super.initState();
    _tandaiSemua();
  }

  // Ikon & warna beda-beda sesuai jenis notifikasinya (kolom kind).
  IconData _ikon(String jenis) {
    if (jenis == 'task_added') {
      return Icons.add_task;
    }
    if (jenis == 'completed') {
      return Icons.check_circle;
    }
    if (jenis == 'reminder_24h' || jenis == 'reminder_6h') {
      return Icons.notifications_active_outlined;
    }
    if (jenis == 'reminder_1h' || jenis == 'due') {
      return Icons.alarm;
    }
    if (jenis == 'overdue') {
      return Icons.error_outline;
    }
    if (jenis == 'push') {
      return Icons.campaign_outlined;
    }
    return Icons.notifications_outlined;
  }

  Color _warna(String jenis) {
    if (jenis == 'completed') {
      return Colors.green.shade800;
    }
    if (jenis == 'reminder_24h' || jenis == 'reminder_6h') {
      return Colors.orange.shade800;
    }
    if (jenis == 'reminder_1h' || jenis == 'due' || jenis == 'overdue') {
      return Colors.red.shade800;
    }
    return Theme.of(context).colorScheme.primary;
  }

  // Catat dulu mana yang baru, lalu tandai semuanya sudah dibaca
  // di database. Titik merah di avatar & angka di Profil ikut hilang.
  void _tandaiSemua() async {
    if (jumlahBelumDibaca() == 0) {
      return;
    }
    for (Notifikasi notifikasi in daftarNotifikasi) {
      if (!notifikasi.sudahDibaca) {
        _idBaru.add(notifikasi.id);
      }
    }
    try {
      await tandaiSemuaDibaca();
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
      }
    }
    if (mounted) {
      setState(() {});
    }
  }

  // Layar ditarik ke bawah -> ambil ulang notifikasi dari Supabase.
  // Kalau ada notifikasi baru, langsung ditandai dibaca juga.
  Future<void> _refresh() async {
    try {
      await muatNotifikasi();
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
      }
    }
    _tandaiSemua();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: daftarNotifikasi.isEmpty
          ? Center(
              child: Text(
                'Belum ada notifikasi.\nTambah tugas dulu, gih.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            )
          : RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  spacing: 10,
                  children: [
                    for (Notifikasi notifikasi in daftarNotifikasi)
                      _itemNotifikasi(notifikasi),
                  ],
                ),
              ),
            ),
    );
  }

  // Satu baris notifikasi: ikon, pesan (tebal kalau baru), waktu.
  Widget _itemNotifikasi(Notifikasi notifikasi) {
    Color warna = _warna(notifikasi.jenis);
    bool baru = _idBaru.contains(notifikasi.id);

    // Border ikut cardTheme. Yang baru diberi latar merah muda.
    return Card(
      color: baru ? Colors.red.shade50 : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: warna.withValues(alpha: 0.15),
              child: Icon(_ikon(notifikasi.jenis), color: warna, size: 18),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    notifikasi.pesan,
                    style: TextStyle(
                      fontWeight: baru ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  Text(
                    formatTanggal(notifikasi.waktu),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
