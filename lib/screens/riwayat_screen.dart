import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';
import 'detail_tugas_screen.dart';

// Isi menu Riwayat: semua tugas yang sudah selesai,
// yang paling baru diselesaikan ada di atas.
class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  // Buka detail tugas, terus refresh pas balik.
  void _bukaDetail(Tugas tugas) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => DetailTugasScreen(tugas: tugas)),
    );
    if (mounted) {
      setState(() {});
    }
  }

  // Layar ditarik ke bawah -> ambil ulang data dari Supabase.
  Future<void> _refresh() async {
    try {
      await muatSemuaData();
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
      }
    }
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    List<Tugas> selesai = [];
    for (Tugas tugas in daftarTugas) {
      if (tugas.selesai) {
        selesai.add(tugas);
      }
    }
    // Diurutkan dari waktu selesai terbaru. Kalau waktu selesainya kosong,
    // pakai deadline sebagai gantinya.
    selesai.sort(
      (a, b) => (b.waktuSelesai ?? b.deadline).compareTo(
        a.waktuSelesai ?? a.deadline,
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      body: selesai.isEmpty
          ? Center(
              child: Text(
                'Belum ada tugas yang selesai.\nAyo kerjakan satu dulu!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            )
          : RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Text(
                      '${selesai.length} tugas sudah kamu selesaikan',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    // Tombol "Batalkan" di kartu mengembalikan tugas ke Jadwal.
                    for (Tugas tugas in selesai)
                      KartuTugas(
                        tugas: tugas,
                        onTap: () => _bukaDetail(tugas),
                        onBerubah: () {
                          setState(() {});
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
