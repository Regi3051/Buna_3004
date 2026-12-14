import 'package:flutter/foundation.dart';

import '../models/coffee_model.dart';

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

/// Provider untuk mengelola status filter Menu (Jenis Minuman & Suhu Penyajian).
class FilterProvider extends ChangeNotifier {
  BeverageTypeFilter _typeFilter = BeverageTypeFilter.all;
  TemperatureFilter _temperatureFilter = TemperatureFilter.all;

  BeverageTypeFilter get typeFilter => _typeFilter;
  TemperatureFilter get temperatureFilter => _temperatureFilter;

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

  /// Menyaring [beverages] menggunakan logika AND antara Jenis Minuman
  /// dan Suhu Penyajian tanpa mengubah daftar sumber asli.
  List<CoffeeModel> filterBeverages(List<CoffeeModel> beverages) {
    return List.unmodifiable(
      beverages.where((beverage) {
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

  /// Mengembalikan seluruh kelompok filter ke pilihan `all`.
  void resetFilters() {
    applyFilters(
      typeFilter: BeverageTypeFilter.all,
      temperatureFilter: TemperatureFilter.all,
    );
  }
}
