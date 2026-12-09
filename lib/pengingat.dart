import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'data.dart';
import 'database.dart';

// Notifikasi yang muncul di HP: pengingat deadline (dijadwalkan di HP)
// dan push dari Firebase.

// Satu waktu pengingat menjelang deadline.
class Pengingat {
  // Disimpan di kolom kind tabel notifications.
  final String jenis;
  // Berapa lama sebelum deadline. Minus berarti setelah deadline.
  final Duration sebelumDeadline;
  final String judul;

  const Pengingat(this.jenis, this.sebelumDeadline, this.judul);
}

// 5 pengingat untuk setiap tugas: H-24 jam, H-6 jam, H-1 jam,
// pas deadline, dan 1 menit setelah deadline (telat).
const List<Pengingat> daftarPengingat = [
  Pengingat('reminder_24h', Duration(hours: 24), 'Deadline tinggal 1 hari'),
  Pengingat('reminder_6h', Duration(hours: 6), 'Deadline 6 jam lagi'),
  Pengingat('reminder_1h', Duration(hours: 1), '1 JAM LAGI'),
  Pengingat('due', Duration.zero, 'Waktunya habis'),
  Pengingat('overdue', Duration(minutes: -1), 'Kamu telat ngumpulin'),
];

// Isi notifikasi pengingat, versi roast. Kalimatnya dipilih dari panjang
// judul, jadi tugas yang sama selalu dapat kalimat yang sama.
String pesanPengingat(Pengingat pengingat, String judulTugas) {
  List<String> kalimat;
  if (pengingat.jenis == 'reminder_24h') {
    kalimat = [
      '"$judulTugas" besok. JANGAN SOK SANTAI.',
      '"$judulTugas" tinggal sehari. MULAI SEKARANG, PEMALAS.',
    ];
  } else if (pengingat.jenis == 'reminder_6h') {
    kalimat = [
      '"$judulTugas" 6 jam lagi. MASIH BISA MALES?',
      '6 JAM buat "$judulTugas". TUTUP HP-NYA, KERJAKAN.',
    ];
  } else if (pengingat.jenis == 'reminder_1h') {
    kalimat = [
      '1 JAM. "$judulTugas". KERJAKAN SEKARANG JUGA.',
      '"$judulTugas" 60 menit lagi. GERAK ATAU MERANA.',
    ];
  } else if (pengingat.jenis == 'due') {
    kalimat = [
      'WAKTU HABIS. "$judulTugas". NGUMPULIN SANA.',
      '"$judulTugas" DEADLINE SEKARANG. SUBMIT ATAU NANGIS?',
    ];
  } else {
    kalimat = [
      '"$judulTugas" TELAT. MEMALUKAN. CEPETAN.',
      'TELAT NGUMPULIN "$judulTugas". MALES BANGET SIH.',
    ];
  }
  return kalimat[judulTugas.length % kalimat.length];
}

// Plugin yang ngatur notifikasi di HP.
final FlutterLocalNotificationsPlugin _plugin =
    FlutterLocalNotificationsPlugin();

// Jadi true saat notifikasi diketuk. HomeScreen mendengarkan ini
// supaya bisa langsung membuka halaman Notifikasi.
final ValueNotifier<bool> notifikasiDiketuk = ValueNotifier(false);

// Pengaturan tampilan notifikasi: channel Android, prioritas tinggi,
// dan teks panjang yang bisa dibuka penuh.
NotificationDetails _detailNotifikasi(String isi) {
  return NotificationDetails(
    android: AndroidNotificationDetails(
      'roastline_reminders',
      'Pengingat Deadline',
      channelDescription: 'Pengingat tugas Julidline menjelang deadline',
      importance: Importance.max,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(isi),
    ),
    iOS: const DarwinNotificationDetails(),
  );
}

// Bagian khusus Android dari plugin, buat minta izin dan cek pengaturan.
AndroidFlutterLocalNotificationsPlugin? get _android {
  return _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
}

// Dipanggil sekali di main(). Kalau gagal, aplikasi tetap jalan
// tanpa notifikasi HP.
Future<void> mulaiNotifikasiHp() async {
  try {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (respon) {
        notifikasiDiketuk.value = true;
      },
    );
    // Aplikasi dibuka dari notifikasi waktu masih tertutup.
    NotificationAppLaunchDetails? awal = await _plugin
        .getNotificationAppLaunchDetails();
    if (awal != null && awal.didNotificationLaunchApp) {
      notifikasiDiketuk.value = true;
    }
  } catch (e) {
    debugPrint('Notifikasi HP gagal disiapkan: $e');
  }
}

