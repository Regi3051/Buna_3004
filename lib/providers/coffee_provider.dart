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

/// Pilihan filter kelompok Jenis Minuman.
enum BeverageTypeFilter {
  all,
  coffee,
  nonCoffee,
}

/// Pilihan filter kelompok Suhu Penyajian.
enum TemperatureFilter {
  all,
  hot,
  cold,
}

/// Provider untuk mengelola state daftar minuman dan filter Menu Buna.
class CoffeeProvider extends ChangeNotifier {
  CoffeeProvider({CoffeeApiService? apiService})
      : _apiService = apiService ?? CoffeeApiService();

  final CoffeeApiService _apiService;

  CoffeeLoadStatus _status = CoffeeLoadStatus.initial;
  List<CoffeeModel> _beverages = const [];
  String? _errorMessage;

  BeverageTypeFilter _typeFilter = BeverageTypeFilter.all;
  TemperatureFilter _temperatureFilter = TemperatureFilter.all;

  CoffeeLoadStatus get status => _status;

  /// Data asli gabungan dari endpoint Hot & Iced tanpa terpengaruh filter Menu.
  List<CoffeeModel> get beverages => List.unmodifiable(_beverages);

  String? get errorMessage => _errorMessage;

  BeverageTypeFilter get typeFilter => _typeFilter;
  TemperatureFilter get temperatureFilter => _temperatureFilter;

  bool get isLoading => _status == CoffeeLoadStatus.loading;
  bool get hasError => _status == CoffeeLoadStatus.error;
  bool get isEmpty => _status == CoffeeLoadStatus.empty;

  bool get hasActiveFilter =>
      _typeFilter != BeverageTypeFilter.all ||
      _temperatureFilter != TemperatureFilter.all;

  /// Jumlah kelompok filter yang sedang aktif (0, 1, atau 2).
  int get activeFilterCount {
    var count = 0;
    if (_typeFilter != BeverageTypeFilter.all) count++;
    if (_temperatureFilter != TemperatureFilter.all) count++;
    return count;
  }

  /// Daftar minuman yang ditampilkan pada Menu setelah menerapkan logika AND
  /// antara filter Jenis Minuman dan Suhu Penyajian berdasarkan metadata lokal.
  List<CoffeeModel> get filteredBeverages {
    return List.unmodifiable(
      _beverages.where((beverage) {
        final matchesType = switch (_typeFilter) {
          BeverageTypeFilter.all => true,
          BeverageTypeFilter.coffee =>
            beverage.beverageType == BeverageType.coffee,
          BeverageTypeFilter.nonCoffee =>
            beverage.beverageType == BeverageType.nonCoffee,
        };

        final matchesTemperature = switch (_temperatureFilter) {
          TemperatureFilter.all => true,
          TemperatureFilter.hot =>
            beverage.temperature == BeverageTemperature.hot,
          TemperatureFilter.cold =>
            beverage.temperature == BeverageTemperature.cold,
        };

        return matchesType && matchesTemperature;
      }),
    );
  }

  /// Menerapkan kedua kelompok filter secara bersamaan.
  void applyFilters({
    required BeverageTypeFilter typeFilter,
    required TemperatureFilter temperatureFilter,
  }) {
    if (_typeFilter == typeFilter &&
        _temperatureFilter == temperatureFilter) {
      return;
    }
    _typeFilter = typeFilter;
    _temperatureFilter = temperatureFilter;
    notifyListeners();
  }

  /// Mengembalikan seluruh kelompok filter ke pilihan Semua.
  void resetFilters() {
    applyFilters(
      typeFilter: BeverageTypeFilter.all,
      temperatureFilter: TemperatureFilter.all,
    );
  }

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
