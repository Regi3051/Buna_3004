# Audit Requirement Aplikasi Buna (`buna_3004`)

**Pengembang**: Regi Heksa Ananda (`2411533004`)  
**Konsep**: Coffee & Beverage Catalog (*Beverage Collection*)  
**Target SDK / Bahasa**: Flutter stable (`3.47.2`), Dart 3 (`^3.13.2`)

Dokumen ini mencatat hasil pemeriksaan langsung terhadap seluruh berkas pada `lib/`, `pubspec.yaml`, `android/`, dan `test/` terhadap requirement wajib **W1–W10**.

---

## Ringkasan Audit Berkas Proyek

- **`lib/`**: Terdiri dari 25 berkas Dart yang terpisah rapi menurut tanggung jawab (`core/constants`, `core/themes`, `models`, `providers`, `services`, `screens`, `widgets`, dan `main.dart`). Tidak ada file instruksi memasak/resep (`preparation_guides.dart` telah dihapus), dan seluruh istilah UI menggambarkan katalog minuman.
- **`pubspec.yaml`**: Menggunakan `name: buna_3004`, `sdk: ^3.13.2`, dependensi inti (`http`, `provider`, `shared_preferences`, `firebase_core`, `firebase_auth`, `sqflite`, `path`), serta mendaftarkan `assets/images/buna_logo.png` dan font kustom `Poppins` (`assets/fonts/Poppins-*.ttf`).
- **`android/`**: Menggunakan `applicationId` dan `namespace` `dev.appmob.regi.buna_3004`, `MainActivity.kt` pada package `dev.appmob.regi.buna_3004`, `android:label="Buna"`, izin `INTERNET`, ikon launcher khusus pada `mipmap-*`, `google-services.json` dengan `package_name: dev.appmob.regi.buna_3004`, serta signing keystore `android/app/buna-release-key.jks` + `android/key.properties`.

---

## Evaluasi Requirement W1–W10

### W1 — Navigasi dan Passing Data
- **Status saat ini**: Terpenuhi
- **Implementasi yang sudah tersedia**:
  - `lib/screens/main_navigation_screen.dart`: `MainNavigationScreen` dengan 4 tab `NavigationBar` (`Home`, `Menu`, `Favorite`, `Profile`).
  - `lib/screens/home/home_screen.dart`, `lib/screens/menu/menu_screen.dart`, `lib/screens/favorite/favorite_screen.dart`: Mengirim objek `CoffeeModel` dan `heroTag` ke `BeverageDetailScreen.route(...)`.
  - `lib/screens/auth/login_screen.dart` & `lib/screens/auth/register_screen.dart`: Navigasi bolak-balik antara Login dan Register, serta pengalihan otomatis via `_AuthGate` di `lib/main.dart`.
- **Kekurangan**: Tidak ada kekurangan fungsional di kode; pengujian navigasi pada perangkat Android fisik belum dilakukan.
- **File yang perlu diperbaiki**: Tidak ada untuk level kode (cukup verifikasi manual di perangkat).
- **Rencana penyelesaian**: Uji seluruh alur navigasi (termasuk tombol Back Android) di perangkat Android/Emulator setelah APK terpasang.

### W2 — List/Grid dan Gambar, Logo Lokal, serta Font Kustom
- **Status saat ini**: Terpenuhi
- **Implementasi yang sudah tersedia**:
  - `ListView.separated` horizontal (*Featured Beverages*) dan `GridView.builder` 2 kolom (*Popular Beverages*) di `lib/screens/home/home_screen.dart`.
  - `GridView.builder` 2 kolom di `lib/screens/menu/menu_screen.dart` dan `lib/screens/favorite/favorite_screen.dart` memakai `BeverageCard` (`lib/widgets/beverage_card.dart`).
  - Gambar API melalui `Image.network` dilengkapi `loadingBuilder` dan `errorBuilder` fallback.
  - Logo lokal `assets/images/buna_logo.png` (`Image.asset`) tampil di `AuthHeader` (`lib/widgets/auth_header.dart`), `HomeScreen`, `ProfileScreen`, dan layar panduan Firebase di `main.dart`.
  - Font kustom `Poppins` (`Regular`, `Medium`, `SemiBold`, `Bold`) didaftarkan di `pubspec.yaml` dan diterapkan pada `AppTheme.lightTheme` serta `AppTheme.darkTheme` (`lib/core/themes/app_theme.dart`).
