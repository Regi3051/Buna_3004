import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../models/coffee_model.dart';

/// Kartu minuman reusable untuk menampilkan ringkasan resep pada Home, Menu, dan Favorite.
class BeverageCard extends StatelessWidget {
  const BeverageCard({
    super.key,
    required this.beverage,
    this.onTap,
    this.onFavoriteTap,
    this.onRemoveTap,
    this.isFavorite = false,
    this.expandImage = true,
  });

  final CoffeeModel beverage;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onRemoveTap;
  final bool isFavorite;
  final bool expandImage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final typeLabel = beverage.beverageType == BeverageType.coffee
        ? 'Coffee'
        : 'Non-Coffee';
    final temperatureLabel =
        beverage.temperature == BeverageTemperature.hot ? 'Hot' : 'Iced';

    final imageWidget = _BeverageThumbnail(
      imageUrl: beverage.image,
      isFavorite: isFavorite,
      onFavoriteTap: onFavoriteTap,
      onRemoveTap: onRemoveTap,
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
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
                        color: AppColors.text,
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
                          backgroundColor: AppColors.primary,
                          textColor: AppColors.surface,
                        ),
                        _LabelBadge(
                          label: temperatureLabel,
                          backgroundColor:
                              AppColors.accent.withValues(alpha: 0.25),
                          textColor: AppColors.text,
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
    required this.isFavorite,
    this.onFavoriteTap,
    this.onRemoveTap,
  });

  final String imageUrl;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onRemoveTap;

  static const Color _activeHeartColor = Color(0xFFC62828);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (imageUrl.isEmpty)
          const _ThumbnailFallback()
        else
          Image.network(
            imageUrl,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) {
                return child;
              }
              return Container(
                color: AppColors.background,
                child: const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return const _ThumbnailFallback();
            },
          ),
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
                  iconColor: AppColors.primary,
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
                    isFavorite ? _activeHeartColor : AppColors.secondary,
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
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface.withValues(alpha: 0.92),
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
    return Container(
      color: AppColors.background,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_cafe_rounded,
              size: 36,
              color: AppColors.secondary,
            ),
            SizedBox(height: 4),
            Text(
              'Gambar tidak tersedia',
              style: TextStyle(
                color: AppColors.secondary,
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
            ),
          ],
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
