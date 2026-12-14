# Buna (`buna_3004`)

**Coffee & Beverage Catalog (*Beverage Collection*)** — Aplikasi mobile berbasis Flutter untuk menjelajahi katalog dan informasi minuman kopi serta non-kopi, memenuhi Tugas Proyek Akhir mata kuliah **Aplikasi Mobile (DIF61144)** dan **Praktikum Aplikasi Mobile (DIF61145)**.

---

## 1. Deskripsi Aplikasi
**Buna** (*"Find Your Perfect Sip"*) adalah aplikasi katalog dan ensiklopedia minuman kopi maupun non-kopi yang mengambil data langsung dari REST API SampleAPIs (`hot` dan `iced`), mengklasifikasikan jenis serta suhu penyajian menggunakan metadata lokal, menyediakan sistem autentikasi Firebase per pengguna, serta menyimpan daftar minuman favorit secara persisten di SQLite berdasarkan Firebase UID.

## 2. Tujuan Aplikasi
- Menyediakan referensi katalog minuman kopi dan non-kopi beserta deskripsi dan komposisinya (*ingredients*).
- Memudahkan pengguna menyaring minuman berdasarkan jenis (*Kopi* / *Non-Kopi*) dan suhu penyajian (*Panas* / *Dingin*).
- Menerapkan praktik arsitektur Flutter berbasis **Provider**, integrasi **REST API**, **SQLite**, **SharedPreferences**, **Firebase Authentication**, animasi & gesture (**Hero**, transisi halaman, **Dismissible**, **RefreshIndicator**), pengujian otomatis (**unit & widget test**), serta release signing Android (**W1–W10**).

## 3. Target Pengguna
- Penikmat kopi dan minuman kafe yang ingin mengenal ragam minuman panas maupun dingin beserta komposisinya.
- Mahasiswa/pengembang yang mempelajari implementasi catalog app Flutter dengan state management Provider, SQLite multi-user, dan Firebase Authentication.

## 4. Fitur Aplikasi
- **Autentikasi Firebase**: Login dan Register menggunakan Email/Password beserta validasi input, toggle show/hide password, pemetaan error ke Bahasa Indonesia, dan proteksi rute otomatis lewat `authStateChanges()`.
- **Home**: Header sambutan pengguna login, bagian *Featured Beverages* (`ListView.separated` horizontal), *Popular Beverages* (`GridView.builder` 2 kolom responsif), dan tombol *Explore Menu*.
- **Menu & Filter Gabungan**: Daftar katalog gabungan endpoint `hot` dan `iced` dalam `GridView.builder` dua kolom, tombol Refresh + `RefreshIndicator` (pull-to-refresh), serta satu tombol Filter yang membuka Modal Bottom Sheet (*Jenis Minuman* × *Suhu Penyajian*, 9 kombinasi dengan logika `AND` + `Reset`).
- **Detail Minuman**: Gambar besar dengan **Hero Animation** (beserta `FadeTransition` + `SlideTransition`), badge kategori & suhu, deskripsi, komposisi (*ingredients*), informasi katalog, tombol Favorite, serta gesture double-tap pada gambar.
- **Favorite per Akun (SQLite)**: Tambah/hapus favorit dari Home, Menu, Detail, dan tab Favorite dengan sinkronisasi real-time antarhalaman, gesture swipe-to-delete (`Dismissible` + `SnackBar`), dan pemisahan data per Firebase UID (tidak terhapus saat logout).
- **Profile & Tema**: Informasi akun dari Firebase, `Switch` Light/Dark Mode persisten via `SharedPreferences` (`is_dark_mode`), informasi aplikasi & versi, serta dialog konfirmasi Logout (tombol Back Android setelah logout tidak dapat kembali ke halaman utama).

