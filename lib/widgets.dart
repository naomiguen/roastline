import 'package:flutter/material.dart';

import 'data.dart';
import 'database.dart';

// Widget yang dipakai di lebih dari satu halaman.

// Pesan singkat di bawah layar (berhasil/gagal).
void tampilkanPesan(BuildContext context, String pesan) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
}

// Warna buat tiap status: merah = telat/kritis, oranye = sedang,
// hijau = selesai, abu-abu = santai.
Color warnaStatus(String status) {
  if (status == 'TELAT' || status == 'KRITIS') {
    return Colors.red.shade800;
  }
  if (status == 'SEDANG') {
    return Colors.orange.shade800;
  }
  if (status == 'SELESAI') {
    return Colors.green.shade800;
  }
  return Colors.grey.shade700;
}

// Tombol utama yang lebarnya penuh.
class TombolBesar extends StatelessWidget {
  final String teks;
  // null = tombol mati (abu-abu), dipakai pas lagi nunggu database.
  final VoidCallback? onPressed;
  // Kalau nggak diisi, warnanya ikut tema (maroon).
  final Color? warna;

  const TombolBesar({
    super.key,
    required this.teks,
    required this.onPressed,
    this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: warna,
        // Size.fromHeight = lebar penuh, tinggi 50.
        minimumSize: const Size.fromHeight(50),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      child: Text(teks),
    );
  }
}

// Header maroon di halaman Login, Daftar, Lupa Password, dan Password Baru.
class HeaderAuth extends StatelessWidget {
  // Login pakai 250, halaman auth lain lebih pendek (210).
  final double tinggi;

  const HeaderAuth({super.key, this.tinggi = 250});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: tinggi,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          // Logo: ikon api di dalam lingkaran putih.
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
            ),
            child: const Icon(
              Icons.local_fire_department,
              color: Colors.white,
              size: 34,
            ),
          ),
          const Text(
            'Julidline',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'Deadline nge-roast kamu!',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

// Kartu berisi form di halaman auth. Digeser 36 piksel ke atas
// supaya sedikit menumpuk ke header. Border-nya ikut tema Card.
class KartuAuth extends StatelessWidget {
  final String judul;
  final String keterangan;
  // Isi kartu: kolom-kolom form dan tombolnya.
  final List<Widget> isi;

  const KartuAuth({
    super.key,
    required this.judul,
    required this.keterangan,
    required this.isi,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -36),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 18),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              // Judul & keterangan di atas form.
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    judul,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    keterangan,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ),
              // Titik tiga (...) = masukin semua isi list ke sini.
              ...isi,
            ],
          ),
        ),
      ),
    );
  }
}

// Dialog konfirmasi untuk logout dan hapus tugas.
// Hasilnya true kalau tombol [tombolYa] yang ditekan.
Future<bool> tampilkanKonfirmasi(
  BuildContext context, {
  required IconData ikon,
  required String judul,
  required String pesan,
  required String tombolYa,
  String tombolBatal = 'Batal',
}) async {
  Color maroon = Theme.of(context).colorScheme.primary;

  // Tunggu sampai dialog ditutup. Hasilnya true/false dari tombol,
  // atau null kalau ditutup dengan tap di luar dialog.
  bool? hasil = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Icon(ikon, color: maroon, size: 40),
      title: Text(
        judul,
        style: TextStyle(color: maroon, fontWeight: FontWeight.bold),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade700),
          ),
          // Tombol batal: tulisan abu-abu supaya tidak mencolok,
          // garisnya maroon seperti border lain.
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.grey.shade700,
              side: BorderSide(color: maroon, width: 1.5),
            ),
            child: Text(tombolBatal),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tombolYa),
          ),
        ],
      ),
    ),
  );
  return hasil == true;
}

// Kartu tugas di Dashboard dan Jadwal. [onBerubah] dipanggil setelah tugas
// diselesaikan atau dihapus, supaya halaman yang memakainya ikut diperbarui.
class KartuTugas extends StatelessWidget {
  final Tugas tugas;
  final VoidCallback onTap;
  final VoidCallback onBerubah;

  const KartuTugas({
    super.key,
    required this.tugas,
    required this.onTap,
    required this.onBerubah,
  });

