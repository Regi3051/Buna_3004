import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/coffee_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coffee_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/beverage_card.dart';
import '../menu/beverage_detail_screen.dart';
import '../menu/menu_screen.dart';

/// Halaman utama aplikasi Buna setelah login.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onExploreMenu});

  final VoidCallback? onExploreMenu;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final coffeeProvider = context.read<CoffeeProvider>();
      if (coffeeProvider.status == CoffeeLoadStatus.initial) {
        coffeeProvider.fetchAllBeverages();
      }
    });
  }

  void _openDetail(CoffeeModel beverage) {
    Navigator.of(context).push(
      BeverageDetailScreen.route(beverage),
    );
  }

  void _handleExploreMenu() {
    if (widget.onExploreMenu != null) {
      widget.onExploreMenu!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const MenuScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final coffeeProvider = context.watch<CoffeeProvider>();
    final favoriteProvider = context.watch<FavoriteProvider>();
    final displayName =
        user?.fullName.isNotEmpty == true ? user!.fullName : 'Coffee Lover';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: coffeeProvider.fetchAllBeverages,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _WelcomeHeader(
                  userName: displayName,
                  onExploreMenu: _handleExploreMenu,
                ),
                const SizedBox(height: 24),
                _buildBeverageSections(coffeeProvider, favoriteProvider),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBeverageSections(
    CoffeeProvider provider,
    FavoriteProvider favoriteProvider,
  ) {
    switch (provider.status) {
      case CoffeeLoadStatus.initial:
      case CoffeeLoadStatus.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 12),
                Text('Memuat rekomendasi minuman...'),
              ],
            ),
          ),
        );

      case CoffeeLoadStatus.error:
        return _HomeFeedbackCard(
          icon: Icons.wifi_off_rounded,
          title: 'Gagal Memuat Minuman',
          message: provider.errorMessage ?? 'Terjadi kesalahan saat memuat data.',
          buttonLabel: 'Coba Lagi',
          onPressed: provider.retry,
        );

      case CoffeeLoadStatus.empty:
        return _HomeFeedbackCard(
          icon: Icons.coffee_outlined,
          title: 'Belum Ada Minuman',
          message: 'Data minuman dari server masih kosong.',
          buttonLabel: 'Muat Ulang',
          onPressed: provider.retry,
        );

      case CoffeeLoadStatus.loaded:
        final beverages = provider.beverages;
        final featured = beverages.take(4).toList();
        final popular = beverages.length > 4
            ? beverages.skip(4).take(4).toList()
            : beverages;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(
              title: 'Featured Beverages',
              onActionTap: _handleExploreMenu,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 244,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: featured.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final beverage = featured[index];
                  return SizedBox(
                    width: 176,
                    child: BeverageCard(
                      beverage: beverage,
                      isFavorite: favoriteProvider.isFavorite(beverage.uniqueId),
                      onFavoriteTap: () => favoriteProvider
                          .toggleFavorite(beverage.uniqueId),
                      onTap: () => _openDetail(beverage),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            _SectionHeader(
              title: 'Popular Beverages',
              onActionTap: _handleExploreMenu,
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: popular.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 252,
              ),
              itemBuilder: (context, index) {
                final beverage = popular[index];
                return BeverageCard(
                  beverage: beverage,
                  isFavorite: favoriteProvider.isFavorite(beverage.uniqueId),
                  onFavoriteTap: () =>
                      favoriteProvider.toggleFavorite(beverage.uniqueId),
                  onTap: () => _openDetail(beverage),
                );
              },
            ),
          ],
        );
    }
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({
    required this.userName,
    required this.onExploreMenu,
  });

  final String userName;
  final VoidCallback onExploreMenu;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Halo, $userName',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.secondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Good Coffee, Good Mood',
            style: textTheme.headlineSmall?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Find your perfect sip',
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            key: const Key('explore_menu_button'),
            onPressed: onExploreMenu,
            icon: const Icon(Icons.local_cafe_rounded, size: 18),
            label: const Text('Explore Menu'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.onActionTap,
  });

  final String title;
  final VoidCallback onActionTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 18,
              color: AppColors.text,
              fontWeight: FontWeight.w700,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        TextButton(
          onPressed: onActionTap,
          child: const Text('Lihat Semua'),
        ),
      ],
    );
  }
}

class _HomeFeedbackCard extends StatelessWidget {
  const _HomeFeedbackCard({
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

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: AppColors.secondary),
          const SizedBox(height: 12),
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.text,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onPressed,
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}
