import 'package:buna_3004/core/constants/preparation_guides.dart';
import 'package:buna_3004/models/coffee_model.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/screens/menu/beverage_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PreparationGuides lokal', () {
    test('menyediakan panduan penyajian untuk menu kopi dan non-kopi', () {
      expect(PreparationGuides.getSteps('hot_1'), isNotNull);
      expect(PreparationGuides.getSteps('hot_9'), isNotNull);
      expect(PreparationGuides.getSteps('iced_3'), isNotNull);
    });

    test('mengembalikan null untuk menu yang belum memiliki panduan', () {
      expect(PreparationGuides.getSteps('hot_999'), isNull);
    });
  });

  group('BeverageDetailScreen', () {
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

    testWidgets('menampilkan data sesuai minuman kopi dan non-kopi yang dipilih', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<FavoriteProvider>(
          create: (_) => FavoriteProvider(),
          child: const MaterialApp(
            home: BeverageDetailScreen(beverage: blackCoffee),
          ),
        ),
      );

      expect(find.text('Black Coffee'), findsWidgets);
      expect(find.text('Coffee'), findsNWidgets(2));
      expect(find.text('Hot'), findsOneWidget);
      expect(find.text('Steeped in hot water, served warm.'), findsOneWidget);
      expect(find.text('Saran Penyajian'), findsOneWidget);
      expect(
        find.text(PreparationGuides.getSteps('hot_1')!.first),
        findsOneWidget,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<FavoriteProvider>(
          create: (_) => FavoriteProvider(),
          child: const MaterialApp(
            home: BeverageDetailScreen(beverage: orangeJuice),
          ),
        ),
      );

      expect(find.text('Orange Juice'), findsWidgets);
      expect(find.text('Non-Coffee'), findsOneWidget);
      expect(find.text('Cold'), findsOneWidget);
      expect(find.text('Fresh oranges'), findsOneWidget);
      expect(
        find.text(PreparationGuides.getSteps('hot_18')!.first),
        findsOneWidget,
      );
    });

    testWidgets('menampilkan pesan fallback saat panduan penyajian belum tersedia', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<FavoriteProvider>(
          create: (_) => FavoriteProvider(),
          child: const MaterialApp(
            home: BeverageDetailScreen(beverage: unknownBeverage),
          ),
        ),
      );

      expect(
        find.text('Preparation guide is not available yet'),
        findsOneWidget,
      );
      expect(find.text('Deskripsi belum tersedia.'), findsOneWidget);
      expect(find.text('Bahan belum tersedia.'), findsOneWidget);
    });

    testWidgets('tombol favorite toggle, animasi Fade+Slide, dan tombol kembali berfungsi', (
      WidgetTester tester,
    ) async {
      final favoriteProvider = FavoriteProvider();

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
                        BeverageDetailScreen.route(orangeJuice),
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

      // Uji toggle tombol favorite dan perubahan state di provider
      expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
      await tester.tap(find.byKey(const Key('detail_favorite_button')));
      await tester.pump();
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
      expect(favoriteProvider.isFavorite(orangeJuice.uniqueId), isTrue);

      // Uji tombol kembali dengan animasi reverse
      await tester.tap(find.byKey(const Key('detail_back_button')));
      await tester.pumpAndSettle();

      expect(find.byType(BeverageDetailScreen), findsNothing);
      expect(find.text('Buka Detail'), findsOneWidget);
    });
  });
}
