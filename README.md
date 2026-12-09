# Julidline

Aplikasi manajemen deadline tugas kuliah yang "nge-roast" kamu kalau nunda tugas. Project mata kuliah PAPB.

**Coba langsung di HP Android:** [Julidline di Google Play](https://play.google.com/store/apps/details?id=id.ac.itk.Julidline)

Backend memakai Supabase (login, database tugas, profil, notifikasi) dan notifikasi pengingat di HP (flutter_local_notifications). Push dari Firebase (FCM) sudah ada kodenya, tinggal disambungkan ke project Firebase.

## Menjalankan

1. Salin `assets/env.example.json` menjadi `assets/env.json`, lalu isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` dari Supabase (Project Settings > API).
2. Jalankan:

```
flutter pub get
flutter run
```

Notifikasi pengingat hanya jalan di emulator atau HP Android, tidak di web.

## Setup Supabase

1. Buka SQL Editor, jalankan isi `supabase/schema.sql`. Isinya tabel `profiles`, `tasks`, `notifications`, trigger pembuat profil, dan Row Level Security (setiap akun hanya bisa melihat datanya sendiri).
2. Authentication > URL Configuration > Redirect URLs: tambahkan `io.supabase.roastline://login-callback/` supaya link reset password dan link konfirmasi daftar di email membuka aplikasi.
3. (Opsional) Authentication > Providers > Email: matikan "Confirm email" supaya setelah daftar langsung masuk tanpa konfirmasi email.

Project Supabase gratis otomatis di-pause kalau seminggu tidak dipakai. Kalau login selalu gagal "Tidak bisa terhubung ke server", buka dashboard Supabase lalu klik **Restore project**.

## Notifikasi

| Jenis | Kapan muncul |
| --- | --- |
| Pengingat di HP | H-24 jam, H-6 jam, H-1 jam, saat deadline, dan 1 menit setelah deadline (walaupun aplikasi ditutup) |
| Halaman Notifikasi | Tugas ditambah, tugas selesai, dan semua pengingat yang sudah lewat |

Pengingat dibatalkan saat tugas diselesaikan, dihapus, atau saat logout.

### Mengaktifkan push Firebase (opsional)

Tanpa Firebase, push dimatikan dan aplikasi tetap jalan.

1. Firebase Console > tambah aplikasi Android dengan package `id.ac.itk.Julidline`.
2. Unduh `google-services.json`, taruh di `android/app/`.
3. Tambahkan plugin `com.google.gms.google-services` di `android/settings.gradle.kts` dan `android/app/build.gradle.kts`.
4. Kirim pesan tes dari Firebase Console > Messaging ke token yang muncul di log (`Token FCM: ...`).

## Use Case dan Halaman

| Use case | Halaman | Fungsi di `database.dart` |
| --- | --- | --- |
| Register | Login > Daftar | `daftarAkun` |
| Login | Login | `masuk` |
| Mereset kata sandi | Login > Lupa Password > link di email > Password Baru | `kirimLinkReset`, `gantiPassword` |
| Logout | Menu bawah Profil > Keluar Akun | `keluarAkun` |
| Melihat profil pengguna | Menu bawah Profil | `muatProfil`, `simpanNama` |
| Melihat daftar tugas | Menu bawah Utama, Jadwal (belum selesai), Riwayat (sudah selesai), Lihat Semua | `muatTugas` |
| Menambah tugas baru | Home > Tombol + | `tambahTugas` |
| Melihat detail tugas | Kartu tugas > Detail Tugas | - |
| Mengedit tugas | Detail Tugas > Edit | `ubahTugas` |
| Menandai tugas selesai | Kartu tugas atau Detail Tugas | `ubahStatusSelesai` |
| Menghapus tugas | Kartu tugas atau Detail Tugas | `hapusTugas` |
| Melihat notifikasi | Lonceng di halaman Utama (langsung ditandai dibaca) | `muatNotifikasi`, `tandaiSemuaDibaca` |

## Struktur

```
lib/
├── main.dart                   # Mulai Supabase & notifikasi, tema (style border), halaman pertama
├── data.dart                   # Class Tugas, Notifikasi, List penyimpan data, dan fungsi bantu
├── database.dart               # Semua urusan Supabase: akun, tugas, profil, notifikasi
├── pengingat.dart              # Notifikasi di HP: pengingat deadline dan push Firebase
├── widgets.dart                # Widget yang dipakai di beberapa halaman (kartu tugas, dialog, header)
└── screens/                    # Satu file untuk setiap halaman
supabase/schema.sql             # Tabel database sesuai ERD
assets/env.json                 # Alamat & kunci Supabase (tidak di-commit)
```

## Build Release

Build release ditandatangani pakai keystore sendiri (bukan debug key). Konfigurasinya ada di `android/app/build.gradle.kts` bagian `signingConfigs`, yang membaca file `android/key.properties`:

```
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=C:/Users/Administrator/upload-keystore.jks
```

`key.properties` dan file `.jks` tidak di-commit (sudah ada di `android/.gitignore`). Simpan cadangan keduanya. Kalau hilang, aplikasi di Play Store tidak bisa di-update lagi.

```
flutter build appbundle --release   # untuk Play Store -> build/app/outputs/bundle/release/app-release.aab
flutter build apk --release         # untuk dipasang langsung di HP
```

Ikon dan splash digambar sendiri lewat `tool/make_icon.py` (Pillow), jadi tidak memakai gambar dari pihak lain. Ikon di dalam aplikasi memakai Material Icons (lisensi Apache 2.0).

## Test

```
flutter test
```
