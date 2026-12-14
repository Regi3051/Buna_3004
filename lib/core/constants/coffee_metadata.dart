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
/// (misalnya Iced Latte, Hot Chocolate, Matcha Latte, Orange Juice, Lemonade),
/// sehingga klasifikasi tidak boleh hanya bergantung pada endpoint asal.
class CoffeeMetadata {
  CoffeeMetadata._();

  /// Override metadata berdasarkan `uniqueId` untuk seluruh menu yang
  /// tersedia pada endpoint Hot (`hot_1`..`hot_20`) dan Iced (`iced_1`..`iced_6`).
  static const Map<String, BeverageClassification> overrides = {
    // Endpoint Hot
    'hot_1': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.hot,
    ), // Black Coffee
    'hot_2': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.hot,
    ), // Latte
    'hot_3': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.hot,
    ), // Caramel Latte
    'hot_4': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.hot,
    ), // Cappuccino
    'hot_5': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.hot,
    ), // Americano
    'hot_6': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.hot,
    ), // Espresso
    'hot_7': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.hot,
    ), // Macchiato
    'hot_8': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.hot,
    ), // Mocha
    'hot_9': BeverageClassification(
      beverageType: BeverageType.nonCoffee,
      temperature: BeverageTemperature.hot,
    ), // Hot Chocolate
    'hot_10': BeverageClassification(
      beverageType: BeverageType.nonCoffee,
      temperature: BeverageTemperature.hot,
    ), // Chai Latte
    'hot_11': BeverageClassification(
      beverageType: BeverageType.nonCoffee,
      temperature: BeverageTemperature.hot,
    ), // Matcha Latte
    'hot_12': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.hot,
    ), // Seasonal Brew
    'hot_13': BeverageClassification(
      beverageType: BeverageType.nonCoffee,
      temperature: BeverageTemperature.hot,
    ), // Black Tea
    'hot_14': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.cold,
    ), // Iced Latte
    'hot_15': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.cold,
    ), // Iced Mocha Latte
    'hot_16': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.cold,
    ), // Blended Caramel Coffee
    'hot_17': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.cold,
    ), // Blended Mocha Coffee
    'hot_18': BeverageClassification(
      beverageType: BeverageType.nonCoffee,
      temperature: BeverageTemperature.cold,
    ), // Orange Juice
    'hot_19': BeverageClassification(
      beverageType: BeverageType.nonCoffee,
      temperature: BeverageTemperature.cold,
    ), // Frozen Lemonade
    'hot_20': BeverageClassification(
      beverageType: BeverageType.nonCoffee,
      temperature: BeverageTemperature.cold,
    ), // Lemonade

    // Endpoint Iced
    'iced_1': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.cold,
    ), // Iced Coffee
    'iced_2': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.cold,
    ), // Iced Espresso
    'iced_3': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.cold,
    ), // Cold Brew
    'iced_4': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.cold,
    ), // Frappuccino
    'iced_5': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.cold,
    ), // Nitro
    'iced_6': BeverageClassification(
      beverageType: BeverageType.coffee,
      temperature: BeverageTemperature.cold,
    ), // Mazagran
  };

  static const List<String> _coffeeKeywords = [
    'coffee',
    'espresso',
    'cappuccino',
    'americano',
    'macchiato',
    'mocha',
    'cold brew',
    'frappuccino',
    'nitro',
    'mazagran',
    'ristretto',
    'cortado',
    'affogato',
    'flat white',
    'arabica',
    'robusta',
    'kopi',
  ];

  static const List<String> _nonCoffeeKeywords = [
    'tea',
    'matcha',
    'chai',
    'chocolate',
    'cocoa',
    'juice',
    'orange',
    'lemon',
    'lemonade',
    'berry',
    'smoothie',
    'milkshake',
    'soda',
    'teh',
    'cokelat',
  ];

  static const List<String> _coldKeywords = [
    'iced',
    'ice',
    'cold',
    'frozen',
    'chilled',
    'blended',
    'frappuccino',
    'cold brew',
    'nitro',
    'mazagran',
    'lemonade',
    'juice',
    'sparkling',
    'es',
    'dingin',
  ];

  static const List<String> _hotKeywords = [
    'hot',
    'warm',
    'steamed',
    'hot water',
    'boiling',
    'panas',
    'hangat',
  ];

  /// Menentukan klasifikasi minuman.
  ///
  /// Prioritas:
  /// 1. Metadata override berdasarkan `uniqueId`.
  /// 2. Fallback berbasis nama, deskripsi, ingredients, dan karakteristik penyajian.
  static BeverageClassification classify({
    required String uniqueId,
    required String title,
    required String description,
    required List<String> ingredients,
    required SourceCategory sourceCategory,
  }) {
    final override = overrides[uniqueId];
    if (override != null) {
      return override;
    }

    return classifyByFallback(
      title: title,
      description: description,
      ingredients: ingredients,
      sourceCategory: sourceCategory,
    );
  }

  /// Fungsi fallback untuk menu baru yang belum memiliki metadata override.
  ///
  /// Asumsi suhu: jika kata kunci panas/dingin tidak ditemukan pada nama,
  /// deskripsi, maupun ingredients, fungsi menggunakan `sourceCategory`
  /// (`hotEndpoint` -> `hot`, `icedEndpoint` -> `cold`) sebagai nilai awal.
  static BeverageClassification classifyByFallback({
    required String title,
    required String description,
    required List<String> ingredients,
    required SourceCategory sourceCategory,
  }) {
    final combinedText = [
      title,
      description,
      ...ingredients,
    ].join(' ').toLowerCase();

    final beverageType = _detectBeverageType(combinedText);
    final temperature = _detectTemperature(
      combinedText,
      sourceCategory: sourceCategory,
    );

    return BeverageClassification(
      beverageType: beverageType,
      temperature: temperature,
    );
  }

  static BeverageType _detectBeverageType(String combinedText) {
    // Cek kata kunci kopi terlebih dahulu agar minuman seperti Mocha
    // (espresso + cokelat) tetap terdeteksi sebagai kopi.
    if (_containsAny(combinedText, _coffeeKeywords)) {
      return BeverageType.coffee;
    }

    if (_containsAny(combinedText, _nonCoffeeKeywords)) {
      return BeverageType.nonCoffee;
    }

    // Jika tidak ada penanda eksplisit, default ke coffee karena API
    // berasal dari endpoint kopi.
    return BeverageType.coffee;
  }

  static BeverageTemperature _detectTemperature(
    String combinedText, {
    required SourceCategory sourceCategory,
  }) {
    // Karakteristik penyajian dingin dicek lebih dulu karena minuman dingin
    // berbahan espresso (mis. Iced Latte) tetap disajikan dingin.
    if (_containsAny(combinedText, _coldKeywords)) {
      return BeverageTemperature.cold;
    }

    if (_containsAny(combinedText, _hotKeywords)) {
      return BeverageTemperature.hot;
    }

    // Fallback akhir memakai kategori endpoint asal agar mudah diperbarui
    // di tabel overrides saat menu baru teridentifikasi.
    return sourceCategory == SourceCategory.icedEndpoint
        ? BeverageTemperature.cold
        : BeverageTemperature.hot;
  }

  static bool _containsAny(String source, List<String> keywords) {
    for (final keyword in keywords) {
      // Gunakan batas kata (\b) agar kata seperti "ice" tidak cocok
      // dengan "spices" atau "tea" tidak cocok dengan "steamed".
      final pattern = RegExp('\\b${RegExp.escape(keyword)}\\b');
      if (pattern.hasMatch(source)) {
        return true;
      }
    }
    return false;
  }
}
