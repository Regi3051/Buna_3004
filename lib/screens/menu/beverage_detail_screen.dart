import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/coffee_model.dart';

/// Halaman detail resep minuman yang dipilih dari Home atau Menu.
class BeverageDetailScreen extends StatelessWidget {
  const BeverageDetailScreen({super.key, required this.beverage});

  final CoffeeModel beverage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final typeLabel = beverage.beverageType == BeverageType.coffee
        ? 'Coffee'
        : 'Non-Coffee';
    final temperatureLabel =
        beverage.temperature == BeverageTemperature.hot ? 'Hot' : 'Iced';

    return Scaffold(
      appBar: AppBar(
        title: Text(beverage.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 220,
                width: double.infinity,
                child: beverage.image.isEmpty
                    ? const _DetailImageFallback()
                    : Image.network(
                        beverage.image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const _DetailImageFallback(),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              beverage.title,
              style: textTheme.headlineSmall?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _DetailChip(
                  label: typeLabel,
                  backgroundColor: AppColors.primary,
                  textColor: AppColors.surface,
                ),
                _DetailChip(
                  label: temperatureLabel,
                  backgroundColor: AppColors.accent.withValues(alpha: 0.25),
                  textColor: AppColors.text,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Deskripsi',
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              beverage.description.isEmpty
                  ? 'Deskripsi belum tersedia.'
                  : beverage.description,
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            Text(
              'Bahan-bahan',
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            if (beverage.ingredients.isEmpty)
              Text(
                'Bahan belum tersedia.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.secondary,
                ),
              )
            else
              Wrap(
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
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.accent.withValues(alpha: 0.35),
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
          ],
        ),
      ),
    );
  }
}

class _DetailImageFallback extends StatelessWidget {
  const _DetailImageFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_cafe_rounded,
              size: 52,
              color: AppColors.secondary,
            ),
            SizedBox(height: 8),
            Text(
              'Gambar tidak tersedia',
              style: TextStyle(color: AppColors.secondary),
            ),
          ],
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