## 5. Teknologi yang Digunakan
- **Framework & Bahasa**: Flutter (Material Design 3) & Dart 3 (`sdk: ^3.13.2`)
- **State Management**: `provider` (`^6.1.5+1`)
- **Networking**: `http` (`^1.6.0`)
- **Autentikasi**: `firebase_core` (`^5.2.0`), `firebase_auth` (`^7.1.0`)
- **Database Lokal**: `sqflite` (`^2.4.7`), `path` (`^1.9.1`)
- **Penyimpanan Preferensi**: `shared_preferences` (`^2.5.6`)
- **Testing**: `flutter_test`, `http/testing` (`MockClient`), `sqflite_common_ffi` (`^2.4.8`)
- **Aset Lokal**:
  - Logo: `assets/images/buna_logo.png`
  - Font kustom offline: **Poppins** (`assets/fonts/Poppins-{Regular,Medium,SemiBold,Bold}.ttf`) karya Indian Type Foundry (ITF) / Google Fonts dengan lisensi **SIL Open Font License, Version 1.1 (OFL-1.1)**.

## 6. REST API
Menggunakan dua endpoint publik dengan metode `GET` JSON melalui [coffee_api_service.dart](lib/services/coffee_api_service.dart):
- Hot: `https://api.sampleapis.com/coffee/hot`
- Iced: `https://api.sampleapis.com/coffee/iced`

Fitur integrasi API:
- `CoffeeApiService` menyediakan `getHotBeverages()`, `getIcedBeverages()`, dan `getAllBeverages()` dengan dependency injection `http.Client`, pemeriksaan `statusCode != 200`, `timeout` 15 detik, dekode UTF-8 aman, dan penanganan error (`CoffeeApiException`).
- [coffee_model.dart](lib/models/coffee_model.dart) memakai `CoffeeModel.fromJson()` dengan `uniqueId` (`hot_<id>` / `iced_<id>`) agar ID kedua endpoint tidak bentrok, serta menangani field kosong/null dan URL gambar tidak valid.
- Klasifikasi `Coffee`/`Non-Coffee` dan `Hot`/`Cold` memakai [coffee_metadata.dart](lib/core/constants/coffee_metadata.dart) (override `uniqueId` + fallback kata kunci), tidak menganggap endpoint `hot` otomatis panas maupun `iced` otomatis dingin.
- UI (`HomeScreen` & `MenuScreen`) menangani empat state (`loading`, `loaded`, `empty`, `error`) beserta tombol **Coba Lagi** / **Muat Ulang**.

## 7. Firebase Authentication
- Dikelola oleh [firebase_auth_service.dart](lib/services/firebase_auth_service.dart) (`AuthGateway` + `FirebaseAuthGateway`) dan [auth_provider.dart](lib/providers/auth_provider.dart).
- Mendukung `registerWithEmail()` (termasuk `updateDisplayName`), `loginWithEmail()`, `logout()`, dan stream `authStateChanges()`.
- `_AuthGate` di [main.dart](lib/main.dart) memakai `StreamBuilder` pada `authStateChanges()` sebagai sumber akses utama (tanpa boolean lokal dan tanpa menyimpan password di SQLite/SharedPreferences).

## 8. Provider (`MultiProvider`)
Seluruh provider didaftarkan satu kali di root [main.dart](lib/main.dart):
- **`ThemeProvider`**: Mengelola `ThemeMode` Light/Dark via `SharedPreferences`.
- **`AuthProvider`**: Mengelola status autentikasi Firebase dan profil user aktif.
- **`CoffeeProvider`**: Mengelola pengambilan dan status daftar minuman dari REST API.
- **`FilterProvider`**: Mengelola pilihan filter `BeverageTypeFilter` (`all`, `coffee`, `nonCoffee`) & `TemperatureFilter` (`all`, `hot`, `cold`) dengan logika `AND`.
- **`FavoriteProvider`**: Terhubung via `ChangeNotifierProxyProvider2<AuthProvider, CoffeeProvider, FavoriteProvider>` untuk menyinkronkan favorit SQLite berdasarkan Firebase `uid` serta melengkapi data hasil migrasi lama saat katalog API dimuat.

UI membaca state memakai `context.watch<...>()` dan memanggil aksi memakai `context.read<...>()`.

## 9. Dokumentasi Database SQLite
Dikelola oleh [local_database_service.dart](lib/services/local_database_service.dart):
- **Nama Database**: `buna_database.db`
- **Versi Database**: `2` (mendukung migrasi skema lewat `_onUpgrade` dari versi 1 ke versi 2)
- **Tabel `users`**:
  - `uid` (`TEXT`, **PRIMARY KEY**)
  - `full_name` (`TEXT NOT NULL`)
  - `email` (`TEXT NOT NULL`)
  - `updated_at` (`TEXT NOT NULL`)
