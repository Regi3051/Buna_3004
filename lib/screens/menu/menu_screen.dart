import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/coffee_provider.dart';
import '../../widgets/coffee_card.dart';

/// Halaman daftar menu minuman yang mengambil data dari API Hot & Iced.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<CoffeeProvider>();
      if (provider.status == CoffeeLoadStatus.initial) {
        provider.fetchAllBeverages();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Minuman'),
      ),
      body: Consumer<CoffeeProvider>(
        builder: (context, provider, _) {
          switch (provider.status) {
            case CoffeeLoadStatus.initial:
            case CoffeeLoadStatus.loading:
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 16),
                    Text('Memuat resep minuman...'),
                  ],
                ),
              );

            case CoffeeLoadStatus.error:
              return _StateMessage(
                icon: Icons.wifi_off_rounded,
                title: 'Gagal Memuat Data',
                message: provider.errorMessage ??
                    'Terjadi kesalahan saat menghubungi server.',
                buttonLabel: 'Coba Lagi',
                onPressed: provider.retry,
              );

            case CoffeeLoadStatus.empty:
              return _StateMessage(
                icon: Icons.coffee_outlined,
                title: 'Menu Masih Kosong',
                message: 'Belum ada data minuman yang tersedia saat ini.',
                buttonLabel: 'Muat Ulang',
                onPressed: provider.retry,
              );

            case CoffeeLoadStatus.loaded:
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: provider.fetchAllBeverages,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: provider.beverages.length,
                  itemBuilder: (context, index) {
                    return CoffeeCard(coffee: provider.beverages[index]);
                  },
                ),
              );
          }
        },
      ),
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: AppColors.secondary),
            const SizedBox(height: 16),
            Text(
              title,
              style: textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onPressed,
              child: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
