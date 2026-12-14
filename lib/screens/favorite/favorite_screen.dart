import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Halaman daftar minuman favorit (siap dikembangkan pada tahap berikutnya).
class FavoriteScreen extends StatelessWidget {
  const FavoriteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorit'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.favorite_border_rounded,
                size: 56,
                color: AppColors.secondary,
              ),
              const SizedBox(height: 16),
              Text(
                'Belum Ada Resep Favorit',
                style: textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Simpan resep kopi dan minuman favorit Anda di sini.',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