  // Tanya dulu, kalau dijawab "Hapus" baru tugasnya dihapus dari database.
  void _hapus(BuildContext context) async {
    bool yakin = await tampilkanKonfirmasi(
      context,
      ikon: Icons.delete_outline,
      judul: 'Hapus Tugas?',
      pesan: '"${tugas.judul}" akan dihapus permanen.',
      tombolYa: 'Hapus',
    );
    if (!yakin) {
      return;
    }
    try {
      await hapusTugas(tugas);
      onBerubah();
    } catch (e) {
      // context.mounted = kartunya masih ada di layar setelah menunggu.
      if (context.mounted) {
        tampilkanPesan(context, pesanError(e));
      }
    }
  }

  void _ubahStatus(BuildContext context) async {
    try {
      await ubahStatusSelesai(tugas);
      // Kabarin halaman induknya biar tampilannya di-refresh.
      onBerubah();
    } catch (e) {
      if (context.mounted) {
        tampilkanPesan(context, pesanError(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Color maroon = Theme.of(context).colorScheme.primary;
    String status = statusTugas(tugas);
    Color warna = warnaStatus(status);

    // Belum selesai: "3 jam lagi". Udah selesai: "Selesai 15 Okt 2026".
    // Dibuat pendek karena satu baris dengan mata kuliah.
    String keteranganWaktu = sisaWaktu(tugas.deadline);
    if (tugas.selesai && tugas.waktuSelesai != null) {
      keteranganWaktu = 'Selesai ${formatTanggalPendek(tugas.waktuSelesai!)}';
    }

    // Card + InkWell biar ada efek riak pas kartunya di-tap.
    // Warna & border kartu diatur di cardTheme (main.dart).
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              // Judul tugas (dicoret kalau udah selesai) + badge status.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      tugas.judul,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: tugas.selesai ? Colors.grey : Colors.black87,
                        decoration: tugas.selesai
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                  // Badge status: latar warna status yang dibuat pudar
                  // (alpha 0.12), tanpa garis.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: warna.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: warna,
                      ),
                    ),
                  ),
                ],
              ),
              // Mata kuliah di kiri, sisa waktu di kanan (satu baris).
              // Expanded bikin mata kuliah ngisi sisa ruang, jadi sisa
              // waktunya terdorong ke rata kanan.
              Row(
                spacing: 5,
                children: [
                  Icon(
                    Icons.menu_book_outlined,
                    size: 14,
                    color: Colors.grey.shade700,
                  ),
                  Expanded(
                    child: Text(
                      tugas.mataKuliah,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                  // Warna sisa waktu ikut status tugas.
                  Icon(
                    tugas.selesai
                        ? Icons.check_circle_outline
                        : Icons.access_time,
                    size: 14,
                    color: warna,
                  ),
                  Text(
                    keteranganWaktu,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: warna,
                    ),
                  ),
                ],
              ),
              // Tanggal & jam deadline.
              Row(
                spacing: 5,
                children: [
                  Icon(
                    Icons.event_outlined,
                    size: 14,
                    color: Colors.grey.shade700,
                  ),
                  Text(
                    formatTanggal(tugas.deadline),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ],
              ),
              // Roast hanya untuk tugas yang belum selesai, tulisan merah
              // supaya kelihatan. Nomornya pakai panjang judul supaya
              // kalimatnya tidak berganti-ganti.
              if (!tugas.selesai)
                Text(
                  '"${kalimatRoast(status, tugas.judul.length)}"',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: Colors.red.shade800,
                  ),
                ),
              // Tombol hapus & tombol Selesai/Batalkan di kanan bawah.
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 10,
                children: [
                  IconButton.outlined(
                    tooltip: 'Hapus',
                    onPressed: () => _hapus(context),
                    // Garisnya maroon, sama dengan border kartu.
                    style: IconButton.styleFrom(
                      side: BorderSide(color: maroon, width: 1.5),
                    ),
                    icon: Icon(Icons.delete_outline, color: maroon),
                  ),
                  FilledButton(
                    onPressed: () => _ubahStatus(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: tugas.selesai ? Colors.grey : null,
                    ),
                    child: Text(tugas.selesai ? 'Batalkan' : 'Selesai'),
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
