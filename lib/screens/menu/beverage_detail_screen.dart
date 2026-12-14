import 'package:flutter/material.dart';

import '../../core/constants/preparation_guides.dart';
import '../../models/coffee_model.dart';

/// Halaman detail resep minuman yang dipilih dari Home atau Menu.
class BeverageDetailScreen extends StatefulWidget {
  const BeverageDetailScreen({
    super.key,
    required this.beverage,
    this.initialIsFavorite = false,
  });

  final CoffeeModel beverage;
  final bool initialIsFavorite;

  /// Membuat rute dengan animasi Fade + Slide yang halus beserta animasi reverse.
  static Route<void> route(CoffeeModel beverage) {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, animation, secondaryAnimation) {
        return BeverageDetailScreen(beverage: beverage);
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

  @override
  State<BeverageDetailScreen> createState() => _BeverageDetailScreenState();
}

class _BeverageDetailScreenState extends State<BeverageDetailScreen> {
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.initialIsFavorite;
  }

  void _toggleFavorite() {
    setState(() {
      _isFavorite = !_isFavorite;
    });
  }

  @override
  Widget build(BuildContext context) {
    final beverage = widget.beverage;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final typeLabel = beverage.beverageType == BeverageType.coffee
        ? 'Coffee'
        : 'Non-Coffee';
    final temperatureLabel =
        beverage.temperature == BeverageTemperature.hot ? 'Hot' : 'Cold';
    final preparationSteps = PreparationGuides.getSteps(beverage.uniqueId);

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
            tooltip: _isFavorite ? 'Hapus dari Favorit' : 'Tambah ke Favorit',
            icon: Icon(
              _isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: colorScheme.primary,
            ),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar utama berukuran besar
            ClipRRect(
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
            ),
            const SizedBox(height: 20),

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

            // Daftar Ingredients dari API
            _SectionCard(
              title: 'Ingredients',
              child: beverage.ingredients.isEmpty
                  ? Text(
                      'Bahan belum tersedia.',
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

            // Saran Penyajian lokal (terpisah dari data API)
            _SectionCard(
              title: 'Saran Penyajian',
              subtitle: 'Panduan penyajian lokal aplikasi Buna',
              child: preparationSteps == null
                  ? Text(
                      PreparationGuides.unavailableMessage,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.secondary,
                        fontStyle: FontStyle.italic,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: List.generate(
                        preparationSteps.length,
                        (index) => Padding(
                          padding: EdgeInsets.only(
                            bottom:
                                index == preparationSteps.length - 1 ? 0 : 12,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: colorScheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${index + 1}',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  preparationSteps[index],
                                  style: textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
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
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 12,
                color: colorScheme.secondary,
              ),
            ),
          ],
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
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_cafe_rounded,
              size: 64,
              color: colorScheme.secondary,
            ),
            const SizedBox(height: 8),
            Text(
              'Gambar tidak tersedia',
              style: TextStyle(color: colorScheme.secondary),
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
