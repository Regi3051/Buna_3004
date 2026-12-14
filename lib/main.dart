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
  final firebaseReady = await _initializeFirebase();
  runApp(BunaApp(firebaseReady: firebaseReady));
}

Future<bool> _initializeFirebase() async {
  try {
    await Firebase.initializeApp();
    return true;
  } catch (_) {
    // Konfigurasi Firebase (google-services.json / firebase_options.dart)
    // belum dipasang oleh pengguna.
    return false;
  }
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
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => (themeProvider ?? ThemeProvider())..loadTheme(),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => authProvider ?? AuthProvider(),
        ),
        ChangeNotifierProvider<CoffeeProvider>(
          create: (_) => coffeeProvider ?? CoffeeProvider(),
        ),
        ChangeNotifierProvider<FilterProvider>(
          create: (_) => filterProvider ?? FilterProvider(),
        ),
        ChangeNotifierProxyProvider2<AuthProvider, CoffeeProvider,
            FavoriteProvider>(
          create: (_) => favoriteProvider ?? FavoriteProvider(),
          update: (_, auth, coffee, favorites) {
            final target = favorites ?? FavoriteProvider();
            target.syncUser(auth.currentUser?.uid);
            target.updateCatalog(coffee.beverages);
            return target;
          },
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: theme.themeMode,
            home: firebaseReady
                ? const _AuthGate()
                : const _FirebaseSetupGuideScreen(),
          );
        },
      ),
    );
  }
}

/// Menentukan halaman yang dapat diakses langsung melalui `StreamBuilder`
/// pada stream Firebase `authStateChanges()`.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late final Stream<UserModel?> _authStream;
  UserModel? _initialUser;

  @override
  void initState() {
    super.initState();
    final authProvider = context.read<AuthProvider>();
    _initialUser = authProvider.currentUser;
    _authStream = authProvider.authStateChanges();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<UserModel?>(
      stream: _authStream,
      initialData: _initialUser,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            ),
          );
        }

        final activeUser = snapshot.data;
        if (activeUser != null) {
          return MainNavigationScreen(
            key: ValueKey('main_nav_${activeUser.uid}'),
          );
        }

        return const LoginScreen();
      },
    );
  }
}

/// Layar informasi apabila file konfigurasi Firebase belum tersedia di proyek.
class _FirebaseSetupGuideScreen extends StatelessWidget {
  const _FirebaseSetupGuideScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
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
                          color: colorScheme.primary,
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
