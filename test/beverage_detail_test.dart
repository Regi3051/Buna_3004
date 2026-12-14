import 'package:buna_3004/models/coffee_model.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/screens/menu/beverage_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_auth_gateway.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BeverageDetailScreen Katalog, Hero, Gesture, dan Dark Mode', () {
    const blackCoffee = CoffeeModel(
      id: 1,
      uniqueId: 'hot_1',
      title: 'Black Coffee',
      description: 'Steeped in hot water, served warm.',
      ingredients: ['Coffee'],
      image: '',
      sourceCategory: SourceCategory.hotEndpoint,
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.hot,
    );

    const orangeJuice = CoffeeModel(
      id: 18,
      uniqueId: 'hot_18',
      title: 'Orange Juice',
      description: 'Freshly squeezed orange juice served cold over ice.',
      ingredients: ['Fresh oranges', 'Ice'],
      image: '',
      sourceCategory: SourceCategory.hotEndpoint,
      beverageType: BeverageType.nonCoffee,
      temperature: BeverageTemperature.cold,
    );

    const unknownBeverage = CoffeeModel(
      id: 999,
      uniqueId: 'hot_999',
      title: 'Signature Mystery',
      description: '',
      ingredients: [],
      image: '',
      sourceCategory: SourceCategory.hotEndpoint,
      beverageType: BeverageType.nonCoffee,
      temperature: BeverageTemperature.cold,
    );

    testWidgets('menampilkan informasi katalog kopi dan non-kopi tanpa tutorial resep', (
      WidgetTester tester,
    ) async {
      final db = createInMemoryDatabaseHelper();
      final favProvider = FavoriteProvider(databaseHelper: db);
      await favProvider.syncUser('uid_1');

      await tester.pumpWidget(
        ChangeNotifierProvider<FavoriteProvider>.value(
          value: favProvider,
          child: const MaterialApp(
            home: BeverageDetailScreen(beverage: blackCoffee),
          ),
        ),
      );

      expect(find.text('Black Coffee'), findsWidgets);
      expect(find.text('Coffee'), findsNWidgets(3));
      expect(find.text('Hot'), findsNWidgets(2));
      expect(find.text('Steeped in hot water, served warm.'), findsOneWidget);
      expect(find.text('Informasi Katalog'), findsOneWidget);
      expect(find.text('Komposisi (Ingredients)'), findsOneWidget);
      expect(find.text('Saran Penyajian'), findsNothing);

      await tester.pumpWidget(
        ChangeNotifierProvider<FavoriteProvider>.value(
          value: favProvider,
          child: const MaterialApp(
            home: BeverageDetailScreen(beverage: orangeJuice),
          ),
        ),
      );

      expect(find.text('Orange Juice'), findsWidgets);
      expect(find.text('Non-Coffee'), findsNWidgets(2));
      expect(find.text('Cold'), findsNWidgets(2));
      expect(find.text('Fresh oranges'), findsOneWidget);

      await db.close();
    });

    testWidgets('menangani deskripsi dan komposisi kosong', (
      WidgetTester tester,
    ) async {
      final db = createInMemoryDatabaseHelper();
      final favProvider = FavoriteProvider(databaseHelper: db);

      await tester.pumpWidget(
        ChangeNotifierProvider<FavoriteProvider>.value(
          value: favProvider,
          child: const MaterialApp(
            home: BeverageDetailScreen(beverage: unknownBeverage),
          ),
        ),
      );

      expect(find.text('Deskripsi belum tersedia.'), findsOneWidget);
      expect(find.text('Komposisi belum tersedia.'), findsOneWidget);

      await db.close();
    });

    testWidgets('Hero animation, Fade+Slide, double-tap favorite, dan tombol kembali berfungsi', (
      WidgetTester tester,
    ) async {
      final db = createInMemoryDatabaseHelper();
      final favoriteProvider = FavoriteProvider(databaseHelper: db);
      await favoriteProvider.syncUser('uid_1');

      await tester.pumpWidget(
        ChangeNotifierProvider<FavoriteProvider>.value(
          value: favoriteProvider,
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        BeverageDetailScreen.route(
                          orangeJuice,
                          heroTag: 'test_hero_hot_18',
                        ),
                      );
                    },
                    child: const Text('Buka Detail'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Detail'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.byType(FadeTransition), findsWidgets);
      expect(find.byType(SlideTransition), findsWidgets);

      await tester.pumpAndSettle();
      expect(find.byType(BeverageDetailScreen), findsOneWidget);
      expect(find.byType(Hero), findsOneWidget);

      // Uji gesture double-tap pada gambar untuk toggle Favorite
      final imageArea = find.byKey(const Key('detail_image_double_tap'));
      await tester.tap(imageArea);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(imageArea);
      await tester.pumpAndSettle();

      expect(favoriteProvider.isFavorite(orangeJuice.uniqueId), isTrue);
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

      // Uji tombol favorite di AppBar
      await tester.tap(find.byKey(const Key('detail_favorite_button')));
      await tester.pumpAndSettle();
      expect(favoriteProvider.isFavorite(orangeJuice.uniqueId), isFalse);

      // Uji tombol kembali dengan animasi reverse
      await tester.tap(find.byKey(const Key('detail_back_button')));
      await tester.pumpAndSettle();

      expect(find.byType(BeverageDetailScreen), findsNothing);
      expect(find.text('Buka Detail'), findsOneWidget);

      await db.close();
    });
  });
}