- **Kekurangan**: Tidak ada.
- **File yang perlu diperbaiki**: Tidak ada.
- **Rencana penyelesaian**: Sudah selesai dan terverifikasi lewat `flutter analyze` dan widget test.

### W3 — Provider dan ChangeNotifier
- **Status saat ini**: Terpenuhi
- **Implementasi yang sudah tersedia**:
  - `AuthProvider` (`lib/providers/auth_provider.dart`)
  - `CoffeeProvider` (`lib/providers/coffee_provider.dart`)
  - `FavoriteProvider` (`lib/providers/favorite_provider.dart`)
  - `ThemeProvider` (`lib/providers/theme_provider.dart`)
  - Terpasang di `MultiProvider` dalam `lib/main.dart` termasuk `ChangeNotifierProxyProvider<AuthProvider, FavoriteProvider>` untuk sinkronisasi UID.
- **Kekurangan**: Tidak ada.
- **File yang perlu diperbaiki**: Tidak ada.
- **Rencana penyelesaian**: Sudah selesai dan diuji pada seluruh berkas di `test/`.

### W4 — REST API, Model `fromJson`, Service Terpisah, `statusCode`, `timeout`, Empat Keadaan Data, dan Retry
- **Status saat ini**: Terpenuhi
- **Implementasi yang sudah tersedia**:
  - `CoffeeModel.fromJson` di `lib/models/coffee_model.dart` dengan `uniqueId` (`hot_<id>` / `iced_<id>`) dan klasifikasi metadata lokal dari `lib/core/constants/coffee_metadata.dart` (tidak bergantung semata-mata pada nama endpoint).
  - `CoffeeApiService` di `lib/services/coffee_api_service.dart` memanggil `https://api.sampleapis.com/coffee/hot` dan `https://api.sampleapis.com/coffee/iced` via HTTP `GET`, memeriksa `response.statusCode != 200`, menerapkan `.timeout(timeout)`, dan menangani `TimeoutException`, `http.ClientException`, serta `FormatException` dengan `CoffeeApiException`.
  - `CoffeeProvider` mengelola `CoffeeLoadStatus` (`loading`, `loaded`, `empty`, `error`) beserta `retry()`.
  - `HomeScreen` dan `MenuScreen` menampilkan keempat state tersebut dengan tombol `Coba Lagi` / `Muat Ulang`.
- **Kekurangan**: Komentar dokumentasi di `lib/services/coffee_api_service.dart` sebelumnya masih menyebut kata "resep" (diperbaiki pada audit ini); pemanggilan jaringan nyata pada perangkat Android belum diuji langsung.
- **File yang perlu diperbaiki**: `lib/services/coffee_api_service.dart` (sudah diperbarui).
- **Rencana penyelesaian**: Verifikasi pemuatan data dari kedua endpoint API secara langsung saat uji instalasi di perangkat Android.

### W5 — SQLite untuk Data Pengguna & Favorite, serta `SharedPreferences` untuk Pengaturan
- **Status saat ini**: Terpenuhi
- **Implementasi yang sudah tersedia**:
  - `DatabaseHelper` (`lib/services/database_helper.dart`) memakai `sqflite` dengan tabel `users` (`uid`, `full_name`, `email`, `updated_at` — tanpa kolom password) dan tabel `favorites` (`user_uid`, `beverage_unique_id`, `created_at`) dengan `PRIMARY KEY (user_uid, beverage_unique_id)`.
  - `FavoriteProvider` (`lib/providers/favorite_provider.dart`) menyinkronkan favorit berdasarkan Firebase `uid` dan tidak menghapus isi tabel SQLite saat logout.
  - `ThemeProvider` (`lib/providers/theme_provider.dart`) menyimpan preferensi `light`/`dark` di `SharedPreferences` (`buna_theme_mode`).
  - Tidak ada password yang disimpan di `SharedPreferences` ataupun SQLite.
