import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../models/coffee_model.dart';

/// Kartu minuman reusable untuk menampilkan item katalog pada Home, Menu, dan Favorite.
class BeverageCard extends StatelessWidget {
  /// Menghitung konfigurasi `GridView.builder` yang responsif terhadap lebar
  /// layar Android dan skala teks sistem agar kartu dan label tidak terpotong.
  static SliverGridDelegateWithFixedCrossAxisCount gridDelegateFor(
    BuildContext context, {
    required double availableWidth,
  }) {
    final crossAxisCount = availableWidth >= 900
        ? 4
        : (availableWidth >= 600 ? 3 : 2);
    const crossAxisSpacing = 12.0;
    const mainAxisSpacing = 12.0;

    final cardWidth =
        (availableWidth - crossAxisSpacing * (crossAxisCount - 1)) /
            crossAxisCount;
    final imageHeight = (cardWidth * 0.78).clamp(118.0, 180.0);
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    final badgeAllowance = cardWidth < 165 ? 24.0 : 0.0;
    final contentHeight = (94.0 + badgeAllowance) * textScale.clamp(1.0, 1.8);

    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: crossAxisSpacing,
      mainAxisSpacing: mainAxisSpacing,
      mainAxisExtent: (imageHeight + contentHeight).ceilToDouble(),
    );
  }

  const BeverageCard({
    super.key,
    required this.beverage,
    this.heroTag,
    this.onTap,
    this.onFavoriteTap,
    this.onRemoveTap,
    this.isFavorite = false,
    this.expandImage = true,
  });

  final CoffeeModel beverage;
  final String? heroTag;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onRemoveTap;
  final bool isFavorite;
  final bool expandImage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final typeLabel = beverage.beverageType == BeverageType.coffee
        ? 'Coffee'
        : 'Non-Coffee';
    final temperatureLabel =
        beverage.temperature == BeverageTemperature.hot ? 'Hot' : 'Iced';

    final imageWidget = _BeverageThumbnail(
      imageUrl: beverage.image,
      heroTag: heroTag,
      isFavorite: isFavorite,
      onFavoriteTap: onFavoriteTap,
      onRemoveTap: onRemoveTap,
    );

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.tertiary.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (expandImage)
                Expanded(child: imageWidget)
              else
                AspectRatio(aspectRatio: 16 / 10, child: imageWidget),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      beverage.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _LabelBadge(
                          label: typeLabel,
                          backgroundColor: colorScheme.primary,
                          textColor: colorScheme.onPrimary,
                        ),
                        _LabelBadge(
                          label: temperatureLabel,
                          backgroundColor:
                              colorScheme.tertiary.withValues(alpha: 0.25),
                          textColor: colorScheme.onSurface,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BeverageThumbnail extends StatelessWidget {
  const _BeverageThumbnail({
    required this.imageUrl,
    this.heroTag,
    required this.isFavorite,
    this.onFavoriteTap,
    this.onRemoveTap,
  });

  final String imageUrl;
  final String? heroTag;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onRemoveTap;

  static const Color _lightHeartColor = Color(0xFFC62828);
  static const Color _darkHeartColor = Color(0xFFEF5350);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final activeHeartColor = theme.brightness == Brightness.dark
        ? _darkHeartColor
        : _lightHeartColor;

    final baseImage = imageUrl.isEmpty
        ? const _ThumbnailFallback()
        : Image.network(
            imageUrl,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) {
                return child;
              }
              return Container(
                color: theme.scaffoldBackgroundColor,
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.primary,
                  ),
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return const _ThumbnailFallback();
            },
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (heroTag != null) Hero(tag: heroTag!, child: baseImage) else baseImage,
        Positioned(
          top: 8,
          right: 8,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onRemoveTap != null) ...[
                _OverlayIconButton(
                  tooltip: 'Hapus dari Favorit',
                  icon: Icons.delete_outline_rounded,
                  iconColor: colorScheme.primary,
                  onTap: onRemoveTap,
                ),
                const SizedBox(width: 6),
              ],
              _OverlayIconButton(
                tooltip:
                    isFavorite ? 'Hapus dari Favorit' : 'Tambah ke Favorit',
                icon: isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                iconColor:
                    isFavorite ? activeHeartColor : colorScheme.secondary,
                onTap: onFavoriteTap,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OverlayIconButton extends StatelessWidget {
  const _OverlayIconButton({
    required this.tooltip,
    required this.icon,
    required this.iconColor,
    this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: colorScheme.surface.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(
              icon,
              size: 18,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThumbnailFallback extends StatelessWidget {
  const _ThumbnailFallback();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      color: theme.scaffoldBackgroundColor,
      padding: const EdgeInsets.all(8),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  AppStrings.logoAssetPath,
                  width: 38,
                  height: 38,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Gambar tidak tersedia',
                style: TextStyle(
                  color: colorScheme.secondary,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabelBadge extends StatelessWidget {
  const _LabelBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
