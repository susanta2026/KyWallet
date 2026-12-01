# KyWallet

Aplikasi pencatat keuangan offline (Flutter + SQLite).

## Build APK lewat GitHub Actions
1. Buat repository baru di GitHub.
2. Upload **isi** folder proyek ini ke root repository (file `pubspec.yaml` dan folder `.github`, `android`, `lib` harus berada di root, bukan di dalam subfolder).
3. Buka tab **Actions** → workflow **Build KyWallet APK** (jalan otomatis saat push; atau klik **Run workflow**).
4. Setelah centang hijau, buka run tersebut → bagian **Artifacts** → unduh **KyWallet-apk** (ZIP berisi `app-release.apk`).
5. Ekstrak lalu pasang `app-release.apk` di Android (izinkan "instal dari sumber tidak dikenal").

## Struktur
- `lib/models` model data · `lib/services` SQLite & PDF · `lib/controllers` state (Provider)
- `lib/screens` layar · `lib/widgets` komponen · `lib/theme`, `lib/utils`
- `android/` konfigurasi Gradle (Kotlin DSL, Java 17) · `.github/workflows/build-apk.yml`

APK ditandatangani dengan debug key agar langsung bisa dipasang. Untuk rilis ke Play Store, ganti dengan keystore sendiri.
