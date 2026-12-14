import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../models/coffee_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coffee_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/beverage_card.dart';
import '../menu/beverage_detail_screen.dart';
import '../menu/menu_screen.dart';

/// Halaman utama aplikasi katalog minuman Buna setelah login.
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
      final provider = context.read<CoffeeProvider>();
      if (provider.status == CoffeeLoadStatus.initial) {
        provider.fetchAllBeverages();
      }
    });
  }

  void _openDetail(CoffeeModel beverage, String heroTag) {
    Navigator.of(context).push(
      BeverageDetailScreen.route(beverage, heroTag: heroTag),
    );
  }

  void _handleExploreMenu() {
    if (widget.onExploreMenu != null) {
      widget.onExploreMenu!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MenuScreen()),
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
      body: SafeArea(
        child: RefreshIndicator(
          color: Theme.of(context).colorScheme.primary,
          onRefresh: () => context.read<CoffeeProvider>().fetchAllBeverages(),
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
                _buildSections(coffeeProvider, favoriteProvider),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSections(
    CoffeeProvider provider,
    FavoriteProvider favoriteProvider,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    switch (provider.status) {
      case CoffeeLoadStatus.initial:
      case CoffeeLoadStatus.loading:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: colorScheme.primary),
                const SizedBox(height: 12),
                const Text('Memuat katalog minuman...'),
              ],
            ),
          ),
        );

      case CoffeeLoadStatus.error:
        return _HomeFeedbackCard(
          icon: Icons.wifi_off_rounded,
          title: 'Gagal Memuat Minuman',
          message:
              provider.errorMessage ?? 'Terjadi kesalahan saat memuat data.',
          buttonLabel: 'Coba Lagi',
          onPressed: () => context.read<CoffeeProvider>().retry(),
        );

      case CoffeeLoadStatus.empty:
        return _HomeFeedbackCard(
          icon: Icons.coffee_outlined,
          title: 'Belum Ada Minuman',
          message: 'Katalog minuman dari server masih kosong.',
          buttonLabel: 'Muat Ulang',
          onPressed: () => context.read<CoffeeProvider>().retry(),
        );

      case CoffeeLoadStatus.loaded:
        final beverages = provider.beverages;
        final featured = beverages.take(4).toList();
        final popular = beverages.length > 4
            ? beverages.skip(4).take(4).toList()
            : beverages;
        final textScale =
            (MediaQuery.textScalerOf(context).scale(14.0) / 14.0).clamp(1.0, 1.8);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader('Featured Beverages'),
            const SizedBox(height: 12),
            SizedBox(
              height: 148.0 + 96.0 * textScale,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: featured.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, index) => SizedBox(
                  width: 176,
                  child: _buildCard(featured[index], 'featured', favoriteProvider),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _sectionHeader('Popular Beverages'),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) => GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: popular.length,
                gridDelegate: BeverageCard.gridDelegateFor(
                  context,
                  availableWidth: constraints.maxWidth,
                ),
                itemBuilder: (_, index) =>
                    _buildCard(popular[index], 'popular', favoriteProvider),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildCard(
    CoffeeModel beverage,
    String prefix,
    FavoriteProvider favoriteProvider,
  ) {
    final heroTag = '${prefix}_${beverage.uniqueId}';
    return BeverageCard(
      beverage: beverage,
      heroTag: heroTag,
      isFavorite: favoriteProvider.isFavorite(beverage.uniqueId),
      onFavoriteTap: () => context
          .read<FavoriteProvider>()
          .toggleFavorite(beverage.uniqueId, beverage: beverage),
      onTap: () => _openDetail(beverage, heroTag),
    );
  }

  Widget _sectionHeader(String title) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontSize: 18,
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        TextButton(
          onPressed: _handleExploreMenu,
          child: const Text('Lihat Semua'),
        ),
      ],
    );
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
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    AppStrings.logoAssetPath,
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Halo, $userName',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Good Coffee, Good Mood',
              style: textTheme.headlineSmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Find your perfect sip',
              style: textTheme.titleMedium?.copyWith(color: colorScheme.secondary),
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
      ),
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
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: colorScheme.secondary),
              const SizedBox(height: 12),
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(message, style: textTheme.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: onPressed, child: Text(buttonLabel)),
            ],
          ),
        ),
      ),
    );
  }
}
