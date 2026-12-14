# Buna (`buna_3004`)

**Coffee & Beverage Catalog** — Aplikasi katalog dan ensiklopedia minuman kopi serta non-kopi berbasis Flutter untuk Tugas Proyek Akhir mata kuliah Aplikasi Mobile (DIF61144) dan Praktikum Aplikasi Mobile (DIF61145).

## Identitas Proyek (W10)

- **Pengembang**: Regi Heksa Ananda (`2411533004`)
- **Nama Aplikasi**: Buna
- **Tagline**: Find Your Perfect Sip
- **Konsep**: Coffee & Beverage Catalog (Beverage Collection)
- **Nama Proyek Flutter**: `buna_3004`
- **Android `applicationId` / `namespace`**: `dev.appmob.regi.buna_3004`
- **Android Launcher Label**: `Buna`

## Pemetaan Requirement W1–W10

- **W1 (Navigasi & Passing Data)**: Navigasi antar `HomeScreen`, `MenuScreen`, `FavoriteScreen`, dan `BeverageDetailScreen` dengan pengiriman objek `CoffeeModel` beserta `heroTag`, serta navigasi `LoginScreen` dan `RegisterScreen`.
- **W2 (List/Grid, Gambar, Logo Lokal, Font Kustom)**: `ListView` horizontal, `GridView` dua kolom, gambar API dengan fallback, logo lokal `assets/images/buna_logo.png`, serta font kustom `Poppins` di `assets/fonts/`.
- **W3 (Provider & ChangeNotifier)**: `AuthProvider`, `CoffeeProvider`, `FilterProvider`, `FavoriteProvider`, dan `ThemeProvider`.
- **W4 (REST API)**: `CoffeeApiService` mengambil data `GET` JSON dari `https://api.sampleapis.com/coffee/hot` dan `https://api.sampleapis.com/coffee/iced`, menggunakan `CoffeeModel.fromJson`, metadata lokal `CoffeeMetadata`, penanganan `statusCode`, `timeout`, empat state data (`loading`, `loaded`, `empty`, `error`), dan tombol `Retry`.
- **W5 (SQLite & SharedPreferences)**:
  - `LocalDatabaseService` (`sqflite`, `buna_database.db`) menyimpan data profil non-sensitif pengguna (`users`) dan daftar Favorite (`favorites`) yang terhubung dengan Firebase `uid`.
  - `ThemeProvider` (`SharedPreferences`) menyimpan preferensi Light Mode / Dark Mode.
  - Password tidak pernah disimpan di `SharedPreferences` maupun SQLite.
- **W6 (Hero, Animasi Tambahan, Gesture Selain Tap)**:
  - `Hero` animation antara `BeverageCard` dan `BeverageDetailScreen`.
  - `FadeTransition` + `SlideTransition` (beserta reverse transition) pada `BeverageDetailScreen.route`.
  - Gesture non-tap: `onDoubleTap` pada gambar di `BeverageDetailScreen` dan swipe (`Dismissible`) pada `FavoriteScreen`.
- **W7 (Firebase Authentication)**: `AuthService` menggunakan `FirebaseAuth` Email/Password (`signInWithEmailAndPassword`, `createUserWithEmailAndPassword`, `signOut`) dan stream `authStateChanges()` di `AuthProvider` serta `_AuthGate`.
- **W8 (Pengujian)**: Unit test dan widget test memakai fake/mock (`FakeAuthGateway`, `MockClient`, `sqflite_common_ffi` in-memory, `SharedPreferences.setMockInitialValues`).
- **W9 (Release APK & Keystore)**: Konfigurasi signing release di `android/app/build.gradle.kts` dengan `android/key.properties` dan `android/app/buna-release-key.jks`, ikon launcher khusus pada `mipmap-*`, label `Buna`, serta `<uses-permission android:name="android.permission.INTERNET" />` di `AndroidManifest.xml`.

## Aset & Lisensi Font (W2)

- **Logo Aplikasi Lokal**: `assets/images/buna_logo.png` — logo resmi identitas **Buna** (cokelat & krem) yang ditampilkan pada halaman Login, Register, Home, Profile, serta placeholder lokal ketika gambar API belum tersedia atau gagal dimuat.
- **Font Kustom Lokal**: **Poppins** (`Poppins-Regular.ttf`, `Poppins-Medium.ttf`, `Poppins-SemiBold.ttf`, `Poppins-Bold.ttf`) disimpan secara offline di `assets/fonts/`, didaftarkan di `pubspec.yaml`, dan diterapkan global melalui `AppTheme.lightTheme` dan `AppTheme.darkTheme`.
  - **Pembuat / Sumber**: Indian Type Foundry (ITF) — didistribusikan melalui Google Fonts (`https://fonts.google.com/specimen/Poppins`).
  - **Lisensi**: **SIL Open Font License, Version 1.1 (OFL-1.1)** — bebas digunakan, dimodifikasi, dan dibundel di dalam aplikasi komersial maupun non-komersial.

## Langkah Manual Setup Firebase (W7)

File kredensial Firebase tidak disertakan secara palsu di repositori. Sebelum menjalankan fitur autentikasi Firebase pada perangkat Android:

1. Buka [Firebase Console](https://console.firebase.google.com/) dan buat atau pilih proyek Firebase.
2. Tambahkan aplikasi Android dengan package name **`dev.appmob.regi.buna_3004`**.
3. Aktifkan metode sign-in **Email/Password** di menu **Authentication → Sign-in method**.
4. Unduh `google-services.json` lalu simpan ke `android/app/google-services.json` (plugin `com.google.gms.google-services` pada `android/app/build.gradle.kts` akan aktif otomatis saat file ini tersedia).
5. Opsional jika membangun untuk Web/Desktop: jalankan `flutterfire configure` untuk menghasilkan `lib/firebase_options.dart`.

## Build APK Release (W9)

Keystore release lokal telah dibuat pada `android/app/buna-release-key.jks` (alias `buna_release`) dan dikonfigurasi melalui `android/key.properties` (keduanya diabaikan oleh `android/.gitignore`).

```powershell
flutter build apk --release
```

Output APK release yang sudah ditandatangani (`CN=Buna App`):
`build\app\outputs\flutter-apk\app-release.apk`

Untuk memasang ke perangkat Android terhubung:
```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

## Pengujian

```powershell
flutter analyze
flutter test --no-pub
```
