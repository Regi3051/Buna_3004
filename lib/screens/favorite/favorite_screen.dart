import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/coffee_model.dart';
import '../../providers/coffee_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/beverage_card.dart';
import '../menu/beverage_detail_screen.dart';

/// Halaman daftar minuman favorit pengguna.
class FavoriteScreen extends StatelessWidget {
  const FavoriteScreen({super.key});

  void _openDetail(BuildContext context, CoffeeModel beverage) {
    Navigator.of(context).push(
      BeverageDetailScreen.route(beverage),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coffeeProvider = context.watch<CoffeeProvider>();
    final favoriteProvider = context.watch<FavoriteProvider>();
    final favorites = favoriteProvider.filterFavorites(coffeeProvider.beverages);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Favorites'),
      ),
      body: _buildBody(
        context: context,
        coffeeProvider: coffeeProvider,
        favoriteProvider: favoriteProvider,
        favorites: favorites,
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required CoffeeProvider coffeeProvider,
    required FavoriteProvider favoriteProvider,
    required List<CoffeeModel> favorites,
  }) {
    // Jika masih ada ID favorit tersimpan sementara data API sedang dimuat
    if (favoriteProvider.favoriteIds.isNotEmpty &&
        coffeeProvider.isLoading &&
        favorites.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (favorites.isEmpty) {
      return const _EmptyFavoritesState();
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: favorites.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 256,
      ),
      itemBuilder: (context, index) {
        final beverage = favorites[index];
        return BeverageCard(
          beverage: beverage,
          isFavorite: true,
          onFavoriteTap: () =>
              favoriteProvider.removeFavorite(beverage.uniqueId),
          onRemoveTap: () =>
              favoriteProvider.removeFavorite(beverage.uniqueId),
          onTap: () => _openDetail(context, beverage),
        );
      },
    );
  }
}

class _EmptyFavoritesState extends StatelessWidget {
  const _EmptyFavoritesState();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.4),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.favorite_border_rounded,
                size: 40,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'No Favorites Yet',
              style: textTheme.headlineSmall?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Save your favorite drinks and find them here.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.secondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