- **Kekurangan**: Pengujian SQLite baru dilakukan dengan `sqflite_common_ffi` in-memory di desktop; belum diuji pada SQLite Android fisik.
- **File yang perlu diperbaiki**: Tidak ada.
- **Rencana penyelesaian**: Verifikasi persistensi Favorite per UID dan preferensi Dark/Light Mode saat aplikasi ditutup & dibuka kembali di perangkat Android.

### W6 — Hero Animation, Animasi Tambahan, dan Gesture Selain Tap
- **Status saat ini**: Terpenuhi
- **Implementasi yang sudah tersedia**:
  - **Hero Animation**: `Hero(tag: heroTag, ...)` antara `BeverageCard` (`lib/widgets/beverage_card.dart`) dan `BeverageDetailScreen` (`lib/screens/menu/beverage_detail_screen.dart`), dengan prefix tag unik per bagian (`featured_`, `popular_`, `menu_`, `favorite_`).
  - **Animasi Tambahan**: `FadeTransition` + `SlideTransition` (beserta reverse animation) di `BeverageDetailScreen.route(...)`.
  - **Gesture Selain Tap**: `GestureDetector(onDoubleTap: ...)` pada gambar di `BeverageDetailScreen` untuk toggle Favorite, dan `Dismissible` (swipe `endToStart`) di `lib/screens/favorite/favorite_screen.dart` untuk menghapus Favorite.
- **Kekurangan**: Tidak ada.
- **File yang perlu diperbaiki**: Tidak ada.
- **Rencana penyelesaian**: Sudah diuji pada `test/beverage_detail_test.dart` dan `test/favorite_test.dart`.

### W7 — Firebase Authentication Email/Password dengan `authStateChanges()`
- **Status saat ini**: Terpenuhi di Kode & Konfigurasi Android (Menunggu Uji Runtime di Perangkat)
- **Implementasi yang sudah tersedia**:
  - `FirebaseAuthGateway` & `FirebaseAuthService` (`lib/services/firebase_auth_service.dart`) menggunakan `FirebaseAuth.instance` (`signInWithEmailAndPassword`, `createUserWithEmailAndPassword`, `signOut`, `authStateChanges()`).
  - `AuthProvider.authStateChanges()` (`lib/providers/auth_provider.dart`) menyediakan stream untuk `StreamBuilder` pada `_AuthGate` (`lib/main.dart`).
  - `android/app/google-services.json` sudah tersedia dengan `package_name: dev.appmob.regi.buna_3004`, dan plugin `com.google.gms.google-services` aktif di `android/app/build.gradle.kts`.
- **Kekurangan**:
  - Belum diuji login/register langsung ke server Firebase pada perangkat Android/Emulator karena build APK masih terhalang NDK lokal dan belum ada perangkat Android terhubung.
  - `lib/firebase_options.dart` belum dibuat (diperlukan jika suatu saat membangun untuk Web/Desktop via `flutterfire configure`; untuk Android sudah cukup dengan `google-services.json`).
- **File yang perlu diperbaiki**: Tidak ada perubahan wajib untuk Android; opsional jalankan `flutterfire configure` untuk target non-Android.
- **Rencana penyelesaian**: Uji Register, Login, persistensi sesi `authStateChanges()`, dan Logout langsung di Firebase Authentication Console → Users setelah APK terpasang di perangkat.

