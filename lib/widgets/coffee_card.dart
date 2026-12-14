import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../models/coffee_model.dart';

/// Kartu tampilan ringkas untuk satu resep minuman Buna.
class CoffeeCard extends StatelessWidget {
  const CoffeeCard({super.key, required this.coffee});

  final CoffeeModel coffee;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BeverageImage(imageUrl: coffee.image),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  coffee.title,
                  style: textTheme.headlineSmall?.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _TagChip(
                      label: coffee.beverageType == BeverageType.coffee
                          ? 'Coffee'
                          : 'Non-Coffee',
                      backgroundColor: AppColors.primary,
                      textColor: AppColors.surface,
                    ),
                    _TagChip(
                      label: coffee.temperature == BeverageTemperature.hot
                          ? 'Hot'
                          : 'Cold',
                      backgroundColor: AppColors.accent.withValues(alpha: 0.25),
                      textColor: AppColors.text,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  coffee.description.isEmpty
                      ? 'Deskripsi belum tersedia.'
                      : coffee.description,
                  style: textTheme.bodyMedium,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Text(
                  coffee.ingredients.isEmpty
                      ? 'Bahan: Bahan belum tersedia'
                      : 'Bahan: ${coffee.ingredients.join(', ')}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BeverageImage extends StatelessWidget {
  const _BeverageImage({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return const _ImageFallback();
    }

    return SizedBox(
      height: 180,
      width: double.infinity,
      child: Image.network(
        imageUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return const _ImageFallback();
        },
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      width: double.infinity,
      color: AppColors.background,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.local_cafe_rounded,
            size: 48,
            color: AppColors.secondary,
          ),
          SizedBox(height: 8),
          Text(
            'Gambar tidak tersedia',
            style: TextStyle(color: AppColors.secondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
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
