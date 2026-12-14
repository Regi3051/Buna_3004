import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../models/coffee_model.dart';
import '../../providers/favorite_provider.dart';

/// Halaman detail katalog minuman yang menampilkan informasi, deskripsi,
/// dan komposisi dari minuman terpilih.
class BeverageDetailScreen extends StatelessWidget {
  const BeverageDetailScreen({
    super.key,
    required this.beverage,
    this.heroTag,
  });

  final CoffeeModel beverage;
  final String? heroTag;

  static const Color _lightHeartColor = Color(0xFFC62828);
  static const Color _darkHeartColor = Color(0xFFEF5350);

  /// Membuat rute dengan animasi Fade + Slide yang halus beserta animasi reverse.
  static Route<void> route(
    CoffeeModel beverage, {
    String? heroTag,
  }) {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, animation, secondaryAnimation) {
        return BeverageDetailScreen(
          beverage: beverage,
          heroTag: heroTag,
        );
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        return FadeTransition(
          opacity: curvedAnimation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curvedAnimation),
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
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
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
    final activeHeartColor = theme.brightness == Brightness.dark
        ? _darkHeartColor
        : _lightHeartColor;
    final isFavorite =
        context.watch<FavoriteProvider>().isFavorite(beverage.uniqueId);

    final typeLabel = beverage.beverageType == BeverageType.coffee
        ? 'Coffee'
        : 'Non-Coffee';
    final temperatureLabel =
        beverage.temperature == BeverageTemperature.hot ? 'Hot' : 'Cold';
    final sourceLabel = beverage.sourceCategory == SourceCategory.hotEndpoint
        ? 'Hot Endpoint Catalog'
        : 'Iced Endpoint Catalog';
    final resolvedHeroTag = heroTag ?? 'beverage-detail-${beverage.uniqueId}';

    final heroImage = ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 280,
        width: double.infinity,
        child: beverage.image.isEmpty
            ? _DetailImageFallback(colorScheme: colorScheme)
            : Image.network(
                beverage.image,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) {
                    return child;
                  }
                  return Container(
                    color: colorScheme.surface,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: colorScheme.primary,
                      ),
                    ),
                  );
                },
                errorBuilder: (_, _, _) =>
                    _DetailImageFallback(colorScheme: colorScheme),
              ),
      ),
    );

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
            // Gambar utama dengan Hero Animation dan gesture double-tap
            GestureDetector(
              key: const Key('detail_image_double_tap'),
              onDoubleTap: () =>
                  _toggleFavoriteWithFeedback(context, isFavorite),
              child: Hero(
                tag: resolvedHeroTag,
                child: heroImage,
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

            // Nama minuman dan label kategori + suhu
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
                _DetailChip(
                  label: typeLabel,
                  backgroundColor: colorScheme.primary,
                  textColor: colorScheme.onPrimary,
                ),
                _DetailChip(
                  label: temperatureLabel,
                  backgroundColor: colorScheme.tertiary.withValues(alpha: 0.25),
                  textColor: colorScheme.onSurface,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Deskripsi dari API
            _SectionCard(
              title: 'Deskripsi',
              child: Text(
                beverage.description.isEmpty
                    ? 'Deskripsi belum tersedia.'
                    : beverage.description,
                style: textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: 16),

            // Daftar Komposisi / Ingredients dari API
            _SectionCard(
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
                      children: beverage.ingredients
                          .map(
                            (ingredient) => Container(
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
                              child: Text(
                                ingredient,
                                style: textTheme.bodyMedium,
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
            const SizedBox(height: 16),

            // Informasi klasifikasi katalog minuman
            _SectionCard(
              title: 'Informasi Katalog',
              child: Column(
                children: [
                  _CatalogInfoRow(label: 'Jenis Minuman', value: typeLabel),
                  const SizedBox(height: 8),
                  _CatalogInfoRow(
                    label: 'Suhu Penyajian',
                    value: temperatureLabel,
                  ),
                  const SizedBox(height: 8),
                  _CatalogInfoRow(label: 'Sumber Data', value: sourceLabel),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogInfoRow extends StatelessWidget {
  const _CatalogInfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(color: colorScheme.secondary),
          ),
        ),
        Text(
          value,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.tertiary.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _DetailImageFallback extends StatelessWidget {
  const _DetailImageFallback({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: colorScheme.surface,
      padding: const EdgeInsets.all(16),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  AppStrings.logoAssetPath,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Gambar tidak tersedia',
                style: TextStyle(color: colorScheme.secondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
