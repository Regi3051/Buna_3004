import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/coffee_model.dart';
import '../../providers/coffee_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/beverage_card.dart';
import '../../widgets/filter_menu_bottom_sheet.dart';
import 'beverage_detail_screen.dart';

/// Halaman daftar seluruh katalog minuman (Hot & Iced) dalam Grid 2 kolom.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<CoffeeProvider>();
      if (provider.status == CoffeeLoadStatus.initial) {
        provider.fetchAllBeverages();
      }
    });
  }

  void _openDetail(CoffeeModel beverage, {required String heroTag}) {
    Navigator.of(context).push(
      BeverageDetailScreen.route(beverage, heroTag: heroTag),
    );
  }

  void _openFilterSheet(CoffeeProvider provider) {
    final colorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FilterMenuBottomSheet(
        initialTypeFilter: provider.typeFilter,
        initialTemperatureFilter: provider.temperatureFilter,
        onApply: (typeFilter, temperatureFilter) {
          provider.applyFilters(
            typeFilter: typeFilter,
            temperatureFilter: temperatureFilter,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Consumer2<CoffeeProvider, FavoriteProvider>(
      builder: (context, provider, favoriteProvider, _) {
        final hasActiveFilter = provider.hasActiveFilter;
        final activeFilterCount = provider.activeFilterCount;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Menu Minuman'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  key: const Key('menu_filter_button'),
                  tooltip: 'Filter Menu',
                  style: hasActiveFilter
                      ? IconButton.styleFrom(
                          backgroundColor:
                              colorScheme.primary.withValues(alpha: 0.12),
                          foregroundColor: colorScheme.primary,
                        )
                      : null,
                  onPressed: () => _openFilterSheet(provider),
                  icon: Badge(
                    key: const Key('menu_filter_badge'),
                    isLabelVisible: hasActiveFilter,
                    backgroundColor: colorScheme.primary,
                    textColor: colorScheme.onPrimary,
                    label: Text('$activeFilterCount'),
                    child: Icon(
                      Icons.tune_rounded,
                      color: hasActiveFilter
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: _buildBody(context, provider, favoriteProvider),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    CoffeeProvider provider,
    FavoriteProvider favoriteProvider,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    switch (provider.status) {
      case CoffeeLoadStatus.initial:
      case CoffeeLoadStatus.loading:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: colorScheme.primary),
              const SizedBox(height: 16),
              const Text('Memuat katalog minuman...'),
            ],
          ),
        );

      case CoffeeLoadStatus.error:
        return _StateMessage(
          icon: Icons.wifi_off_rounded,
          title: 'Gagal Memuat Data',
          message: provider.errorMessage ??
              'Terjadi kesalahan saat menghubungi server.',
          buttonLabel: 'Coba Lagi',
          onPressed: provider.retry,
        );

      case CoffeeLoadStatus.empty:
        return _StateMessage(
          icon: Icons.coffee_outlined,
          title: 'Menu Masih Kosong',
          message: 'Belum ada data minuman yang tersedia saat ini.',
          buttonLabel: 'Muat Ulang',
          onPressed: provider.retry,
        );

      case CoffeeLoadStatus.loaded:
        final visibleBeverages = provider.filteredBeverages;
        if (visibleBeverages.isEmpty) {
          return _StateMessage(
            icon: Icons.filter_alt_off_outlined,
            title: 'Menu Tidak Ditemukan',
            message: 'Tidak ada minuman yang cocok dengan filter yang dipilih.',
            buttonLabel: 'Reset Filter',
            onPressed: provider.resetFilters,
          );
        }

        return RefreshIndicator(
          color: colorScheme.primary,
          onRefresh: provider.fetchAllBeverages,
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: visibleBeverages.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 256,
            ),
            itemBuilder: (context, index) {
              final beverage = visibleBeverages[index];
              final heroTag = 'menu_${beverage.uniqueId}';
              return BeverageCard(
                beverage: beverage,
                heroTag: heroTag,
                isFavorite: favoriteProvider.isFavorite(beverage.uniqueId),
                onFavoriteTap: () => favoriteProvider.toggleFavorite(
                  beverage.uniqueId,
                  beverage: beverage,
                ),
                onTap: () => _openDetail(beverage, heroTag: heroTag),
              );
            },
          ),
        );
    }
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: colorScheme.secondary),
            const SizedBox(height: 16),
            Text(
              title,
              style: textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onPressed,
              child: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
