import 'package:flutter/material.dart';

import '../data.dart';
import '../database.dart';
import '../widgets.dart';

// Dipakai untuk Tambah Tugas dan Edit Tugas.
// Kalau tugas null berarti tambah, kalau ada isinya berarti edit.
class FormTugasScreen extends StatefulWidget {
  final Tugas? tugas;

  const FormTugasScreen({super.key, this.tugas});

  @override
  State<FormTugasScreen> createState() => _FormTugasScreenState();
}

class _FormTugasScreenState extends State<FormTugasScreen> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final _mataKuliahController = TextEditingController();
  final _catatanController = TextEditingController();
  // Tanggal & jam deadline yang dipilih. null = belum dipilih.
  DateTime? _tanggal;
  TimeOfDay? _jam;
  String _errorTanggal = '';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // Mode edit: semua kolom diisi pakai data tugas yang lama.
    Tugas? tugas = widget.tugas;
    if (tugas != null) {
      _judulController.text = tugas.judul;
      _mataKuliahController.text = tugas.mataKuliah;
      _catatanController.text = tugas.catatan;
      _tanggal = tugas.deadline;
      _jam = TimeOfDay(
        hour: tugas.deadline.hour,
        minute: tugas.deadline.minute,
      );
    }
  }

  // Controller dibersihin pas halaman ditutup.
  @override
  void dispose() {
    _judulController.dispose();
    _mataKuliahController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  // Munculin kalender buat milih tanggal deadline.
  void _pilihTanggal() async {
    DateTime sekarang = DateTime.now();
    DateTime? hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal ?? sekarang,
      firstDate: DateTime(sekarang.year - 1),
      lastDate: DateTime(sekarang.year + 3),
    );
    // hasil null kalau kalendernya ditutup tanpa milih.
    if (hasil != null) {
      setState(() {
        _tanggal = hasil;
      });
    }
  }

  // Munculin jam buat milih jam deadline.
  void _pilihJam() async {
    TimeOfDay? hasil = await showTimePicker(
      context: context,
      initialTime: _jam ?? TimeOfDay.now(),
    );
    if (hasil != null) {
      setState(() {
        _jam = hasil;
      });
    }
  }

  // Jalan pas tombol Simpan ditekan.
  void _simpan() async {
    // Cek kolom nama tugas & mata kuliah.
    bool formBenar = _formKey.currentState!.validate();

    // Tanggal dan jam dicek terpisah karena bukan TextFormField.
    String errorTanggal = '';
    DateTime? deadline;
    if (_tanggal == null || _jam == null) {
      errorTanggal = 'Tanggal dan jam deadline wajib diisi';
    } else {
      // Gabungin tanggal + jam jadi satu waktu deadline.
      deadline = DateTime(
        _tanggal!.year,
        _tanggal!.month,
        _tanggal!.day,
        _jam!.hour,
        _jam!.minute,
      );
      // Tugas baru harus punya deadline di masa depan.
      if (widget.tugas == null && deadline.isBefore(DateTime.now())) {
        errorTanggal = 'Deadline harus di masa depan';
      }
    }
    setState(() {
      _errorTanggal = errorTanggal;
    });
    if (!formBenar || deadline == null || errorTanggal.isNotEmpty) {
      return;
    }

    // Semua benar: simpan ke Supabase sebagai tugas baru, atau
    // simpan perubahan tugas lama.
    Tugas isian = Tugas(
      judul: _judulController.text.trim(),
      mataKuliah: _mataKuliahController.text.trim(),
      deadline: deadline,
      catatan: _catatanController.text.trim(),
    );
    setState(() {
      _loading = true;
    });
    try {
      if (widget.tugas == null) {
        await tambahTugas(isian);
      } else {
        await ubahTugas(widget.tugas!, isian);
      }
    } catch (e) {
      if (mounted) {
        tampilkanPesan(context, pesanError(e));
        setState(() {
          _loading = false;
        });
      }
      return;
    }
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    Color maroon = Theme.of(context).colorScheme.primary;
    bool modeEdit = widget.tugas != null;

    // Tulisan di kotak tanggal & jam (placeholder kalau belum dipilih).
    String teksTanggal = 'Pilih tanggal';
    if (_tanggal != null) {
      teksTanggal = formatTanggalPendek(_tanggal!);
    }
    String teksJam = 'Pilih jam';
    if (_jam != null) {
      teksJam = _jam!.format(context);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(modeEdit ? 'Edit Tugas' : 'Tambah Tugas Baru'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              TextFormField(
                controller: _judulController,
                decoration: const InputDecoration(
                  labelText: 'Nama Tugas',
                  hintText: 'Contoh: Makalah Pancasila',
                ),
                validator: (isi) {
                  if (isi == null || isi.trim().isEmpty) {
                    return 'Nama tugas wajib diisi';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _mataKuliahController,
                decoration: const InputDecoration(
                  labelText: 'Mata Kuliah',
                  hintText: 'Contoh: Pendidikan Kewarganegaraan',
                ),
                validator: (isi) {
                  if (isi == null || isi.trim().isEmpty) {
                    return 'Mata kuliah wajib diisi';
                  }
                  return null;
                },
              ),
              // Pilih tanggal (kiri) & jam (kanan).
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: _kotakPilihan(
                      'Tanggal Deadline',
                      teksTanggal,
                      Icons.calendar_today_outlined,
                      _pilihTanggal,
                    ),
                  ),
                  Expanded(
                    child: _kotakPilihan(
                      'Jam Deadline',
                      teksJam,
                      Icons.access_time,
                      _pilihJam,
                    ),
                  ),
                ],
              ),
              if (_errorTanggal.isNotEmpty)
                Text(
                  _errorTanggal,
                  style: TextStyle(color: Colors.red.shade800, fontSize: 12),
                ),
              TextFormField(
                controller: _catatanController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Catatan Tambahan',
                  hintText: 'Tulis detail tugas, referensi, atau keluh kesahmu di sini...',
                  alignLabelWithHint: true,
                ),
              ),
              // Kotak peringatan ala roast. Sama dengan kotak roast di
              // Dashboard: latar merah muda, border ikut tema.
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    spacing: 8,
                    children: [
                      Icon(Icons.local_fire_department, color: maroon),
                      Expanded(
                        child: Text(
                          'ISI YANG BENER, JANGAN ASAL. TUGAS INI NENTUIN NILAIMU.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: maroon,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              TombolBesar(
                teks: _loading
                    ? 'Menyimpan...'
                    : (modeEdit ? 'Simpan Perubahan' : 'Simpan Tugas'),
                onPressed: _loading ? null : _simpan,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Kotak untuk memilih tanggal atau jam. Tampilannya dibuat sama
  // dengan kolom isian lain di form.
  Widget _kotakPilihan(
    String label,
    String isi,
    IconData ikon,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, suffixIcon: Icon(ikon)),
        child: Text(isi),
      ),
    );
  }
}
