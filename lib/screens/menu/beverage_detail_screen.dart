import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/coffee_model.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/beverage_card.dart';

/// Halaman detail katalog minuman yang menampilkan deskripsi dan komposisi.
class BeverageDetailScreen extends StatelessWidget {
  const BeverageDetailScreen({
    super.key,
    required this.beverage,
    this.heroTag,
  });

  final CoffeeModel beverage;
  final String? heroTag;

  static Route<void> route(CoffeeModel beverage, {String? heroTag}) {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) =>
          BeverageDetailScreen(beverage: beverage, heroTag: heroTag),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  void _toggleFavoriteWithFeedback(BuildContext context, bool currentlyFav) {
    context
        .read<FavoriteProvider>()
        .toggleFavorite(beverage.uniqueId, beverage: beverage);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 1),
          content: Text(
            currentlyFav
                ? '${beverage.title} dihapus dari Favorite'
                : '${beverage.title} ditambahkan ke Favorite',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isFavorite =
        context.watch<FavoriteProvider>().isFavorite(beverage.uniqueId);
    final activeHeartColor = theme.brightness == Brightness.dark
        ? const Color(0xFFEF5350)
        : const Color(0xFFC62828);

    final typeLabel = beverage.beverageType == BeverageType.coffee
        ? 'Coffee'
        : 'Non-Coffee';
    final temperatureLabel =
        beverage.temperature == BeverageTemperature.hot ? 'Hot' : 'Cold';
    final sourceLabel = beverage.sourceCategory == SourceCategory.hotEndpoint
        ? 'Hot Endpoint Catalog'
        : 'Iced Endpoint Catalog';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('detail_back_button'),
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          beverage.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            key: const Key('detail_favorite_button'),
            tooltip: isFavorite ? 'Hapus dari Favorit' : 'Tambah ke Favorit',
            icon: Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: isFavorite ? activeHeartColor : colorScheme.secondary,
            ),
            onPressed: () => context
                .read<FavoriteProvider>()
                .toggleFavorite(beverage.uniqueId, beverage: beverage),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              key: const Key('detail_image_double_tap'),
              onDoubleTap: () =>
                  _toggleFavoriteWithFeedback(context, isFavorite),
              child: Hero(
                tag: heroTag ?? 'beverage-detail-${beverage.uniqueId}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: SizedBox(
                    height: 280,
                    width: double.infinity,
                    child: BeverageNetworkImage(
                      imageUrl: beverage.image,
                      fallbackLogoSize: 64,
                      loadingStrokeWidth: 2.5,
                      fallbackBackgroundColor: colorScheme.surface,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ketuk dua kali gambar untuk menambah/menghapus Favorite',
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 12,
                color: colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              beverage.title,
              style: textTheme.headlineSmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
                fontSize: 24,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip(typeLabel, colorScheme.primary, colorScheme.onPrimary),
                _chip(
                  temperatureLabel,
                  colorScheme.tertiary.withValues(alpha: 0.25),
                  colorScheme.onSurface,
                ),
              ],
            ),
            const SizedBox(height: 24),
            _sectionCard(
              context,
              title: 'Deskripsi',
              child: Text(
                beverage.description.isEmpty
                    ? 'Deskripsi belum tersedia.'
                    : beverage.description,
                style: textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: 16),
            _sectionCard(
              context,
              title: 'Komposisi (Ingredients)',
              child: beverage.ingredients.isEmpty
                  ? Text(
                      'Komposisi belum tersedia.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.secondary,
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final ingredient in beverage.ingredients)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: theme.scaffoldBackgroundColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colorScheme.tertiary
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(ingredient, style: textTheme.bodyMedium),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),
            _sectionCard(
              context,
              title: 'Informasi Katalog',
              child: Column(
                children: [
                  _infoRow(context, 'Jenis Minuman', typeLabel),
                  const SizedBox(height: 8),
                  _infoRow(context, 'Suhu Penyajian', temperatureLabel),
                  const SizedBox(height: 8),
                  _infoRow(context, 'Sumber Data', sourceLabel),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      );

  Widget _infoRow(BuildContext context, String label, String value) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ),
        Text(
          value,
          style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
