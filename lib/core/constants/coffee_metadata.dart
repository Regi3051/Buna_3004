import '../../models/coffee_model.dart';

/// Hasil klasifikasi jenis minuman dan suhu penyajian.
class BeverageClassification {
  const BeverageClassification({
    required this.beverageType,
    required this.temperature,
  });

  final BeverageType beverageType;
  final BeverageTemperature temperature;
}

/// Metadata lokal untuk mengklasifikasikan minuman dari API SampleAPIs.
///
/// Endpoint `/coffee/hot` juga berisi minuman dingin dan non-kopi
/// (misalnya Iced Latte, Hot Chocolate, Matcha Latte, Orange Juice, Lemonade).
class CoffeeMetadata {
  CoffeeMetadata._();

  static const _hotCoffee = BeverageClassification(
    beverageType: BeverageType.coffee,
    temperature: BeverageTemperature.hot,
  );
  static const _coldCoffee = BeverageClassification(
    beverageType: BeverageType.coffee,
    temperature: BeverageTemperature.cold,
  );
  static const _hotNonCoffee = BeverageClassification(
    beverageType: BeverageType.nonCoffee,
    temperature: BeverageTemperature.hot,
  );
  static const _coldNonCoffee = BeverageClassification(
    beverageType: BeverageType.nonCoffee,
    temperature: BeverageTemperature.cold,
  );

  /// Override metadata berdasarkan `uniqueId` untuk endpoint Hot (`hot_1`..`hot_20`)
  /// dan Iced (`iced_1`..`iced_6`).
  static const Map<String, BeverageClassification> overrides = {
    'hot_1': _hotCoffee, // Black Coffee
    'hot_2': _hotCoffee, // Latte
    'hot_3': _hotCoffee, // Caramel Latte
    'hot_4': _hotCoffee, // Cappuccino
    'hot_5': _hotCoffee, // Americano
    'hot_6': _hotCoffee, // Espresso
    'hot_7': _hotCoffee, // Macchiato
    'hot_8': _hotCoffee, // Mocha
    'hot_9': _hotNonCoffee, // Hot Chocolate
    'hot_10': _hotNonCoffee, // Chai Latte
    'hot_11': _hotNonCoffee, // Matcha Latte
    'hot_12': _hotCoffee, // Seasonal Brew
    'hot_13': _hotNonCoffee, // Black Tea
    'hot_14': _coldCoffee, // Iced Latte
    'hot_15': _coldCoffee, // Iced Mocha Latte
    'hot_16': _coldCoffee, // Blended Caramel Coffee
    'hot_17': _coldCoffee, // Blended Mocha Coffee
    'hot_18': _coldNonCoffee, // Orange Juice
    'hot_19': _coldNonCoffee, // Frozen Lemonade
    'hot_20': _coldNonCoffee, // Lemonade
    'iced_1': _coldCoffee, // Iced Coffee
    'iced_2': _coldCoffee, // Iced Espresso
    'iced_3': _coldCoffee, // Cold Brew
    'iced_4': _coldCoffee, // Frappuccino
    'iced_5': _coldCoffee, // Nitro
    'iced_6': _coldCoffee, // Mazagran
  };

  static const _coffeeKeywords = [
    'coffee', 'espresso', 'cappuccino', 'americano', 'macchiato', 'mocha',
    'cold brew', 'frappuccino', 'nitro', 'mazagran', 'ristretto', 'cortado',
    'affogato', 'flat white', 'arabica', 'robusta', 'kopi',
  ];

  static const _nonCoffeeKeywords = [
    'tea', 'matcha', 'chai', 'chocolate', 'cocoa', 'juice', 'orange', 'lemon',
    'lemonade', 'berry', 'smoothie', 'milkshake', 'soda', 'teh', 'cokelat',
  ];

  static const _coldKeywords = [
    'iced', 'ice', 'cold', 'frozen', 'chilled', 'blended', 'frappuccino',
    'cold brew', 'nitro', 'mazagran', 'lemonade', 'juice', 'sparkling', 'es',
    'dingin',
  ];

  static const _hotKeywords = [
    'hot', 'warm', 'steamed', 'hot water', 'boiling', 'panas', 'hangat',
  ];

  static BeverageClassification classify({
    required String uniqueId,
    required String title,
    required String description,
    required List<String> ingredients,
    required SourceCategory sourceCategory,
  }) {
    return overrides[uniqueId] ??
        classifyByFallback(
          title: title,
          description: description,
          ingredients: ingredients,
          sourceCategory: sourceCategory,
        );
  }

  /// Fallback untuk menu baru tanpa override; bila suhu tidak disebut eksplisit,
  /// memakai `sourceCategory` (`icedEndpoint` -> `cold`, selain itu -> `hot`).
  static BeverageClassification classifyByFallback({
    required String title,
    required String description,
    required List<String> ingredients,
    required SourceCategory sourceCategory,
  }) {
    final text = [title, description, ...ingredients].join(' ').toLowerCase();

    // Cek kata kunci kopi lebih dulu agar Mocha (espresso + cokelat) tetap kopi.
    final type = _containsWord(text, _coffeeKeywords)
        ? BeverageType.coffee
        : (_containsWord(text, _nonCoffeeKeywords)
            ? BeverageType.nonCoffee
            : BeverageType.coffee);

    // Cek penanda dingin lebih dulu agar Iced Latte tetap diklasifikasikan dingin.
    final temp = _containsWord(text, _coldKeywords)
        ? BeverageTemperature.cold
        : (_containsWord(text, _hotKeywords)
            ? BeverageTemperature.hot
            : (sourceCategory == SourceCategory.icedEndpoint
                ? BeverageTemperature.cold
                : BeverageTemperature.hot));

    return BeverageClassification(beverageType: type, temperature: temp);
  }

  static bool _containsWord(String source, List<String> keywords) {
    // Gunakan \b agar "ice" tidak cocok dengan "spices" atau "tea" dengan "steamed".
    return keywords.any(
      (k) => RegExp('\\b${RegExp.escape(k)}\\b').hasMatch(source),
    );
  }
}
