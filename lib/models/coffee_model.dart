import '../core/constants/coffee_metadata.dart';

/// Asal endpoint API tempat data minuman diambil.
enum SourceCategory { hotEndpoint, icedEndpoint }

/// Jenis minuman berdasarkan bahan utamanya.
enum BeverageType { coffee, nonCoffee }

/// Karakteristik suhu penyajian minuman yang sebenarnya.
enum BeverageTemperature { hot, cold }

/// Model data minuman untuk aplikasi Buna.
class CoffeeModel {
  const CoffeeModel({
    required this.id,
    required this.uniqueId,
    required this.title,
    required this.description,
    required this.ingredients,
    required this.image,
    required this.sourceCategory,
    required this.beverageType,
    required this.temperature,
  });

  final int id;
  final String uniqueId;
  final String title;
  final String description;
  final List<String> ingredients;
  final String image;
  final SourceCategory sourceCategory;
  final BeverageType beverageType;
  final BeverageTemperature temperature;

  factory CoffeeModel.fromJson(
    Map<String, dynamic> json, {
    SourceCategory sourceCategory = SourceCategory.hotEndpoint,
  }) {
    final id = _parseId(json['id']);
    final uniqueId = buildUniqueId(id: id, sourceCategory: sourceCategory);
    final title = _parseText(json['title'], fallback: 'Minuman Tanpa Nama');
    final description = _parseText(json['description']);
    final ingredients = _parseIngredients(json['ingredients']);
    final classification = CoffeeMetadata.classify(
      uniqueId: uniqueId,
      title: title,
      description: description,
      ingredients: ingredients,
      sourceCategory: sourceCategory,
    );

    return CoffeeModel(
      id: id,
      uniqueId: uniqueId,
      title: title,
      description: description,
      ingredients: ingredients,
      image: _parseImageUrl(json['image']),
      sourceCategory: sourceCategory,
      beverageType: classification.beverageType,
      temperature: classification.temperature,
    );
  }

  /// Membuat [CoffeeModel] minimal dari [uniqueId] saat data API belum tersedia.
  factory CoffeeModel.fallbackFromUniqueId(String uniqueId) {
    final normalizedId = uniqueId.trim();
    final sourceCategory = normalizedId.startsWith('iced_')
        ? SourceCategory.icedEndpoint
        : SourceCategory.hotEndpoint;
    final parts = normalizedId.split('_');
    final id = parts.length >= 2 ? (int.tryParse(parts.last) ?? 0) : 0;
    final classification = CoffeeMetadata.classify(
      uniqueId: normalizedId,
      title: '',
      description: '',
      ingredients: const [],
      sourceCategory: sourceCategory,
    );

    return CoffeeModel(
      id: id,
      uniqueId: normalizedId,
      title: normalizedId,
      description: '',
      ingredients: const [],
      image: '',
      sourceCategory: sourceCategory,
      beverageType: classification.beverageType,
      temperature: classification.temperature,
    );
  }

  /// Menghasilkan ID unik lintas endpoint (`hot_1` / `iced_1`).
  static String buildUniqueId({
    required int id,
    required SourceCategory sourceCategory,
  }) {
    final prefix = sourceCategory == SourceCategory.hotEndpoint ? 'hot' : 'iced';
    return '${prefix}_$id';
  }

  static int _parseId(dynamic rawId) {
    if (rawId is num) return rawId.toInt();
    if (rawId is String) return int.tryParse(rawId.trim()) ?? 0;
    return 0;
  }

  static String _parseText(dynamic value, {String fallback = ''}) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  static String _parseImageUrl(dynamic value) {
    final raw = _parseText(value);
    if (raw.isEmpty || raw.toLowerCase() == 'null') return '';
    final uri = Uri.tryParse(raw);
    final isHttp = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    return isHttp ? raw : '';
  }

  static List<String> _parseIngredients(dynamic raw) {
    final items = raw is List
        ? raw.map((e) => e?.toString().trim() ?? '')
        : (raw is String ? raw.split(',').map((e) => e.trim()) : const <String>[]);
    return items.where((e) => e.isNotEmpty).toList();
  }
}
