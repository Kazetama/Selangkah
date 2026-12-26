# Selangkah

> *"Perubahan besar tidak dimulai dari hal yang besar, melainkan dari satu langkah kecil setiap hari."*

**Selangkah** adalah aplikasi Flutter *offline-first* untuk menemani perjalanan perubahan hidupmu: mulai dari **Hari ke-1**, mencatat kebiasaan & aktivitas setiap hari, merayakan milestone konsistensi, hingga satu per satu **Wishlist impian** tercapai.

## Fitur Utama

- **Banyak Wishlist & Kebiasaan Pendukung**: Tambahkan berbagai impian/target perubahan (mis. mulai rutin gym, pola hidup sehat, belajar skill baru) beserta target waktunya, lalu tautkan kebiasaan harian pendukung.
- **Hari Ini (Fokus Aksi)**:
  - Menampilkan badge **Hari ke-N**, **Streak & Rekor Terbaik**, serta **Level & XP** ringan.
  - Memfilter otomatis kebiasaan sesuai hari aktif (`activeDays`) dan memisahkan jadwal hari lain.
  - Check-in harian (**"Gimana progresmu hari ini?"**) lengkap dengan pilihan mood, refleksi, dan pencatatan aktivitas tambahan hari ini.
- **Perjalanan (Timeline Hari ke-1 .. Hari ke-N)**:
  - Menyimpan riwayat permanen setiap tanggal (kebiasaan yang selesai tetap terekam aman dengan *snapshot* judul, aktivitas yang dilakukan, dan refleksi harian).
  - Gamifikasi ringan: Level/XP dan 7 Lencana Milestone (*Langkah Pertama*, *Mulai Ritme*, *Pejuang 7 Hari*, *Dua Minggu Tangguh*, *Sebulan Berubah*, *Impian Tercapai*, *Penjaga Refleksi*).
- **Pengingat Pagi & Malam (Offline)**:
  - **Pengingat Pagi**: semangat memulai langkah kecil hari ini.
  - **Check-in Malam**: pengingat harian *"Gimana progresmu hari ini?"*.
  - Deteksi zona waktu perangkat otomatis dan fallback aman untuk izin *Exact Alarm* Android 14+.
- **Dukungan Tema Terang, Gelap, & Ikuti Sistem** serta **migrasi otomatis** dari penyimpanan Selangkah v1.

## Struktur Folder (`lib/`)

```text
lib/
├── main.dart                         # Entry point & tema Material 3
├── data/
│   ├── app_controller.dart           # State management terpusat (ChangeNotifier + DI)
│   ├── models/
│   │   ├── app_settings.dart         # Profil, tanggal Hari ke-1, jadwal notif, tema
│   │   ├── daily_log.dart            # Riwayat permanen harian (habit, aktivitas, mood, refleksi)
│   │   ├── habit_category.dart       # Kategori perubahan hidup
│   │   ├── habit_step.dart           # Kebiasaan harian & jadwal hari aktif
│   │   ├── journey_summary.dart      # Kalkulasi streak, XP, level, & lencana milestone
│   │   └── wishlist_item.dart        # Target impian / wishlist
│   └── services/
│       ├── notification_service.dart # Notifikasi lokal Pagi & Malam offline
│       └── storage_service.dart      # SharedPreferences JSON + migrasi v1 -> v2
├── pages/
│   ├── home_page.dart                # Shell 4 tab + lifecycle observer pergantian hari
│   ├── onboarding_page.dart          # Onboarding 3 langkah
│   ├── today_page.dart               # Tab Hari Ini
│   ├── journey_page.dart             # Tab Perjalanan (Timeline & Milestone)
│   ├── wishlist_page.dart            # Tab Wishlist
│   ├── settings_page.dart            # Tab Pengaturan
│   └── loading_page.dart             # Layar muat awal
├── components/                       # Kartu & dialog form StatefulWidget
└── utils/habit_ui_helpers.dart       # Warna, ikon, dan format tanggal Indonesia
```

## Menjalankan & Pengujian

```bash
dart analyze
flutter test
flutter run
```
