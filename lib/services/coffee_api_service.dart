import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/coffee_model.dart';

/// Exception khusus untuk kesalahan saat mengambil data minuman dari API.
class CoffeeApiException implements Exception {
  const CoffeeApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Service untuk mengambil daftar katalog minuman dari SampleAPIs.
class CoffeeApiService {
  CoffeeApiService({
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client();

  static const String hotEndpointUrl = 'https://api.sampleapis.com/coffee/hot';
  static const String icedEndpointUrl =
      'https://api.sampleapis.com/coffee/iced';

  final http.Client _client;
  final Duration timeout;

  /// Mengambil daftar minuman dari endpoint Hot.
  Future<List<CoffeeModel>> getHotBeverages() {
    return _fetchFromEndpoint(
      url: hotEndpointUrl,
      sourceCategory: SourceCategory.hotEndpoint,
    );
  }

  /// Mengambil daftar minuman dari endpoint Iced.
  Future<List<CoffeeModel>> getIcedBeverages() {
    return _fetchFromEndpoint(
      url: icedEndpointUrl,
      sourceCategory: SourceCategory.icedEndpoint,
    );
  }

  /// Mengambil dan menggabungkan data minuman dari kedua endpoint.
  ///
  /// Setiap item sudah memiliki `uniqueId` (`hot_<id>` / `iced_<id>`)
  /// sehingga ID dari kedua endpoint tidak saling bertabrakan.
  Future<List<CoffeeModel>> getAllBeverages() async {
    final results = await Future.wait([
      getHotBeverages(),
      getIcedBeverages(),
    ]);

    final combined = <CoffeeModel>[];
    final seenIds = <String>{};

    for (final list in results) {
      for (final beverage in list) {
        if (seenIds.add(beverage.uniqueId)) {
          combined.add(beverage);
        }
      }
    }

    return combined;
  }

  Future<List<CoffeeModel>> _fetchFromEndpoint({
    required String url,
    required SourceCategory sourceCategory,
  }) async {
    try {
      final response = await _client.get(Uri.parse(url)).timeout(timeout);

      if (response.statusCode != 200) {
        throw CoffeeApiException(
          'Gagal memuat data minuman (kode ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(_decodeResponseBody(response));
      if (decoded is! List) {
        throw const CoffeeApiException(
          'Format data dari server tidak sesuai.',
        );
      }

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => CoffeeModel.fromJson(
              item,
              sourceCategory: sourceCategory,
            ),
          )
          .toList();
    } on CoffeeApiException {
      rethrow;
    } on TimeoutException {
      throw const CoffeeApiException(
        'Koneksi timeout. Periksa jaringan internet Anda lalu coba lagi.',
      );
    } on http.ClientException {
      throw const CoffeeApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } on FormatException {
      throw const CoffeeApiException(
        'Data dari server tidak dapat dibaca.',
      );
    } catch (error) {
      if (error.toString().contains('SocketException')) {
        throw const CoffeeApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        );
      }
      throw const CoffeeApiException(
        'Terjadi kesalahan saat mengambil data minuman.',
      );
    }
  }

  static String _decodeResponseBody(http.Response response) {
    try {
      return utf8.decode(response.bodyBytes);
    } on FormatException {
      return response.body;
    }
  }
}
