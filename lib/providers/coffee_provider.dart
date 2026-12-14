import 'package:flutter/foundation.dart';

import '../models/coffee_model.dart';
import '../services/coffee_api_service.dart';

/// Status pemuatan data minuman dari API.
enum CoffeeLoadStatus {
  initial,
  loading,
  loaded,
  empty,
  error,
}

/// Provider untuk mengelola pemuatan daftar minuman katalog dari REST API.
class CoffeeProvider extends ChangeNotifier {
  CoffeeProvider({CoffeeApiService? apiService})
      : _apiService = apiService ?? CoffeeApiService();

  final CoffeeApiService _apiService;

  CoffeeLoadStatus _status = CoffeeLoadStatus.initial;
  List<CoffeeModel> _beverages = const [];
  String? _errorMessage;

  CoffeeLoadStatus get status => _status;

  /// Data asli gabungan dari endpoint Hot & Iced tanpa terpengaruh filter Menu.
  List<CoffeeModel> get beverages => List.unmodifiable(_beverages);

  String? get errorMessage => _errorMessage;

  bool get isLoading => _status == CoffeeLoadStatus.loading;
  bool get hasError => _status == CoffeeLoadStatus.error;
  bool get isEmpty => _status == CoffeeLoadStatus.empty;

  /// Mengambil seluruh minuman dari endpoint Hot dan Iced.
  Future<void> fetchAllBeverages() async {
    _status = CoffeeLoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final items = await _apiService.getAllBeverages();
      _beverages = items;
      _status = items.isEmpty ? CoffeeLoadStatus.empty : CoffeeLoadStatus.loaded;
    } on CoffeeApiException catch (e) {
      _errorMessage = e.message;
      _status = CoffeeLoadStatus.error;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat daftar minuman.';
      _status = CoffeeLoadStatus.error;
    }

    notifyListeners();
  }

  /// Mengulang permintaan API setelah gagal atau data kosong.
  Future<void> retry() => fetchAllBeverages();
}
