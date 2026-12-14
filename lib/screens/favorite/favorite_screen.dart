import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/coffee_model.dart';
import '../../providers/coffee_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/beverage_card.dart';
import '../menu/beverage_detail_screen.dart';

/// Halaman daftar minuman favorit pengguna yang disimpan di SQLite per UID.
class FavoriteScreen extends StatelessWidget {
  const FavoriteScreen({super.key});

  void _openDetail(
    BuildContext context,
    CoffeeModel beverage, {
    required String heroTag,
  }) {
    Navigator.of(context).push(
      BeverageDetailScreen.route(beverage, heroTag: heroTag),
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
    final colorScheme = Theme.of(context).colorScheme;

    if (favoriteProvider.favoriteIds.isNotEmpty &&
        coffeeProvider.isLoading &&
        favorites.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: colorScheme.primary),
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
        final heroTag = 'favorite_${beverage.uniqueId}';

        // Gesture swipe (Dismissible) selain tap untuk menghapus dari Favorite
        return Dismissible(
          key: ValueKey('dismiss_fav_${beverage.uniqueId}'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: colorScheme.error.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.delete_outline_rounded,
              color: colorScheme.error,
              size: 28,
            ),
          ),
          onDismissed: (_) {
            favoriteProvider.removeFavorite(beverage.uniqueId);
          },
          child: BeverageCard(
            beverage: beverage,
            heroTag: heroTag,
            isFavorite: true,
            onFavoriteTap: () =>
                favoriteProvider.removeFavorite(beverage.uniqueId),
            onRemoveTap: () =>
                favoriteProvider.removeFavorite(beverage.uniqueId),
            onTap: () => _openDetail(context, beverage, heroTag: heroTag),
          ),
        );
      },
    );
  }
}

class _EmptyFavoritesState extends StatelessWidget {
  const _EmptyFavoritesState();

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
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colorScheme.tertiary.withValues(alpha: 0.4),
                  width: 1.5,
                ),
              ),
              child: Icon(
                Icons.favorite_border_rounded,
                size: 40,
                color: colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'No Favorites Yet',
              style: textTheme.headlineSmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Save your favorite drinks and find them here.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.secondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
