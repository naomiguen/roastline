import 'dart:async';

import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';
import 'form_tugas_screen.dart';

// Detail satu tugas: hitung mundur, roast, catatan, dan tombol selesai.
class DetailTugasScreen extends StatefulWidget {
  final Tugas tugas;

  const DetailTugasScreen({super.key, required this.tugas});

  @override
  State<DetailTugasScreen> createState() => _DetailTugasScreenState();
}

class _DetailTugasScreenState extends State<DetailTugasScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Halaman diperbarui setiap detik supaya hitung mundurnya berjalan.
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {});
    });
  }

  // Timer wajib dimatiin pas halaman ditutup, kalau nggak jalan terus.
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Buka form edit. Pas balik, tampilan di-refresh karena datanya berubah.
  void _edit() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FormTugasScreen(tugas: widget.tugas),
      ),
    );
    setState(() {});
  }

  // Tanya dulu, kalau jadi dihapus langsung balik ke halaman sebelumnya.
  void _hapus() async {
    bool yakin = await tampilkanKonfirmasi(
      context,
      ikon: Icons.delete_outline,
      judul: 'Hapus Tugas?',
      pesan: '"${widget.tugas.judul}" akan dihapus permanen.',
      tombolYa: 'Hapus',
    );
    // mounted = halaman ini masih ada (belum ditutup) setelah dialog selesai.
    if (!yakin || !mounted) {
      return;
    }
    try {
      await hapusTugas(widget.tugas);
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
      }
      return;
    }
    if (mounted) {
      Navigator.pop(context);
    }
  }

  // Tombol "Tandai Selesai" / "Batalkan Selesai".
  void _ubahStatus() async {
    try {
      await ubahStatusSelesai(widget.tugas);
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
      }
    }
    if (mounted) {
      setState(() {});
    }
  }

  // Contoh: 7 jadi "07".
  String _duaDigit(int angka) {
    return angka.toString().padLeft(2, '0');
  }

  @override
  Widget build(BuildContext context) {
    Color maroon = Theme.of(context).colorScheme.primary;
    Tugas tugas = widget.tugas;
    String status = statusTugas(tugas);
    bool kritis = status == 'TELAT' || status == 'KRITIS';

    // abs() biar angkanya tetap positif walaupun udah telat.
    Duration sisa = tugas.deadline.difference(DateTime.now());
    bool telat = sisa.isNegative;
    Duration selisih = sisa.abs();

    // Kalau masih lebih dari sehari tampilkan Hari : Jam : Menit,
    // selain itu Jam : Menit : Detik supaya terlihat berjalan.
    List<String> angka;
    List<String> label;
    if (!telat && selisih.inDays >= 1) {
      angka = [
        _duaDigit(selisih.inDays),
        _duaDigit(selisih.inHours % 24),
        _duaDigit(selisih.inMinutes % 60),
      ];
      label = ['Hari', 'Jam', 'Menit'];
    } else {
      angka = [
        _duaDigit(selisih.inHours),
        _duaDigit(selisih.inMinutes % 60),
        _duaDigit(selisih.inSeconds % 60),
      ];
      label = ['Jam', 'Menit', 'Detik'];
    }

    // Judul & warnanya di kotak hitung mundur, sesuai kondisi tugas.
    String judulKotak = 'SISA WAKTU KAMU';
    Color warnaJudul = Colors.grey.shade700;
    if (tugas.selesai) {
      judulKotak = 'TUGAS SELESAI';
      warnaJudul = Colors.green.shade800;
    } else if (telat) {
      judulKotak = 'SUDAH TELAT';
      warnaJudul = Colors.red.shade800;
    } else if (kritis) {
      warnaJudul = Colors.red.shade800;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tugas'),
        actions: [
          IconButton(
            tooltip: 'Edit Tugas',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _edit,
          ),
          IconButton(
            tooltip: 'Hapus Tugas',
            icon: const Icon(Icons.delete_outline),
            onPressed: _hapus,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            // Peringatan merah (kalau kritis), judul, dan mata kuliah.
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                if (!tugas.selesai && kritis)
                  Text(
                    telat ? 'DEADLINE TERLEWAT' : 'CRITICAL DEADLINE',
                    style: TextStyle(
                      color: Colors.red.shade800,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                Text(
                  tugas.judul,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  tugas.mataKuliah,
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
            // Kotak hitung mundur. Kalau udah selesai, isinya ikon centang.
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: Column(
                  spacing: 14,
                  children: [
                    Text(
                      judulKotak,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: warnaJudul,
                      ),
                    ),
                    if (tugas.selesai)
                      Icon(Icons.verified, color: warnaJudul, size: 56)
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [
                          _angkaWaktu(angka[0], label[0], maroon),
                          _titikDua(maroon),
                          _angkaWaktu(angka[1], label[1], maroon),
                          _titikDua(maroon),
                          _angkaWaktu(angka[2], label[2], maroon),
                        ],
                      ),
                    Text(
                      'Deadline: ${formatTanggal(tugas.deadline)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Roast-nya sama dengan yang di kartu tugas (nomornya sama).
            if (!tugas.selesai)
              Card(
                color: maroon,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    kalimatRoast(status, tugas.judul.length),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                const Text(
                  'Catatan:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  tugas.catatan.isEmpty ? '(tidak ada catatan)' : tugas.catatan,
                ),
              ],
            ),
            TombolBesar(
              teks: tugas.selesai ? 'Batalkan Selesai' : 'Tandai Selesai',
              warna: tugas.selesai ? Colors.grey : null,
              onPressed: _ubahStatus,
            ),
          ],
        ),
      ),
    );
  }

  // Satu kolom hitung mundur: angka besar + label kecil di bawahnya.
  Widget _angkaWaktu(String angka, String label, Color warna) {
    return Column(
      spacing: 4,
      children: [
        Text(
          angka,
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.bold,
            color: warna,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade700),
        ),
      ],
    );
  }

  // Tanda ":" di antara angka hitung mundur.
  Widget _titikDua(Color warna) {
    return Text(
      ':',
      style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: warna),
    );
  }
}
