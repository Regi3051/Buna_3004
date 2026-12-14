import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/coffee_model.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/beverage_card.dart';
import '../menu/beverage_detail_screen.dart';

/// Halaman daftar minuman favorit pengguna langsung dari SQLite per Firebase UID.
class FavoriteScreen extends StatelessWidget {
  const FavoriteScreen({super.key});

  void _openDetail(BuildContext context, CoffeeModel beverage, String heroTag) {
    Navigator.of(context).push(
      BeverageDetailScreen.route(beverage, heroTag: heroTag),
    );
  }

  @override
  Widget build(BuildContext context) {
    final favoriteProvider = context.watch<FavoriteProvider>();
    final favorites = favoriteProvider.favorites;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('My Favorites')),
      body: (!favoriteProvider.isLoaded && favorites.isEmpty)
          ? Center(
              child: CircularProgressIndicator(color: colorScheme.primary),
            )
          : favorites.isEmpty
              ? const _EmptyFavoritesState()
              : _buildList(context, favorites, favoriteProvider.migrationNotice),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<CoffeeModel> favorites,
    String? notice,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        if (notice != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Card(
              key: const Key('favorite_migration_notice'),
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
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
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const padding = 16.0;
              final availableWidth =
                  (constraints.maxWidth - padding * 2).clamp(200.0, 2000.0);

              return GridView.builder(
                padding: const EdgeInsets.all(padding),
                itemCount: favorites.length,
                gridDelegate: BeverageCard.gridDelegateFor(
                  context,
                  availableWidth: availableWidth,
                ),
                itemBuilder: (context, index) {
                  final beverage = favorites[index];
                  final heroTag = 'favorite_${beverage.uniqueId}';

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
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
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
                      onTap: () => _openDetail(context, beverage, heroTag),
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
              style: textTheme.bodyMedium?.copyWith(color: colorScheme.secondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
