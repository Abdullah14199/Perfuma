import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_util.dart';
import '../../../../core/widgets/custom_loading.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../cart/presentation/bloc/cart_event.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../bloc/products_state.dart';
import '../widgets/banner_carousel.dart';
import '../widgets/product_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchController = TextEditingController();
  final List<String> _categories = [
    AppStrings.all,
    AppStrings.signature,
    AppStrings.floral,
    AppStrings.oriental,
    AppStrings.fresh,
    AppStrings.woody,
    AppStrings.citrus,
    AppStrings.aquatic,
  ];
  final List<String> _genders = ['All', 'Women', 'Men', 'Unisex'];
  final List<String> _occasions = ['All', 'Morning', 'Night', 'Party'];
  String _selectedCategory = AppStrings.all;
  String _selectedGender = 'All';
  String _selectedOccasion = 'All';

  @override
  void initState() {
    super.initState();
    context.read<ProductsBloc>().add(const LoadProducts());
    _searchController.addListener(() {
      context.read<ProductsBloc>().add(
        SearchProducts(query: _searchController.text),
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onCategorySelected(String category) {
    setState(() => _selectedCategory = category);
    context.read<ProductsBloc>().add(
      FilterByCategory(
        category: category == AppStrings.all ? null : category,
      ),
    );
  }

  void _onGenderSelected(String gender) {
    setState(() => _selectedGender = gender);
    context.read<ProductsBloc>().add(
      FilterByGender(gender: gender == 'All' ? null : gender),
    );
  }

  void _onOccasionSelected(String occasion) {
    setState(() => _selectedOccasion = occasion);
    context.read<ProductsBloc>().add(
      FilterByOccasion(occasion: occasion == 'All' ? null : occasion),
    );
  }

  static IconData _occasionIcon(String occasion) {
    switch (occasion) {
      case 'Morning':
        return Icons.wb_sunny_outlined;
      case 'Night':
        return Icons.nightlight_outlined;
      case 'Party':
        return Icons.celebration_outlined;
      default:
        return Icons.all_inclusive;
    }
  }

  void _showFilterSheet() {
    // Temp selections — committed only when Apply is tapped
    var tempCategory = _selectedCategory;
    var tempGender = _selectedGender;
    var tempOccasion = _selectedOccasion;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Widget chips(List<String> options, String selected,
              void Function(String) onPick,
              {IconData Function(String)? icon}) {
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: options.map((o) {
                final isSelected = o == selected;
                return ChoiceChip(
                  avatar: icon != null
                      ? Icon(
                          icon(o),
                          size: 14,
                          color: isSelected
                              ? AppColors.white
                              : AppColors.textSecondary,
                        )
                      : null,
                  label: Text(o),
                  selected: isSelected,
                  onSelected: (_) => setSheetState(() => onPick(o)),
                  showCheckmark: false,
                );
              }).toList(),
            );
          }

          Widget sectionTitle(String title) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(title,
                    style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
              );

          return Padding(
            padding: EdgeInsets.fromLTRB(
                20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Text('Filters',
                        style: Theme.of(ctx).textTheme.titleMedium),
                    const Spacer(),
                    TextButton(
                      onPressed: () => setSheetState(() {
                        tempCategory = AppStrings.all;
                        tempGender = 'All';
                        tempOccasion = 'All';
                      }),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                sectionTitle('Gender'),
                chips(_genders, tempGender, (v) => tempGender = v,
                    icon: _StickySearchDelegate._genderIcon),
                const SizedBox(height: 18),

                sectionTitle('Category'),
                chips(_categories, tempCategory, (v) => tempCategory = v),
                const SizedBox(height: 18),

                sectionTitle('Occasion'),
                chips(_occasions, tempOccasion, (v) => tempOccasion = v,
                    icon: _occasionIcon),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _onGenderSelected(tempGender);
                      _onCategorySelected(tempCategory);
                      _onOccasionSelected(tempOccasion);
                    },
                    child: const Text('APPLY FILTERS'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = ResponsiveUtil.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocBuilder<ProductsBloc, ProductsState>(
          builder: (context, state) {
            return CustomScrollView(
              slivers: [
                // App header — scrolls away with the banner
                SliverToBoxAdapter(child: _buildHeader(context, padding)),

                // Banner carousel — scrolls away
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(padding, 16, padding, 0),
                    child: const BannerCarousel(),
                  ),
                ),

                // Search bar + gender + categories — always visible
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickySearchDelegate(
                    searchController: _searchController,
                    padding: padding,
                    onFilterTap: _showFilterSheet,
                    filtersActive: _selectedOccasion != 'All' ||
                        _selectedGender != 'All' ||
                        _selectedCategory != AppStrings.all,
                  ),
                ),

                SliverToBoxAdapter(child: const SizedBox(height: 8)),

                // Products
                if (state is ProductsLoading)
                  const SliverFillRemaining(child: CustomLoading())
                else if (state is ProductsLoaded &&
                    state.filteredProducts.isEmpty)
                  SliverFillRemaining(
                    child: EmptyStateWidget(
                      icon: Icons.search_off,
                      title: AppStrings.noProducts,
                      subtitle: 'Try a different category or search term',
                    ),
                  )
                else if (state is ProductsError)
                  SliverFillRemaining(
                    child: ErrorStateWidget(
                      message: state.message,
                      onRetry: () => context
                          .read<ProductsBloc>()
                          .add(const LoadProducts()),
                    ),
                  )
                else if (state is ProductsLoaded)
                  _buildGrid(context, state, padding),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, double padding) {
    return Padding(
      padding: EdgeInsets.fromLTRB(padding, 16, padding, 0),
      child: Row(
        children: [
          Text(
            AppStrings.appName,
            style: GoogleFonts.cormorantGaramond(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: 3,
            ),
          ),
          const Spacer(),
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(
      BuildContext context, ProductsLoaded state, double padding) {
    final columns = ResponsiveUtil.productGridColumns(context);
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(padding, 0, padding, 100),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          childAspectRatio: 0.65,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = state.filteredProducts[index];
            return ProductCard(
              product: product,
              onAddToCart: product.inStock
                  ? () {
                      context
                          .read<CartBloc>()
                          .add(AddToCart(product: product));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${product.name} added to cart'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  : null,
            );
          },
          childCount: state.filteredProducts.length,
        ),
      ),
    );
  }
}

class _StickySearchDelegate extends SliverPersistentHeaderDelegate {
  final TextEditingController searchController;
  final double padding;
  final VoidCallback onFilterTap;
  final bool filtersActive;

  // 12 top-pad + 56 TextField + 12 bottom-pad
  static const double _height = 80;

  const _StickySearchDelegate({
    required this.searchController,
    required this.padding,
    required this.onFilterTap,
    required this.filtersActive,
  });

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  static IconData _genderIcon(String gender) {
    switch (gender) {
      case 'Women':
        return Icons.female;
      case 'Men':
        return Icons.male;
      case 'Unisex':
        return Icons.people_outline;
      default:
        return Icons.all_inclusive;
    }
  }

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ColoredBox(
      color: AppColors.background,
      child: Padding(
        padding: EdgeInsets.fromLTRB(padding, 12, padding, 12),
        child: Row(
          children: [
            Expanded(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: searchController,
                builder: (context, value, _) => TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: AppStrings.searchProducts,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: value.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: searchController.clear,
                          )
                        : null,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Semantics(
              identifier: 'filter_btn',
              button: true,
              child: GestureDetector(
                onTap: onFilterTap,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: filtersActive
                        ? AppColors.primary
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: filtersActive
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                  ),
                  child: Icon(
                    Icons.tune,
                    size: 22,
                    color: filtersActive
                        ? AppColors.white
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_StickySearchDelegate old) =>
      old.filtersActive != filtersActive || old.padding != padding;
}