// Minta izin tampilkan notifikasi (Android 13 ke atas) dan izin
// "Alarm & pengingat" supaya notifikasinya tepat waktu.
Future<void> mintaIzinNotifikasi() async {
  try {
    await _android?.requestNotificationsPermission();
    await _android?.requestExactAlarmsPermission();
  } catch (e) {
    debugPrint('Minta izin notifikasi gagal: $e');
  }
}

// Nomor notifikasi dibuat dari id tugas + urutan pengingat. Nomornya selalu
// sama untuk tugas yang sama, jadi bisa dibatalkan lagi nanti.
int _nomorNotifikasi(String idTugas, int urutan) {
  int nomor = 0;
  for (int kode in idTugas.codeUnits) {
    nomor = (nomor * 31 + kode) % 100000000;
  }
  return nomor * 10 + urutan;
}

// Jadwalkan satu notifikasi di waktu tertentu.
Future<void> _jadwalkan(
  int nomor,
  String judul,
  String isi,
  DateTime waktu,
) async {
  tz.TZDateTime kapan = tz.TZDateTime.from(waktu, tz.UTC);
  try {
    // exact = muncul tepat di waktunya walaupun HP lagi mode hemat daya.
    await _plugin.zonedSchedule(
      nomor,
      judul,
      isi,
      kapan,
      _detailNotifikasi(isi),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  } catch (e) {
    // Izin "Alarm & pengingat" ditolak: pakai mode biasa, bisa telat
    // sampai sekitar 1 jam (lebih lama kalau HP mode hemat baterai).
    await _plugin.zonedSchedule(
      nomor,
      judul,
      isi,
      kapan,
      _detailNotifikasi(isi),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}

// Jadwalkan ulang semua pengingat satu tugas. Pengingat yang waktunya
// sudah lewat dilewati.
Future<void> jadwalkanPengingat(Tugas tugas) async {
  await batalkanPengingat(tugas);
  if (tugas.selesai || tugas.id == null) {
    return;
  }
  for (int i = 0; i < daftarPengingat.length; i++) {
    Pengingat pengingat = daftarPengingat[i];
    DateTime waktu = tugas.deadline.subtract(pengingat.sebelumDeadline);
    if (waktu.isBefore(DateTime.now())) {
      continue;
    }
    try {
      await _jadwalkan(
        _nomorNotifikasi(tugas.id!, i),
        pengingat.judul,
        pesanPengingat(pengingat, tugas.judul),
        waktu,
      );
    } catch (e) {
      debugPrint('Pengingat ${pengingat.jenis} gagal dijadwalkan: $e');
    }
  }
}

// Dipanggil saat tugas diselesaikan atau dihapus.
Future<void> batalkanPengingat(Tugas tugas) async {
  if (tugas.id == null) {
    return;
  }
  for (int i = 0; i < daftarPengingat.length; i++) {
    try {
      await _plugin.cancel(_nomorNotifikasi(tugas.id!, i));
    } catch (e) {
      debugPrint('Pengingat gagal dibatalkan: $e');
    }
  }
}

// Dipanggil saat logout, supaya pengingat akun ini tidak muncul lagi.
Future<void> batalkanSemuaPengingat() async {
  try {
    await _plugin.cancelAll();
  } catch (e) {
    debugPrint('Pengingat gagal dibatalkan: $e');
  }
}

// Tampilkan notifikasi saat itu juga. Nomornya dari jam sekarang
// supaya tidak menimpa notifikasi lain.
Future<void> tampilkanSekarang(String judul, String isi) async {
  int nomor = DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000;
  try {
    await _plugin.show(nomor, judul, isi, _detailNotifikasi(isi));
  } catch (e) {
    debugPrint('Notifikasi gagal ditampilkan: $e');
  }
}

// Push dari Firebase (FCM). Butuh file google-services.json dari project
// Firebase (lihat README). Kalau belum ada, push dimatikan dan aplikasi
// tetap jalan seperti biasa.
Future<void> mulaiPush() async {
  try {
    await Firebase.initializeApp();
    await FirebaseMessaging.instance.requestPermission();
    // Token ini dipakai buat ngirim push tes dari Firebase Console.
    String? token = await FirebaseMessaging.instance.getToken();
    debugPrint('Token FCM: $token');

    // Push yang datang saat aplikasi sedang dibuka: tampilkan di HP
    // dan catat di halaman Notifikasi.
    FirebaseMessaging.onMessage.listen((pesan) async {
      String judul = pesan.notification?.title ?? 'Julidline';
      String isi = pesan.notification?.body ?? 'Pesan baru';
      await tampilkanSekarang(judul, isi);
      if (supabase.auth.currentUser != null) {
        await tambahNotifikasi(isi, 'push');
      }
    });
  } catch (e) {
    debugPrint('Push belum aktif (Firebase belum disetel): $e');
  }
}