- **Tabel `favorites`**:
  - `id` (`INTEGER`, **PRIMARY KEY AUTOINCREMENT**)
  - `user_uid` (`TEXT NOT NULL`)
  - `beverage_unique_id` (`TEXT NOT NULL`)
  - `title` (`TEXT NOT NULL`)
  - `description` (`TEXT`)
  - `image_url` (`TEXT`)
  - `ingredients_json` (`TEXT`)
  - `beverage_type` (`TEXT`)
  - `temperature` (`TEXT`)
  - `source_category` (`TEXT`)
  - `created_at` (`TEXT`)
  - **Unique Constraint**: `UNIQUE (user_uid, beverage_unique_id)`
- **Operasi CRUD** (semua memakai query berparameter `where` + `whereArgs` untuk mencegah SQL injection):
  - `insertFavorite({required String userUid, required CoffeeModel beverage})`
  - `getFavorites(String userUid)` & `getFavoriteIds(String userUid)`
  - `updateFavoriteMetadata({required String userUid, required CoffeeModel beverage})`
  - `deleteFavorite({required String userUid, required String beverageUniqueId})`
  - `upsertUser(UserModel user)` & `getUserByUid(String uid)`

## 10. SharedPreferences
- **Preferensi Tema**: `ThemeProvider` menyimpan status tema pada key **`is_dark_mode`** (`bool`), tetap dipertahankan saat logout dan dimuat kembali saat aplikasi dibuka.
- **Migrasi Satu Kali**: `FavoriteProvider` memeriksa key daftar ID favorit format lama di `SharedPreferences`; bila tersedia, data dimigrasikan ke SQLite, dilengkapi dengan data API, lalu key lama dihapus hanya setelah tersimpan dan terverifikasi di SQLite (bila API belum tersedia, data lama tetap dipertahankan beserta pemberitahuan di UI). Favorite aktif sepenuhnya disimpan di SQLite.

## 11. Struktur Folder Proyek

```text
buna_3004/
  assets/
    fonts/
      Poppins-{Regular,Medium,SemiBold,Bold}.ttf
    images/
      buna_logo.png
  android/
    app/
      src/main/
        AndroidManifest.xml
        kotlin/dev/appmob/regi/buna_3004/MainActivity.kt
        res/mipmap-*/ic_launcher.png
      build.gradle.kts
    build.gradle.kts
    key.properties.example
  docs/
    requirement_audit.md
  lib/
    main.dart
    core/
      constants/
        app_colors.dart
        app_strings.dart
        app_validators.dart
        coffee_metadata.dart
      themes/
        app_theme.dart
    models/
      coffee_model.dart
      user_model.dart
    providers/
      auth_provider.dart
      coffee_provider.dart
      favorite_provider.dart
      filter_provider.dart
      theme_provider.dart
    screens/
      auth/
        login_screen.dart
        register_screen.dart
      favorite/
        favorite_screen.dart
      home/
        home_screen.dart
      menu/
        beverage_detail_screen.dart
        menu_screen.dart
      profile/
        profile_screen.dart
      main_navigation_screen.dart
    services/
      coffee_api_service.dart
      database_helper.dart
      firebase_auth_service.dart
      local_database_service.dart
    widgets/
      auth_header.dart
      beverage_card.dart
      filter_menu_bottom_sheet.dart
  test/
    helpers/fake_auth_gateway.dart
    auth_service_test.dart
    beverage_detail_test.dart
    coffee_api_service_test.dart
    coffee_model_and_metadata_test.dart
    favorite_test.dart
    menu_filter_test.dart
    profile_logout_test.dart
    widget_test.dart
  pubspec.yaml
  README.md
```

## 12. Cara Menjalankan Aplikasi
1. Pastikan konfigurasi lokal Firebase (`android/app/google-services.json`) sudah dipasang sesuai langkah pada Bagian 13.
2. Ambil seluruh dependency Flutter:
   ```powershell
   flutter pub get
   ```
3. Jalankan pada emulator atau perangkat Android terhubung:
   ```powershell
   flutter run
   ```

