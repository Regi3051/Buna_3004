import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/coffee_model.dart';
import '../../providers/coffee_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../providers/filter_provider.dart';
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

  void _openFilterSheet() {
    final colorScheme = Theme.of(context).colorScheme;
    final filterProvider = context.read<FilterProvider>();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FilterMenuBottomSheet(
        initialTypeFilter: filterProvider.typeFilter,
        initialTemperatureFilter: filterProvider.temperatureFilter,
        onApply: (typeFilter, temperatureFilter) {
          context.read<FilterProvider>().applyFilters(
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
    final coffeeProvider = context.watch<CoffeeProvider>();
    final filterProvider = context.watch<FilterProvider>();
    final favoriteProvider = context.watch<FavoriteProvider>();
    final hasActiveFilter = filterProvider.hasActiveFilter;
    final activeFilterCount = filterProvider.activeFilterCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Minuman'),
        actions: [
          IconButton(
            key: const Key('menu_refresh_button'),
            tooltip: 'Muat Ulang Menu',
            onPressed: coffeeProvider.isLoading
                ? null
                : () => context.read<CoffeeProvider>().fetchAllBeverages(),
            icon: const Icon(Icons.refresh_rounded),
          ),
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
              onPressed: _openFilterSheet,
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
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: KeyedSubtree(
          key: ValueKey(
            '${coffeeProvider.status}_${filterProvider.typeFilter}_${filterProvider.temperatureFilter}',
          ),
          child: _buildBody(
            context,
            coffeeProvider,
            filterProvider,
            favoriteProvider,
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    CoffeeProvider coffeeProvider,
    FilterProvider filterProvider,
    FavoriteProvider favoriteProvider,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    switch (coffeeProvider.status) {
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
          message: coffeeProvider.errorMessage ??
              'Terjadi kesalahan saat menghubungi server.',
          buttonLabel: 'Coba Lagi',
          onPressed: () => context.read<CoffeeProvider>().retry(),
        );

      case CoffeeLoadStatus.empty:
        return _StateMessage(
          icon: Icons.coffee_outlined,
          title: 'Menu Masih Kosong',
          message: 'Belum ada data minuman yang tersedia saat ini.',
          buttonLabel: 'Muat Ulang',
          onPressed: () => context.read<CoffeeProvider>().retry(),
        );

      case CoffeeLoadStatus.loaded:
        final visibleBeverages =
            filterProvider.filterBeverages(coffeeProvider.beverages);
        if (visibleBeverages.isEmpty) {
          return _StateMessage(
            icon: Icons.filter_alt_off_outlined,
            title: 'Menu Tidak Ditemukan',
            message: 'Tidak ada minuman yang cocok dengan filter yang dipilih.',
            buttonLabel: 'Reset Filter',
            onPressed: () => context.read<FilterProvider>().resetFilters(),
          );
        }

        return RefreshIndicator(
          color: colorScheme.primary,
          onRefresh: () => context.read<CoffeeProvider>().fetchAllBeverages(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const horizontalPadding = 16.0;
              final availableWidth =
                  (constraints.maxWidth - horizontalPadding * 2).clamp(
                200.0,
                2000.0,
              );

              return GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(horizontalPadding),
                itemCount: visibleBeverages.length,
                gridDelegate: BeverageCard.gridDelegateFor(
                  context,
                  availableWidth: availableWidth,
                ),
                itemBuilder: (context, index) {
                  final beverage = visibleBeverages[index];
                  final heroTag = 'menu_${beverage.uniqueId}';
                  return BeverageCard(
                    beverage: beverage,
                    heroTag: heroTag,
                    isFavorite: favoriteProvider.isFavorite(beverage.uniqueId),
                    onFavoriteTap: () => context
                        .read<FavoriteProvider>()
                        .toggleFavorite(beverage.uniqueId, beverage: beverage),
                    onTap: () => _openDetail(beverage, heroTag: heroTag),
                  );
                },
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
