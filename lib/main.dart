import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_strings.dart';
import 'core/themes/app_theme.dart';
import 'models/user_model.dart';
import 'providers/auth_provider.dart';
import 'providers/coffee_provider.dart';
import 'providers/favorite_provider.dart';
import 'providers/filter_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main_navigation_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = true;
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Konfigurasi Firebase belum dipasang oleh pengguna.
    firebaseReady = false;
  }
  runApp(BunaApp(firebaseReady: firebaseReady));
}

/// Root widget aplikasi Buna.
class BunaApp extends StatelessWidget {
  const BunaApp({
    super.key,
    this.firebaseReady = true,
    this.authProvider,
    this.coffeeProvider,
    this.filterProvider,
    this.favoriteProvider,
    this.themeProvider,
  });

  final bool firebaseReady;
  final AuthProvider? authProvider;
  final CoffeeProvider? coffeeProvider;
  final FilterProvider? filterProvider;
  final FavoriteProvider? favoriteProvider;
  final ThemeProvider? themeProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => (themeProvider ?? ThemeProvider())..loadTheme(),
        ),
        ChangeNotifierProvider(create: (_) => authProvider ?? AuthProvider()),
        ChangeNotifierProvider(
          create: (_) => coffeeProvider ?? CoffeeProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => filterProvider ?? FilterProvider(),
        ),
        ChangeNotifierProxyProvider2<AuthProvider, CoffeeProvider,
            FavoriteProvider>(
          create: (_) => favoriteProvider ?? FavoriteProvider(),
          update: (_, auth, coffee, favorites) =>
              (favorites ?? FavoriteProvider())
                ..syncUser(auth.currentUser?.uid)
                ..updateCatalog(coffee.beverages),
        ),
      ],
      builder: (context, _) => MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: context.watch<ThemeProvider>().themeMode,
        home: firebaseReady
            ? const _AuthGate()
            : const _FirebaseSetupGuideScreen(),
      ),
    );
  }
}

/// Menentukan akses halaman utama lewat stream `authStateChanges()`.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late final Stream<UserModel?> _authStream;
  late final UserModel? _initialUser;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _initialUser = auth.currentUser;
    _authStream = auth.authStateChanges();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: _authStream,
      initialData: _initialUser,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) return const LoginScreen();
        return MainNavigationScreen(key: ValueKey('main_nav_${user.uid}'));
      },
    );
  }
}

class _FirebaseSetupGuideScreen extends StatelessWidget {
  const _FirebaseSetupGuideScreen();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          AppStrings.logoAssetPath,
                          width: 64,
                          height: 64,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Konfigurasi Firebase Diperlukan',
                        style: textTheme.headlineSmall?.copyWith(
                          color: primary,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Tambahkan google-services.json ke folder android/app/ '
                        'dari Firebase Console (aktifkan Email/Password Sign-In) '
                        'atau jalankan flutterfire configure sebelum menjalankan aplikasi.',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
