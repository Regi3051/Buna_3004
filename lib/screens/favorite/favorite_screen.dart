import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/coffee_model.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/beverage_card.dart';
import '../menu/beverage_detail_screen.dart';

/// Halaman daftar minuman favorit pengguna yang disimpan langsung di SQLite
/// per Firebase UID.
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
    final favoriteProvider = context.watch<FavoriteProvider>();
    final favorites = favoriteProvider.favorites;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Favorites'),
      ),
      body: _buildBody(
        context: context,
        favoriteProvider: favoriteProvider,
        favorites: favorites,
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required FavoriteProvider favoriteProvider,
    required List<CoffeeModel> favorites,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    if (!favoriteProvider.isLoaded && favorites.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: colorScheme.primary),
      );
    }

    if (favorites.isEmpty) {
      return const _EmptyFavoritesState();
    }

    final notice = favoriteProvider.migrationNotice;

    return Column(
      children: [
        if (notice != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              key: const Key('favorite_migration_notice'),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.tertiary.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      notice,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const horizontalPadding = 16.0;
              final availableWidth =
                  (constraints.maxWidth - horizontalPadding * 2).clamp(
                200.0,
                2000.0,
              );

              return GridView.builder(
                padding: const EdgeInsets.all(horizontalPadding),
                itemCount: favorites.length,
                gridDelegate: BeverageCard.gridDelegateFor(
                  context,
                  availableWidth: availableWidth,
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
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            color: colorScheme.error,
                            size: 28,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Hapus',
                            style: TextStyle(
                              color: colorScheme.error,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    onDismissed: (_) {
                      context
                          .read<FavoriteProvider>()
                          .removeFavorite(beverage.uniqueId);
                      final messenger = ScaffoldMessenger.of(context);
                      messenger.hideCurrentSnackBar();
                      messenger.showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 2),
                          content: Text(
                            '${beverage.title} dihapus dari Favorite',
                          ),
                        ),
                      );
                    },
                    child: BeverageCard(
                      beverage: beverage,
                      heroTag: heroTag,
                      isFavorite: true,
                      onFavoriteTap: () => context
                          .read<FavoriteProvider>()
                          .removeFavorite(beverage.uniqueId),
                      onRemoveTap: () => context
                          .read<FavoriteProvider>()
                          .removeFavorite(beverage.uniqueId),
                      onTap: () =>
                          _openDetail(context, beverage, heroTag: heroTag),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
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