## 13. Konfigurasi Firebase (Lokal — Wajib pada Komputer Baru)
File kredensial Firebase tidak disertakan di repositori maupun arsip source ZIP. Sebelum menjalankan fitur autentikasi pada perangkat lain:
1. Buka [Firebase Console](https://console.firebase.google.com/) dan buat atau pilih proyek Firebase Anda.
2. Daftarkan aplikasi Android dengan package name **`dev.appmob.regi.buna_3004`**.
3. Pada menu **Authentication → Sign-in method**, aktifkan provider **Email/Password**.
4. Unduh file `google-services.json` lalu simpan di `android/app/google-services.json`. Plugin `com.google.gms.google-services` pada [android/app/build.gradle.kts](android/app/build.gradle.kts) akan aktif otomatis saat file ini tersedia.
5. *(Opsional untuk target Web/Desktop)* Jalankan `flutterfire configure` untuk menghasilkan `lib/firebase_options.dart`.

## 14. Cara Menjalankan Test
Seluruh unit test dan widget test memakai fake/mock (`FakeAuthGateway`, `MockClient`, `sqflite_common_ffi` in-memory, `SharedPreferences.setMockInitialValues`), tanpa koneksi jaringan asli maupun akun Firebase sungguhan:

```powershell
flutter analyze
flutter test --no-pub
```

*(Catatan Windows bila terdapat HTTP proxy sistem yang memblokir koneksi WebSocket test lokal: tambahkan `$env:NO_PROXY='127.0.0.1,localhost'; $env:HTTP_PROXY=''; $env:HTTPS_PROXY='';` sebelum `flutter test --no-pub`.)*

## 15. Konfigurasi Signing & Cara Membuat APK Release
File rahasia keystore (`*.jks`) dan `android/key.properties` tidak disertakan di repositori/ZIP dan diabaikan oleh `.gitignore`. Pada komputer baru:
1. Buat keystore lokal menggunakan `keytool` (ganti path/alias sesuai kebutuhan Anda):
   ```powershell
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore android\app\buna-personal-key.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias buna_personal
   ```
2. Salin contoh konfigurasi [android/key.properties.example](android/key.properties.example) menjadi `android/key.properties`, lalu isi `storePassword`, `keyPassword`, `keyAlias`, dan `storeFile` milik Anda.
3. Build APK release (fat APK):
   ```powershell
   flutter build apk --release
   ```
4. Output tersedia di `build\app\outputs\flutter-apk\app-release.apk`. Untuk memasang ke perangkat Android terhubung via ADB:
   ```powershell
   adb install build\app\outputs\flutter-apk\app-release.apk
   ```

## 16. Cara Membuat Source ZIP Pengumpulan
Saat mengemas arsip **`AppMob-UAS-[NIM]-[NamaLengkap]-source.zip`** (contoh untuk proyek ini: `AppMob-UAS-2411533004-RegiHeksaAnanda-source.zip`):

**Jangan sertakan folder/file rahasia & artefak build berikut:**
- `build/`
- `.dart_tool/`
- `.gradle/` dan `android/.gradle/`
- `android/app/*.jks` / `*.keystore`
- `android/key.properties`
- `android/app/google-services.json` dan `lib/firebase_options.dart`
- `android/local.properties`

**Contoh perintah PowerShell dari dalam folder proyek `buna_3004`** (menyalin source bersih ke folder sementara lalu menyimpannya sebagai ZIP di folder induk `Buna_3004\` tanpa file rahasia/build):
```powershell
$zipName = "AppMob-UAS-2411533004-RegiHeksaAnanda-source.zip"
$staging = Join-Path $env:TEMP "buna_source_staging"
if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
robocopy "." "$staging\buna_3004" /E /XD build .dart_tool .gradle .git .idea /XF *.jks *.keystore key.properties google-services.json firebase_options.dart local.properties *.apk *.zip
Compress-Archive -Path "$staging\buna_3004" -DestinationPath "..\$zipName" -Force
Remove-Item $staging -Recurse -Force
```

> **Catatan penting pengguna ZIP:** Proyek dari arsip source ZIP belum berisi `android/app/google-services.json`, `android/key.properties`, maupun `.dart_tool/`. Penerima ZIP perlu menjalankan `flutter pub get`, memasang `google-services.json` dari Firebase Console miliknya, serta menyiapkan `android/key.properties` (lihat `android/key.properties.example`) bila ingin membangun APK release.
