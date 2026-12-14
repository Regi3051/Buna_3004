import 'package:buna_3004/core/constants/coffee_metadata.dart';
import 'package:buna_3004/models/coffee_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CoffeeModel JSON parsing', () {
    test('menghasilkan uniqueId berbeda untuk id sama dari dua endpoint', () {
      final hotJson = {
        'id': 1,
        'title': 'Black Coffee',
        'description': 'Steeped in hot water, served warm.',
        'ingredients': ['Coffee'],
        'image': 'https://example.com/hot.jpg',
      };
      final icedJson = {
        'id': 1,
        'title': 'Iced Coffee',
        'description': 'A coffee with ice.',
        'ingredients': ['Coffee', 'Ice'],
        'image': 'https://example.com/iced.jpg',
      };

      final hotDrink = CoffeeModel.fromJson(
        hotJson,
        sourceCategory: SourceCategory.hotEndpoint,
      );
      final icedDrink = CoffeeModel.fromJson(
        icedJson,
        sourceCategory: SourceCategory.icedEndpoint,
      );

      expect(hotDrink.id, 1);
      expect(icedDrink.id, 1);
      expect(hotDrink.uniqueId, 'hot_1');
      expect(icedDrink.uniqueId, 'iced_1');
      expect(hotDrink.uniqueId, isNot(icedDrink.uniqueId));
      expect(hotDrink.sourceCategory, SourceCategory.hotEndpoint);
      expect(icedDrink.sourceCategory, SourceCategory.icedEndpoint);
    });

    test('menangani ingredients kosong, null, dan format tidak lengkap', () {
      final modelWithNull = CoffeeModel.fromJson(
        {
          'id': '42',
          'title': 'Mystery Drink',
          'description': null,
          'ingredients': null,
          'image': null,
        },
        sourceCategory: SourceCategory.hotEndpoint,
      );

      expect(modelWithNull.id, 42);
      expect(modelWithNull.uniqueId, 'hot_42');
      expect(modelWithNull.description, isEmpty);
      expect(modelWithNull.ingredients, isEmpty);
      expect(modelWithNull.image, isEmpty);
    });

    test('menangani id kosong/tidak valid, title kosong, dan image URL tidak valid', () {
      final malformed = CoffeeModel.fromJson({
        'id': 'bukan-angka',
        'title': '   ',
        'description': '',
        'ingredients': <dynamic>[],
        'image': 'not-a-valid-url',
      });

      expect(malformed.id, 0);
      expect(malformed.uniqueId, 'hot_0');
      expect(malformed.title, 'Minuman Tanpa Nama');
      expect(malformed.description, isEmpty);
      expect(malformed.ingredients, isEmpty);
      expect(malformed.image, isEmpty);
    });
  });

  group('CoffeeMetadata klasifikasi override dan fallback', () {
    test('mengklasifikasikan contoh utama dari metadata override', () {
      final cases = <({
        String uniqueId,
        String title,
        SourceCategory source,
        BeverageType expectedType,
        BeverageTemperature expectedTemp,
      })>[
        (
          uniqueId: 'hot_1',
          title: 'Black Coffee',
          source: SourceCategory.hotEndpoint,
          expectedType: BeverageType.coffee,
          expectedTemp: BeverageTemperature.hot,
        ),
        (
          uniqueId: 'hot_4',
          title: 'Cappuccino',
          source: SourceCategory.hotEndpoint,
          expectedType: BeverageType.coffee,
          expectedTemp: BeverageTemperature.hot,
        ),
        (
          uniqueId: 'hot_14',
          title: 'Iced Latte',
          source: SourceCategory.hotEndpoint,
          expectedType: BeverageType.coffee,
          expectedTemp: BeverageTemperature.cold,
        ),
        (
          uniqueId: 'iced_3',
          title: 'Cold Brew',
          source: SourceCategory.icedEndpoint,
          expectedType: BeverageType.coffee,
          expectedTemp: BeverageTemperature.cold,
        ),
        (
          uniqueId: 'hot_9',
          title: 'Hot Chocolate',
          source: SourceCategory.hotEndpoint,
          expectedType: BeverageType.nonCoffee,
          expectedTemp: BeverageTemperature.hot,
        ),
        (
          uniqueId: 'hot_11',
          title: 'Matcha Latte',
          source: SourceCategory.hotEndpoint,
          expectedType: BeverageType.nonCoffee,
          expectedTemp: BeverageTemperature.hot,
        ),
        (
          uniqueId: 'hot_18',
          title: 'Orange Juice',
          source: SourceCategory.hotEndpoint,
          expectedType: BeverageType.nonCoffee,
          expectedTemp: BeverageTemperature.cold,
        ),
        (
          uniqueId: 'hot_20',
          title: 'Lemonade',
          source: SourceCategory.hotEndpoint,
          expectedType: BeverageType.nonCoffee,
          expectedTemp: BeverageTemperature.cold,
        ),
      ];

      for (final c in cases) {
        final result = CoffeeMetadata.classify(
          uniqueId: c.uniqueId,
          title: c.title,
          description: '',
          ingredients: const [],
          sourceCategory: c.source,
        );

        expect(result.beverageType, c.expectedType, reason: c.title);
        expect(result.temperature, c.expectedTemp, reason: c.title);
      }
    });

    test('fallback mendeteksi minuman dingin dan non-kopi untuk menu baru', () {
      final icedMatchaOnHotEndpoint = CoffeeMetadata.classify(
        uniqueId: 'hot_999',
        title: 'Iced Matcha Tonic',
        description: 'Refreshing green tea served over ice.',
        ingredients: const ['Matcha powder', 'Ice', 'Tonic water'],
        sourceCategory: SourceCategory.hotEndpoint,
      );

      expect(icedMatchaOnHotEndpoint.beverageType, BeverageType.nonCoffee);
      expect(icedMatchaOnHotEndpoint.temperature, BeverageTemperature.cold);
    });

    test('fallback tidak salah mendeteksi spices sebagai ice atau steamed sebagai tea', () {
      final spicedLatte = CoffeeMetadata.classify(
        uniqueId: 'hot_998',
        title: 'Cinnamon Latte',
        description: 'Espresso with steamed milk and warming spices.',
        ingredients: const ['Espresso', 'Steamed milk', 'Cinnamon'],
        sourceCategory: SourceCategory.hotEndpoint,
      );

      expect(spicedLatte.beverageType, BeverageType.coffee);
      expect(spicedLatte.temperature, BeverageTemperature.hot);
    });

    test('fallback memakai sourceCategory saat suhu tidak disebut eksplisit', () {
      final ambiguousOnHot = CoffeeMetadata.classify(
        uniqueId: 'hot_997',
        title: 'House Special Blend',
        description: 'Signature coffee drink.',
        ingredients: const ['Coffee'],
        sourceCategory: SourceCategory.hotEndpoint,
      );
      final ambiguousOnIced = CoffeeMetadata.classify(
        uniqueId: 'iced_997',
        title: 'House Special Blend',
        description: 'Signature coffee drink.',
        ingredients: const ['Coffee'],
        sourceCategory: SourceCategory.icedEndpoint,
      );

      expect(ambiguousOnHot.temperature, BeverageTemperature.hot);
      expect(ambiguousOnIced.temperature, BeverageTemperature.cold);
    });
  });
}
