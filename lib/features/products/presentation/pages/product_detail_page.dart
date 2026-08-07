import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_util.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/custom_loading.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../injection_container.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../cart/presentation/bloc/cart_event.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../bloc/products_state.dart';
import '../../domain/entities/product_entity.dart';
import '../../domain/usecases/get_products_usecase.dart';
import '../widgets/product_chatbot_sheet.dart';

class ProductDetailPage extends StatefulWidget {
  final String productId;
  const ProductDetailPage({super.key, required this.productId});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<ProductsBloc>().add(LoadProductById(id: widget.productId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProductsBloc, ProductsState>(
      builder: (context, state) {
        if (state is ProductDetailLoading || state is ProductsLoading) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: CustomLoading(),
          );
        } else if (state is ProductDetailLoaded) {
          return ResponsiveUtil.isDesktop(context)
              ? _DesktopLayout(product: state.product)
              : _MobileLayout(product: state.product);
        } else if (state is ProductDetailError) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(),
            body: ErrorStateWidget(
              message: state.message,
              onRetry: () => context.read<ProductsBloc>().add(
                    LoadProductById(id: widget.productId),
                  ),
            ),
          );
        }
        return const Scaffold(backgroundColor: AppColors.background);
      },
    );
  }
}

// ─── Mobile / Tablet layout ──────────────────────────────────────────────────

class _MobileLayout extends StatelessWidget {
  final ProductEntity product;
  const _MobileLayout({required this.product});

  @override
  Widget build(BuildContext context) {
    final imageHeight = ResponsiveUtil.isTablet(context) ? 420.0 : 320.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: imageHeight,
            pinned: true,
            backgroundColor: AppColors.surface,
            leading: _BackButton(),
            flexibleSpace: FlexibleSpaceBar(
              background: AppNetworkImage(
                imageUrl: product.imageUrl,
                fit: BoxFit.cover,
                placeholder: _imagePlaceholder(80),
                errorWidget: _imagePlaceholder(80),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _ProductDetails(product: product),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _AddToCartBar(product: product),
      floatingActionButton: _ChatbotFab(
        product: product,
        heroTag: 'chatbot_${product.id}',
      ),
    );
  }
}

// ─── Desktop layout ───────────────────────────────────────────────────────────

class _DesktopLayout extends StatelessWidget {
  final ProductEntity product;
  const _DesktopLayout({required this.product});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          // Left — full-height sticky image
          Expanded(
            flex: 5,
            child: Stack(
              children: [
                SizedBox.expand(
                  child: AppNetworkImage(
                    imageUrl: product.imageUrl,
                    fit: BoxFit.cover,
                    placeholder: _imagePlaceholder(100),
                    errorWidget: _imagePlaceholder(100),
                  ),
                ),
                // gradient overlay at bottom for depth
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 120,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.3),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 16,
                  left: 16,
                  child: _BackButton(),
                ),
              ],
            ),
          ),

          // Right — scrollable details
          Expanded(
            flex: 4,
            child: Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(40, 48, 40, 24),
                        child: _ProductDetails(product: product),
                      ),
                    ),
                    _AddToCartBar(product: product),
                  ],
                ),
                Positioned(
                  right: 20,
                  bottom: 88,
                  child: _ChatbotFab(
                    product: product,
                    heroTag: 'chatbot_desktop_${product.id}',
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

// ─── Shared widgets ───────────────────────────────────────────────────────────

void _openChatbot(BuildContext context, ProductEntity product) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ProductChatbotSheet(product: product),
  );
}

class _ChatbotFab extends StatefulWidget {
  final ProductEntity product;
  final String heroTag;
  const _ChatbotFab({required this.product, required this.heroTag});

  @override
  State<_ChatbotFab> createState() => _ChatbotFabState();
}

class _ChatbotFabState extends State<_ChatbotFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  late final Animation<double> _scale = Tween<double>(begin: 0.94, end: 1.06)
      .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'chatbot_fab',
      button: true,
      child: ScaleTransition(
        scale: _scale,
        child: GestureDetector(
          onTap: () => _openChatbot(context, widget.product),
          child: Hero(
            tag: widget.heroTag,
            child: Container(
              width: 60,
              height: 60,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.45),
                    blurRadius: 14,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/chatbot.jpg',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

IconData _genderIcon(String gender) {
  switch (gender) {
    case 'Women':
      return Icons.female;
    case 'Men':
      return Icons.male;
    default:
      return Icons.people_outline;
  }
}

IconData _seasonIcon(String season) {
  switch (season.toLowerCase()) {
    case 'summer':
      return Icons.wb_sunny_outlined;
    case 'winter':
      return Icons.ac_unit;
    case 'spring':
      return Icons.local_florist_outlined;
    case 'autumn':
    case 'fall':
      return Icons.eco_outlined;
    default:
      return Icons.all_inclusive;
  }
}

Widget _imagePlaceholder(double iconSize) => Container(
      color: AppColors.surfaceVariant,
      child: Center(
        child: Icon(Icons.spa, size: iconSize, color: AppColors.border),
      ),
    );

class _BackButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: GestureDetector(
        onTap: () => context.pop(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.9),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 8,
              ),
            ],
          ),
          child: const Icon(Icons.arrow_back, size: 20),
        ),
      ),
    );
  }
}

