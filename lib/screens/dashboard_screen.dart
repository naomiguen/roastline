import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';
import 'detail_tugas_screen.dart';
import 'jadwal_screen.dart';
import 'notifikasi_screen.dart';

// Isi menu Utama: sapaan + lonceng notifikasi, statistik, progres,
// kalender, dan daftar tugas terdekat.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Tanggal yang dipilih di kalender. null berarti tidak ada filter.
  DateTime? _tanggalDipilih;

  // Buka halaman lain (detail, notifikasi, semua tugas).
  void _buka(Widget halaman) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => halaman),
    );
    // Setelah kembali, tampilan diperbarui karena datanya bisa berubah.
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
    Color maroon = Theme.of(context).colorScheme.primary;
    List<Tugas> aktif = tugasAktif();

    // Hitung angka buat kotak statistik Telat & Selesai.
    int jumlahTelat = 0;
    int jumlahSelesai = 0;
    for (Tugas tugas in daftarTugas) {
      if (tugas.selesai) {
        jumlahSelesai++;
      } else if (statusTugas(tugas) == 'TELAT') {
        jumlahTelat++;
      }
    }

    // Progres = tugas selesai dibagi semua tugas (hasilnya 0.0 sampai 1.0).
    double progres = 0;
    if (daftarTugas.isNotEmpty) {
      progres = jumlahSelesai / daftarTugas.length;
    }

    // Kalau ada tanggal yang dipilih, tampilkan semua tugas di tanggal itu.
    // Kalau tidak, tampilkan 5 tugas aktif yang paling dekat deadline-nya.
    List<Tugas> ditampilkan = [];
    String judulDaftar = 'Tugas Terdekat';
    if (_tanggalDipilih == null) {
      ditampilkan = aktif.take(5).toList();
    } else {
      judulDaftar = 'Tugas • ${formatTanggalPendek(_tanggalDipilih!)}';
      for (Tugas tugas in daftarTugas) {
        if (samaTanggal(tugas.deadline, _tanggalDipilih!)) {
          ditampilkan.add(tugas);
        }
      }
      ditampilkan.sort((a, b) => a.deadline.compareTo(b.deadline));
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: SingleChildScrollView(
            // Always = tetap bisa ditarik walaupun isinya pendek.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                // Sapaan + tanggal hari ini, lonceng notifikasi di kanan.
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            'Hai, ${namaDepan(namaPengguna)}!',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            formatTanggalPanjang(DateTime.now()),
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Lonceng bergaris maroon (sama dengan tombol hapus).
                    // Angka merah = jumlah notifikasi yang belum dibaca.
                    IconButton.outlined(
                      tooltip: 'Notifikasi',
                      onPressed: () => _buka(const NotifikasiScreen()),
                      style: IconButton.styleFrom(
                        side: BorderSide(color: maroon, width: 1.5),
                      ),
                      icon: Badge(
                        isLabelVisible: jumlahBelumDibaca() > 0,
                        label: Text('${jumlahBelumDibaca()}'),
                        child: Icon(
                          Icons.notifications_outlined,
                          color: maroon,
                        ),
                      ),
                    ),
                  ],
                ),
                // 3 kotak statistik: Aktif, Telat, Selesai.
                Row(
                  spacing: 10,
                  children: [
                    _kotakAngka('Aktif', aktif.length, maroon),
                    _kotakAngka('Telat', jumlahTelat, Colors.red.shade800),
                    _kotakAngka(
                      'Selesai',
                      jumlahSelesai,
                      Colors.green.shade800,
                    ),
                  ],
                ),
                // Progres: berapa tugas yang sudah selesai dari semuanya.
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      spacing: 8,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Progres Tugas',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            Text(
                              '$jumlahSelesai dari ${daftarTugas.length} selesai',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                        // value 0.0 sampai 1.0 = seberapa penuh bar-nya.
                        LinearProgressIndicator(
                          value: progres,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                          color: maroon,
                          backgroundColor: Colors.red.shade50,
                        ),
                      ],
                    ),
                  ),
                ),
                // Kalender di dalam kotak.
                // Tap tanggal di kalender -> daftar di bawah difilter.
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    child: _Kalender(
                      tanggalDipilih: _tanggalDipilih,
                      onPilih: (tanggal) {
                        setState(() {
                          _tanggalDipilih = tanggal;
                        });
                      },
                    ),
                  ),
                ),
                // Judul daftar + tombol "Semua" (hapus filter) atau
                // "Lihat Semua" (buka halaman semua tugas).
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        judulDaftar,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (_tanggalDipilih != null)
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _tanggalDipilih = null;
                          });
                        },
                        child: const Text('Semua'),
                      )
                    else
                      TextButton(
                        onPressed: () => _buka(JadwalScreen()),
                        child: const Text('Lihat Semua'),
                      ),
                  ],
                ),
                // Kartu tugas dibuat pakai for dari data, bukan ditulis satu-satu.
                if (ditampilkan.isEmpty)
                  _kotakKosong(
                    _tanggalDipilih == null
                        ? 'Belum ada tugas aktif.\nTambah lewat tombol + di bawah.'
                        : 'Nggak ada tugas di tanggal ini.',
                  ),
                for (Tugas tugas in ditampilkan)
                  KartuTugas(
                    tugas: tugas,
                    onTap: () => _buka(DetailTugasScreen(tugas: tugas)),
                    onBerubah: () {
                      setState(() {});
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Satu kotak statistik. Expanded biar 3 kotaknya bagi rata lebar layar.
  Widget _kotakAngka(String label, int angka, Color warna) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            spacing: 2,
            children: [
              Text(
                '$angka',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: warna,
                ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Tampilan kalau daftar tugasnya kosong.
  Widget _kotakKosong(String teks) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        child: Column(
          // stretch = kotaknya selebar layar.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Icon(Icons.inbox_outlined, size: 44, color: Colors.grey.shade600),
            Text(
              teks,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }
}

// Kalender mingguan yang bisa diganti ke tampilan bulanan.
// Tanggal yang punya deadline diberi titik di bawahnya.
class _Kalender extends StatefulWidget {
  final DateTime? tanggalDipilih;
  final void Function(DateTime? tanggal) onPilih;

  const _Kalender({required this.tanggalDipilih, required this.onPilih});

  @override
  State<_Kalender> createState() => _KalenderState();
}

class _KalenderState extends State<_Kalender> {
  final List<String> _namaHari = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];
  // false = tampilan seminggu, true = tampilan sebulan penuh.
  bool _bulanan = false;
  // Tanggal yang dijadikan patokan minggu atau bulan yang sedang tampil.
  DateTime _patokan = DateTime.now();

  // Hari Senin dari minggu [tanggal]. weekday: Senin = 1, Minggu = 7.
  DateTime _awalMinggu(DateTime tanggal) {
    return DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day - (tanggal.weekday - 1),
    );
  }

  // [arah] -1 untuk mundur, 1 untuk maju.
  void _geser(int arah) {
    setState(() {
      if (_bulanan) {
        _patokan = DateTime(_patokan.year, _patokan.month + arah, 1);
      } else {
        _patokan = _patokan.add(Duration(days: 7 * arah));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 12,
      children: [
        // Baris atas: nama bulan, tombol ganti tampilan, panah kiri/kanan.
        Row(
          children: [
            Expanded(
              child: Text(
                '${namaBulan[_patokan.month - 1]} ${_patokan.year}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              tooltip: _bulanan ? 'Tampilan mingguan' : 'Tampilan bulanan',
              icon: Icon(
                _bulanan
                    ? Icons.view_week_rounded
                    : Icons.calendar_month_rounded,
              ),
              onPressed: () {
                setState(() {
                  _bulanan = !_bulanan;
                });
              },
            ),
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _geser(-1),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _geser(1),
            ),
          ],
        ),
        if (_bulanan) _gridBulan() else _barisMinggu(),
      ],
    );
  }

  // Tampilan seminggu: 7 kotak tanggal mulai dari hari Senin.
  Widget _barisMinggu() {
    DateTime senin = _awalMinggu(_patokan);
    List<Widget> kotak = [];
    for (int i = 0; i < 7; i++) {
      DateTime tanggal = DateTime(senin.year, senin.month, senin.day + i);
      kotak.add(_kotakTanggal(tanggal, _namaHari[i]));
    }
    return Row(children: kotak);
  }

  // Tampilan sebulan: baris nama hari, lalu satu baris per minggu.
  Widget _gridBulan() {
    List<Widget> baris = [
      Row(
        children: [
          for (String hari in _namaHari)
            Expanded(
              child: Text(
                hari,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
              ),
            ),
        ],
      ),
    ];

    // Mulai dari Senin di minggu tanggal 1, lalu tambah satu baris per
    // minggu sampai masuk ke bulan berikutnya.
    DateTime bulanDepan = DateTime(_patokan.year, _patokan.month + 1, 1);
    DateTime awal = _awalMinggu(DateTime(_patokan.year, _patokan.month, 1));
    while (awal.isBefore(bulanDepan)) {
      List<Widget> kotak = [];
      for (int i = 0; i < 7; i++) {
        DateTime tanggal = DateTime(awal.year, awal.month, awal.day + i);
        kotak.add(_kotakTanggal(tanggal, null));
      }
      baris.add(Row(children: kotak));
      awal = DateTime(awal.year, awal.month, awal.day + 7);
    }

    return Column(spacing: 4, children: baris);
  }

  // [namaHari] hanya diisi di tampilan mingguan.
  Widget _kotakTanggal(DateTime tanggal, String? namaHari) {
    Color maroon = Theme.of(context).colorScheme.primary;
    bool hariIni = samaTanggal(tanggal, DateTime.now());
    bool dipilih =
        widget.tanggalDipilih != null &&
        samaTanggal(tanggal, widget.tanggalDipilih!);
    // Tanggal milik bulan sebelum/sesudahnya (di tampilan sebulan).
    bool luarBulan = _bulanan && tanggal.month != _patokan.month;

    // Cek ada tugas yang deadline-nya di tanggal ini atau nggak.
    bool adaDeadline = false;
    for (Tugas tugas in daftarTugas) {
      if (samaTanggal(tugas.deadline, tanggal)) {
        adaDeadline = true;
      }
    }

    // Warna angka: abu-abu kalau di luar bulan, maroon kalau hari ini,
    // putih kalau lagi dipilih (latarnya maroon).
    Color warnaTeks = Colors.black87;
    if (luarBulan) {
      warnaTeks = Colors.grey;
    }
    if (hariIni) {
      warnaTeks = maroon;
    }
    if (dipilih) {
      warnaTeks = Colors.white;
    }

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          // Menekan tanggal yang sama lagi berarti filternya dibatalkan.
          if (dipilih) {
            widget.onPilih(null);
          } else {
            widget.onPilih(tanggal);
          }
        },
        child: Column(
          spacing: 4,
          children: [
            if (namaHari != null)
              Text(
                namaHari,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
              ),
            Container(
              height: _bulanan ? 32 : 40,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: dipilih ? maroon : null,
                borderRadius: BorderRadius.circular(10),
                border: hariIni && !dipilih
                    ? Border.all(color: maroon, width: 1.5)
                    : null,
              ),
              child: Text(
                '${tanggal.day}',
                style: TextStyle(
                  color: warnaTeks,
                  fontWeight: hariIni || dipilih
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
            // Titik kecil penanda ada deadline.
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: adaDeadline ? maroon : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
