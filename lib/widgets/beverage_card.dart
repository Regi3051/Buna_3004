import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../models/coffee_model.dart';

/// Gambar minuman jaringan dengan indikator loading dan fallback logo lokal Buna.
class BeverageNetworkImage extends StatelessWidget {
  const BeverageNetworkImage({
    super.key,
    required this.imageUrl,
    this.fallbackLogoSize = 38,
    this.loadingStrokeWidth = 2,
    this.fallbackBackgroundColor,
  });

  final String imageUrl;
  final double fallbackLogoSize;
  final double loadingStrokeWidth;
  final Color? fallbackBackgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bgColor = fallbackBackgroundColor ?? theme.scaffoldBackgroundColor;

    Widget fallback() => Container(
          color: bgColor,
          padding: const EdgeInsets.all(8),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      AppStrings.logoAssetPath,
                      width: fallbackLogoSize,
                      height: fallbackLogoSize,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Gambar tidak tersedia',
                    style: TextStyle(
                      color: colorScheme.secondary,
                      fontSize: fallbackLogoSize > 48 ? 14 : 11,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );

    if (imageUrl.isEmpty) return fallback();

    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      loadingBuilder: (_, child, progress) => progress == null
          ? child
          : Container(
              color: bgColor,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: loadingStrokeWidth,
                  color: colorScheme.primary,
                ),
              ),
            ),
      errorBuilder: (_, _, _) => fallback(),
    );
  }
}

/// Kartu minuman reusable untuk katalog Home, Menu, dan Favorite.
class BeverageCard extends StatelessWidget {
  static SliverGridDelegateWithFixedCrossAxisCount gridDelegateFor(
    BuildContext context, {
    required double availableWidth,
  }) {
    final crossAxisCount =
        availableWidth >= 900 ? 4 : (availableWidth >= 600 ? 3 : 2);
    const spacing = 12.0;
    final cardWidth =
        (availableWidth - spacing * (crossAxisCount - 1)) / crossAxisCount;
    final imageHeight = (cardWidth * 0.78).clamp(118.0, 180.0);
    final textScale =
        (MediaQuery.textScalerOf(context).scale(14.0) / 14.0).clamp(1.0, 1.8);
    final badgeAllowance = cardWidth < 165 ? 24.0 : 0.0;

    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: spacing,
      mainAxisSpacing: spacing,
      mainAxisExtent:
          (imageHeight + (94.0 + badgeAllowance) * textScale).ceilToDouble(),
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
    final activeHeartColor = theme.brightness == Brightness.dark
        ? const Color(0xFFEF5350)
        : const Color(0xFFC62828);

    final image = BeverageNetworkImage(imageUrl: beverage.image);
    final thumbnail = Stack(
      fit: StackFit.expand,
      children: [
        if (heroTag != null) Hero(tag: heroTag!, child: image) else image,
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
                Expanded(child: thumbnail)
              else
                AspectRatio(aspectRatio: 16 / 10, child: thumbnail),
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
                        _badge(
                          beverage.beverageType == BeverageType.coffee
                              ? 'Coffee'
                              : 'Non-Coffee',
                          colorScheme.primary,
                          colorScheme.onPrimary,
                        ),
                        _badge(
                          beverage.temperature == BeverageTemperature.hot
                              ? 'Hot'
                              : 'Iced',
                          colorScheme.tertiary.withValues(alpha: 0.25),
                          colorScheme.onSurface,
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

  Widget _badge(String label, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
        ),
      );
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
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 18, color: iconColor),
          ),
        ),
      ),
    );
  }
}