class _ProductDetails extends StatelessWidget {
  final ProductEntity product;
  const _ProductDetails({required this.product});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.brand.toUpperCase(),
          style: textTheme.labelMedium?.copyWith(
            color: AppColors.primary,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 6),
        Text(product.name, style: textTheme.headlineSmall),
        const SizedBox(height: 16),
        Text(
          'LE ${product.price.toStringAsFixed(0)}',
          style: textTheme.headlineMedium?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _infoChip(context, Icons.water_drop_outlined, product.volume),
            _infoChip(context, Icons.category_outlined, product.category),
            _infoChip(
                context, _genderIcon(product.gender), product.gender),
            _infoChip(
                context, _seasonIcon(product.season), product.season),
            _infoChip(context, Icons.timer_outlined,
                'Lasts ${product.longevityRange}h'),
            if (product.rating > 0)
              _infoChip(context, Icons.star,
                  '${product.rating} (${product.reviewCount})'),
          ],
        ),
        const SizedBox(height: 28),
        Text(AppStrings.description, style: textTheme.titleMedium),
        const SizedBox(height: 10),
        Text(
          product.description,
          style: textTheme.bodyMedium?.copyWith(height: 1.7),
        ),
        const SizedBox(height: 32),
        _buildDetailsTable(context, product),
        _SuggestionsSection(
          currentId: product.id,
          category: product.category,
          season: product.season,
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _infoChip(BuildContext context, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTable(BuildContext context, ProductEntity product) {
    final rows = [
      {'label': AppStrings.brand, 'value': product.brand},
      {'label': AppStrings.volume, 'value': product.volume},
      {'label': AppStrings.category, 'value': product.category},
      {'label': 'Gender', 'value': product.gender},
      {'label': 'Season', 'value': product.season},
      {
        'label': 'Longevity',
        'value': '${product.longevityRange} hours (varies by skin type)'
      },
      {'label': AppStrings.inStock, 'value': product.inStock ? 'Yes' : 'No'},
    ];

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: rows.asMap().entries.map((entry) {
          final isLast = entry.key == rows.length - 1;
          final row = entry.value;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: isLast
                  ? null
                  : const Border(
                      bottom: BorderSide(color: AppColors.divider)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 100,
                  child: Text(row['label']!,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
                Expanded(
                  child: Text(
                    row['value']!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Suggestions ─────────────────────────────────────────────────────────────

class _SuggestionsSection extends StatefulWidget {
  final String currentId;
  final String category;
  final String season;

  const _SuggestionsSection({
    required this.currentId,
    required this.category,
    required this.season,
  });

  @override
  State<_SuggestionsSection> createState() => _SuggestionsSectionState();
}

class _SuggestionsSectionState extends State<_SuggestionsSection> {
  late Future<List<ProductEntity>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(_SuggestionsSection old) {
    super.didUpdateWidget(old);
    if (old.currentId != widget.currentId) _future = _load();
  }

  Future<List<ProductEntity>> _load() async {
    // Fetch all products (no category filter) to avoid a Firestore composite
    // index requirement on where('category') + orderBy('name').
    final result = await sl<GetProductsUseCase>()(const GetProductsParams());
    return result.fold(
      (_) => [],
      (all) {
        final others = all
            .where((p) =>
                p.id != widget.currentId && p.category == widget.category)
            .toList();
        others.sort((a, b) {
          final aScore = a.season == widget.season ? 0 : 1;
          final bScore = b.season == widget.season ? 0 : 1;
          return aScore.compareTo(bScore);
        });
        return others.take(6).toList();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ProductEntity>>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData || snap.data!.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 32),
            Text(
              'You May Also Like',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 235,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: snap.data!.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final p = snap.data![i];
                  return _SuggestionCard(
                    product: p,
                    sameSeason: p.season == widget.season,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final ProductEntity product;
  final bool sameSeason;

  const _SuggestionCard({required this.product, required this.sameSeason});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/home/product/${product.id}'),
      child: Container(
        width: 148,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                  child: AppNetworkImage(
                    imageUrl: product.imageUrl,
                    height: 145,
                    width: 148,
                    fit: BoxFit.cover,
                  ),
                ),
                if (sameSeason)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        product.season,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.brand,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.name,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'LE ${product.price.toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddToCartBar extends StatelessWidget {
  final ProductEntity product;
  const _AddToCartBar({required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        child: Semantics(
          identifier: 'add_to_cart_btn',
          button: true,
          child: ElevatedButton.icon(
          onPressed: product.inStock
              ? () {
                  context.read<CartBloc>().add(AddToCart(product: product));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${product.name} added to cart'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              : null,
          icon: const Icon(Icons.shopping_bag_outlined),
          label: Text(
            product.inStock
                ? AppStrings.addToCart.toUpperCase()
                : AppStrings.outOfStock.toUpperCase(),
          ),
          ),
        ),
      ),
    );
  }
}
