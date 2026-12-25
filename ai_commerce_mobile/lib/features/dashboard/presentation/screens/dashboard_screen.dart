import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/luxury_design.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/smart_product_image.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../market_research/presentation/screens/market_search_screen.dart';
import '../../../products/data/models/canonical_product_model.dart';
import '../../../products/presentation/providers/product_notifier.dart';
import '../../../products/presentation/screens/product_details_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _searchQuery;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchSubmitted(String value) {
    setState(() {
      _searchQuery = value.trim().isEmpty ? null : value.trim();
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = null;
    });
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تسجيل الخروج'),
          content: const Text(
            'هل أنت متأكد من رغبتك في تسجيل الخروج من حسابك؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.avoid),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('تسجيل خروج'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(authNotifierProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final userName = authState is Authenticated
        ? authState.user.name
        : 'التاجر';
    final productsAsync = ref.watch(productsListProvider(_searchQuery));

    return Scaffold(
      backgroundColor: LuxuryDesign.bgDeep,
      appBar: AppBar(
        backgroundColor: LuxuryDesign.bgDeep,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: LuxuryDesign.gold.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: LuxuryDesign.gold.withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(
                Icons.auto_awesome_outlined,
                color: LuxuryDesign.goldBright,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              AppStrings.dashboard,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.manage_search_rounded,
              color: LuxuryDesign.textSilver,
            ),
            tooltip: AppStrings.marketResearch,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MarketSearchScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.logout_rounded,
              color: LuxuryDesign.textSilver,
            ),
            tooltip: AppStrings.logout,
            onPressed: _confirmLogout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: LuxuryDesign.gold,
        foregroundColor: LuxuryDesign.bgDeep,
        onPressed: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const MarketSearchScreen()));
        },
        icon: const Icon(Icons.travel_explore_rounded),
        label: const Text(
          'بحث الأسواق',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LuxuryDesign.pageGradient),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(productsListProvider(_searchQuery));
            },
            child: CustomScrollView(
              slivers: [
                // User Greeting & Market Bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildGreetingBanner(userName),
                        const SizedBox(height: 16),
                        _buildMarketQuickSearchCard(),
                        const SizedBox(height: 16),
                        _buildProductsSearchBar(),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

                // KPI Stats Grid (derived from loaded products or server meta counts)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: productsAsync.maybeWhen(
                      data: (paginated) => _buildStatsRow(
                        paginated.items,
                        totalCount: paginated.meta.total,
                      ),
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ),
                ),

                // Products Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          AppStrings.canonicalProducts,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        productsAsync.maybeWhen(
                          data: (paginated) => Text(
                            '${paginated.meta.total} منتج',
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          orElse: () => const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),

                // Products List / Status States
                productsAsync.when(
                  loading: () => const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  ),
                  error: (err, _) => SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.cloud_off_rounded,
                              size: 48,
                              color: AppColors.avoid,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              err.toString(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.avoid),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () => ref.invalidate(
                                productsListProvider(_searchQuery),
                              ),
                              icon: const Icon(Icons.refresh),
                              label: const Text(AppStrings.retry),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  data: (paginated) {
                    final products = paginated.items;
                    if (products.isEmpty) {
                      return SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildEmptyState(),
                      );
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final product = products[index];
                          return _buildProductCard(product);
                        }, childCount: products.length),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGreetingBanner(String userName) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.heroGradientStart,
            AppColors.heroGradientMid,
            AppColors.heroGradientEnd,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: -24,
            top: -24,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            right: -18,
            bottom: -30,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent.withValues(alpha: 0.22),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                      ),
                      child: CircleAvatar(
                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                        radius: 18,
                        child: const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'أهلاً بك، $userName 👋',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            color: AppColors.goldAccent,
                            size: 14,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Pro',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'مساعدك الذكي لتحليل التجارة الإلكترونية، مقارنة الأسعار، واكتشاف أفضل فرص الربح.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarketQuickSearchCard() {
    return InkWell(
      onTap: () {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const MarketSearchScreen()));
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: LuxuryDesign.glassCard(
          borderColor: LuxuryDesign.gold.withValues(alpha: 0.30),
          radius: 18,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: LuxuryDesign.gold.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: LuxuryDesign.gold.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                Icons.travel_explore_rounded,
                color: LuxuryDesign.goldBright,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'بحث الأسواق الحية (نون، جرير، أمازون، eBay)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'استكشف الأسعار الحقيقية وقارن عروض المتاجر لحظياً',
                    style: TextStyle(
                      fontSize: 12,
                      color: LuxuryDesign.textSilver,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: LuxuryDesign.gold.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: LuxuryDesign.goldBright,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsSearchBar() {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      onSubmitted: _onSearchSubmitted,
      decoration: InputDecoration(
        hintText: 'ابحث في منتجاتك المسجلة...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(icon: const Icon(Icons.clear), onPressed: _clearSearch)
            : null,
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.withAlpha(50)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _buildStatsRow(
    List<CanonicalProductModel> products, {
    required int totalCount,
  }) {
    int highOpportunityCount = products
        .where((p) => (p.latestOpportunityScore ?? -1) >= 70)
        .length;
    int moderateCount = products.where((p) {
      final score = p.latestOpportunityScore;
      return score != null && score >= 40 && score < 70;
    }).length;

    return Row(
      children: [
        Expanded(
          child: _buildMiniStatCard(
            title: 'إجمالي المنتجات',
            value: '$totalCount',
            icon: Icons.inventory_2_outlined,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMiniStatCard(
            title: 'فرص واعدة',
            value: '$highOpportunityCount',
            icon: Icons.trending_up,
            color: AppColors.buy,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMiniStatCard(
            title: 'قيد المتابعة',
            value: '$moderateCount',
            icon: Icons.visibility_outlined,
            color: AppColors.watch,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      decoration: LuxuryDesign.glassCard(
        borderColor: color.withValues(alpha: 0.32),
        radius: 16,
      ),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontSize: 10,
              color: LuxuryDesign.textSilver,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(CanonicalProductModel product) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withAlpha(50)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductDetailsScreen(productId: product.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SmartProductImage(
                    imageUrl: product.imageUrl,
                    categoryName: product.categoryName,
                    width: 70,
                    height: 70,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (product.categoryName != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              product.categoryName!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        Text(
                          product.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (product.latestOpportunityScore != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: product.latestOpportunityScore! >= 70
                            ? AppColors.buyLight
                            : AppColors.watchLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: product.latestOpportunityScore! >= 70
                              ? AppColors.buyBorder
                              : AppColors.watchBorder,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            product.latestOpportunityScore!.toStringAsFixed(0),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: product.latestOpportunityScore! >= 70
                                  ? AppColors.buy
                                  : AppColors.watch,
                            ),
                          ),
                          const Text(
                            'فرصة',
                            style: TextStyle(fontSize: 9, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'نطاق السعر:',
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatPriceRange(product),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        '${product.activeListingsCount} عروض',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_back_ios_new,
                        size: 12,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPriceRange(CanonicalProductModel product) {
    final low = product.lowestPrice;
    final high = product.highestPrice;
    final currency = product.priceSummary.currency;

    if (low == null && high == null) {
      return AppStrings.dataUnavailable;
    }
    if (low != null && high != null) {
      if ((low - high).abs() < 0.0001) {
        return CurrencyFormatter.format(low, currency: currency);
      }
      return '${CurrencyFormatter.format(low, currency: currency)} - ${CurrencyFormatter.format(high, currency: currency)}';
    }
    return CurrencyFormatter.format(low ?? high, currency: currency);
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: Colors.grey.withAlpha(120),
            ),
            const SizedBox(height: 16),
            const Text(
              'لا توجد منتجات مسجلة حالياً',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'يمكنك البحث في سوق eBay الحي واكتشاف المنتجات وحفظها في قاعدة البيانات.',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MarketSearchScreen()),
                );
              },
              icon: const Icon(Icons.travel_explore),
              label: const Text('استكشاف سوق eBay الآن'),
            ),
          ],
        ),
      ),
    );
  }
}
