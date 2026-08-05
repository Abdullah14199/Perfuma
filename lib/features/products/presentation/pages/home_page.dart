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
    AppStrings.floral,
    AppStrings.oriental,
    AppStrings.fresh,
    AppStrings.woody,
    AppStrings.citrus,
    AppStrings.aquatic,
  ];
  final List<String> _genders = ['All', 'Women', 'Men', 'Unisex'];
  String _selectedCategory = AppStrings.all;
  String _selectedGender = 'All';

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
                    categories: _categories,
                    selectedCategory: _selectedCategory,
                    onSelected: _onCategorySelected,
                    genders: _genders,
                    selectedGender: _selectedGender,
                    onGenderSelected: _onGenderSelected,
                    padding: padding,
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
  final List<String> categories;
  final String selectedCategory;
  final void Function(String) onSelected;
  final List<String> genders;
  final String selectedGender;
  final void Function(String) onGenderSelected;
  final double padding;

  // 12 top-pad + 56 TextField + 44 gender row + 52 category row
  static const double _height = 164;

  const _StickySearchDelegate({
    required this.searchController,
    required this.categories,
    required this.selectedCategory,
    required this.onSelected,
    required this.genders,
    required this.selectedGender,
    required this.onGenderSelected,
    required this.padding,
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Search bar
          Padding(
            padding: EdgeInsets.fromLTRB(padding, 12, padding, 0),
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
          // Gender filter row
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.fromLTRB(padding, 8, padding, 4),
              itemCount: genders.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final g = genders[index];
                final selected = g == selectedGender;
                return ChoiceChip(
                  avatar: Icon(
                    _genderIcon(g),
                    size: 14,
                    color: selected
                        ? AppColors.white
                        : AppColors.textSecondary,
                  ),
                  label: Text(g),
                  selected: selected,
                  onSelected: (_) => onGenderSelected(g),
                  showCheckmark: false,
                );
              },
            ),
          ),
          // Category filter row
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.fromLTRB(padding, 12, padding, 4),
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final selected = cat == selectedCategory;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  onSelected: (_) => onSelected(cat),
                  showCheckmark: false,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_StickySearchDelegate old) =>
      old.selectedCategory != selectedCategory ||
      old.selectedGender != selectedGender ||
      old.categories != categories ||
      old.genders != genders ||
      old.padding != padding;
}
