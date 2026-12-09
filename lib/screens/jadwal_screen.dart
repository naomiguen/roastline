import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';
import 'detail_tugas_screen.dart';

// Dipakai untuk menu Jadwal di Home (dariMenu = true) dan halaman
// Semua Tugas dari tombol "Lihat Semua" (dariMenu = false).
// Isinya tugas yang belum selesai. Yang sudah selesai ada di Riwayat.
class JadwalScreen extends StatefulWidget {
  final bool dariMenu;

  const JadwalScreen({super.key, this.dariMenu = false});

  @override
  State<JadwalScreen> createState() => _JadwalScreenState();
}

class _JadwalScreenState extends State<JadwalScreen> {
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
    // Wadah buat tiap kelompok tugas.
    List<Tugas> terlambat = [];
    List<Tugas> hariIni = [];
    List<Tugas> besok = [];
    List<Tugas> akanDatang = [];

    DateTime sekarang = DateTime.now();
    DateTime tanggalBesok = sekarang.add(const Duration(days: 1));

    // tugasAktif() = tugas belum selesai yang sudah urut dari deadline
    // terdekat. Tinggal dibagi ke tiap kelompok.
    List<Tugas> aktif = tugasAktif();
    for (Tugas tugas in aktif) {
      if (tugas.deadline.isBefore(sekarang)) {
        terlambat.add(tugas);
      } else if (samaTanggal(tugas.deadline, sekarang)) {
        hariIni.add(tugas);
      } else if (samaTanggal(tugas.deadline, tanggalBesok)) {
        besok.add(tugas);
      } else {
        akanDatang.add(tugas);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.dariMenu ? 'Jadwal' : 'Semua Tugas'),
        // Tombol back hanya muncul kalau dibuka dari "Lihat Semua".
        automaticallyImplyLeading: !widget.dariMenu,
      ),
      body: aktif.isEmpty
          ? Center(
              child: Text(
                'Belum ada tugas aktif.\nSantai dulu, atau mau di-roast?',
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
                    ..._kelompok('Terlambat', terlambat, Colors.red.shade800),
                    ..._kelompok(
                      'Hari Ini',
                      hariIni,
                      Theme.of(context).colorScheme.primary,
                    ),
                    ..._kelompok('Besok', besok, Colors.orange.shade800),
                    ..._kelompok(
                      'Akan Datang',
                      akanDatang,
                      Colors.grey.shade700,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // Judul kelompok lalu kartu-kartunya. Kelompok kosong tidak ditampilkan.
  List<Widget> _kelompok(String judul, List<Tugas> isi, Color warna) {
    if (isi.isEmpty) {
      return [];
    }
    return [
      Row(
        spacing: 8,
        children: [
          Container(width: 4, height: 16, color: warna),
          Text(judul, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(
            '(${isi.length})',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ],
      ),
      for (Tugas tugas in isi)
        KartuTugas(
          tugas: tugas,
          onTap: () => _bukaDetail(tugas),
          onBerubah: () {
            setState(() {});
          },
        ),
    ];
  }
}