### W8 — Minimal Tiga Pengujian Lulus (Unit Test + Widget Test dengan Fake/Mock)
- **Status saat ini**: Terpenuhi
- **Implementasi yang sudah tersedia**:
  - **29 pengujian lulus** (`flutter test --no-pub`) pada 8 berkas test (`test/auth_service_test.dart`, `test/beverage_detail_test.dart`, `test/coffee_api_service_test.dart`, `test/coffee_model_and_metadata_test.dart`, `test/favorite_test.dart`, `test/menu_filter_test.dart`, `test/profile_logout_test.dart`, `test/widget_test.dart`).
  - Seluruh pengujian memakai fake/mock (`FakeAuthGateway`, `MockClient`, SQLite in-memory `databaseFactoryFfiNoIsolate`, `SharedPreferences.setMockInitialValues`), tanpa koneksi jaringan asli.
- **Kekurangan**: Tidak ada.
- **File yang perlu diperbaiki**: Tidak ada.
- **Rencana penyelesaian**: Jalankan ulang `flutter test --no-pub` setiap kali ada perubahan sebelum commit.

### W9 — APK Release dengan Keystore Sendiri, Ikon, Nama Aplikasi, `INTERNET` Permission, dan Uji Instalasi
- **Status saat ini**: Terpenuhi
- **Implementasi yang sudah tersedia**:
  - Keystore release `android/app/buna-release-key.jks` (alias `buna_release`, `CN=Buna App`) dan `android/key.properties` dikonfigurasi di `android/app/build.gradle.kts`.
  - NDK `30.0.16248370` dikonfigurasi di `android/app/build.gradle.kts` dan `android/build.gradle.kts` agar seluruh subproject plugin memakai NDK terpasang.
  - Ikon launcher kustom tersedia di `android/app/src/main/res/mipmap-*/ic_launcher.png`.
  - Nama launcher `android:label="Buna"` dan `<uses-permission android:name="android.permission.INTERNET" />` ada di `android/app/src/main/AndroidManifest.xml`.
  - `flutter build apk --release` berhasil menghasilkan `build\app\outputs\flutter-apk\app-release.apk` (52.3 MB), terverifikasi `apksigner` dengan sertifikat `CN=Buna App`, dan berhasil diinstal ke perangkat `Infinix X6853` via `adb install -r` (`Success`).
- **Kekurangan**: Pengujian interaksi UI manual secara langsung di layar perangkat fisik dilakukan oleh pengguna.
- **File yang perlu diperbaiki**: Tidak ada.
- **Rencana penyelesaian**: Pengguna melakukan uji coba akhir fitur Login/Register Firebase, API, Filter, Favorite SQLite, dan Dark Mode pada aplikasi Buna yang sudah terpasang di `Infinix X6853`.

### W10 — Nama Proyek, `applicationId`, dan Nama Aplikasi Android Sesuai Format NIM
- **Status saat ini**: Terpenuhi
- **Implementasi yang sudah tersedia**:
  - Nama proyek Dart/Flutter di `pubspec.yaml`: `buna_3004`.
  - `applicationId` dan `namespace` di `android/app/build.gradle.kts`: `dev.appmob.regi.buna_3004`.
  - `MainActivity.kt` berada di `android/app/src/main/kotlin/dev/appmob/regi/buna_3004/MainActivity.kt` dengan `package dev.appmob.regi.buna_3004`.
  - Nama aplikasi Android di `android/app/src/main/AndroidManifest.xml`: `android:label="Buna"`.
  - Seluruh import internal Dart memakai `package:buna_3004/...`.
- **Kekurangan**: Tidak ada pada kode; folder proyek saat ini sudah bernama `buna_3004` di dalam folder induk `Buna_3004`.
- **File yang perlu diperbaiki**: Tidak ada.
- **Rencana penyelesaian**: Sudah sesuai format `buna_3004` / `dev.appmob.regi.buna_3004` / `Buna` untuk Regi Heksa Ananda (`2411533004`).
