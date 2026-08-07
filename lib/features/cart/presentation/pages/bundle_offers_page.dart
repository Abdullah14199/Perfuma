import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../injection_container.dart';
import '../../../products/domain/entities/product_entity.dart';
import '../../../products/domain/usecases/get_products_usecase.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_event.dart';

class _BundleType {
  final String label;
  final double price;
  final List<String> volumes; // required volume of each of the 2 slots
  const _BundleType(this.label, this.price, this.volumes);
}

/// Pick any 2 perfumes at a fixed bundle price:
///   • 50ml + 100ml  → LE 1200
///   • 100ml + 100ml → LE 1500
class BundleOffersPage extends StatefulWidget {
  const BundleOffersPage({super.key});

  @override
  State<BundleOffersPage> createState() => _BundleOffersPageState();
}

class _BundleOffersPageState extends State<BundleOffersPage> {
  static const _bundles = [
    _BundleType('50ml + 100ml', 1200, ['50ml', '100ml']),
    _BundleType('100ml + 100ml', 1500, ['100ml', '100ml']),
  ];

  int _selectedBundle = 0;
  final List<ProductEntity?> _picks = [null, null];
  late Future<List<ProductEntity>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _productsFuture = _loadProducts();
  }

  Future<List<ProductEntity>> _loadProducts() async {
    final result = await sl<GetProductsUseCase>()(const GetProductsParams());
    return result.fold((_) => <ProductEntity>[], (all) => all);
  }

  _BundleType get _bundle => _bundles[_selectedBundle];

  Future<void> _pickPerfume(int slot) async {
    final volume = _bundle.volumes[slot];
    final products = await _productsFuture;
    if (!mounted) return;
    final candidates = products
        .where((p) => p.volume == volume && p.inStock)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    final picked = await showModalBottomSheet<ProductEntity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PerfumePickerSheet(volume: volume, products: candidates),
    );
    if (picked != null && mounted) {
      setState(() => _picks[slot] = picked);
    }
  }

  void _addBundleToCart() {
    final p1 = _picks[0];
    final p2 = _picks[1];
    if (p1 == null || p2 == null) return;

    final bundleProduct = ProductEntity(
      id: 'bundle_${const Uuid().v4()}',
      name: 'Bundle: ${p1.name} (${p1.volume}) + ${p2.name} (${p2.volume})',
      description:
          'Bundle offer — ${_bundle.label} for LE ${_bundle.price.toStringAsFixed(0)}',
      price: _bundle.price,
      imageUrl: p1.imageUrl,
      category: 'Bundle',
      brand: 'Perfuma Offer',
      volume: _bundle.label,
      inStock: true,
    );

    context.read<CartBloc>().add(AddToCart(product: bundleProduct));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Bundle added to cart — LE ${_bundle.price.toStringAsFixed(0)} 🎁'),
        duration: const Duration(seconds: 2),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _picks[0] != null && _picks[1] != null;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Bundle Offers')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose your bundle', style: textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Any 2 perfumes of your choice at one fixed price.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 14),

            // Bundle type cards
            Row(
              children: List.generate(_bundles.length, (i) {
                final b = _bundles[i];
                final selected = _selectedBundle == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _selectedBundle = i;
                      _picks[0] = null;
                      _picks[1] = null;
                    }),
                    child: Container(
                      margin: EdgeInsets.only(right: i == 0 ? 10 : 0),
                      padding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 12),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.surfaceVariant
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.divider,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.card_giftcard,
                              color: AppColors.primary),
                          const SizedBox(height: 8),
                          Text(b.label,
                              style: textTheme.titleSmall?.copyWith(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              )),
                          const SizedBox(height: 4),
                          Text(
                            'LE ${b.price.toStringAsFixed(0)}',
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),

            const SizedBox(height: 24),
            Text('Pick your 2 perfumes', style: textTheme.titleMedium),
            const SizedBox(height: 12),

            _slotTile(context, 0),
            const SizedBox(height: 10),
            _slotTile(context, 1),

            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: Semantics(
                identifier: 'add_bundle_btn',
                button: true,
                child: ElevatedButton.icon(
                  onPressed: ready ? _addBundleToCart : null,
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: Text(
                    'ADD BUNDLE — LE ${_bundle.price.toStringAsFixed(0)}',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slotTile(BuildContext context, int slot) {
    final pick = _picks[slot];
    final volume = _bundle.volumes[slot];
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      identifier: 'bundle_slot_$slot',
      button: true,
      child: GestureDetector(
      onTap: () => _pickPerfume(slot),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: pick != null ? AppColors.primary : AppColors.divider,
            width: pick != null ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: pick != null
                  ? AppNetworkImage(
                      imageUrl: pick.imageUrl,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 56,
                      height: 56,
                      color: AppColors.surfaceVariant,
                      child: const Icon(Icons.add,
                          color: AppColors.primary, size: 26),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pick?.name ?? 'Select perfume ${slot + 1}',
                    style: textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    pick != null ? '${pick.brand} · $volume' : 'Volume: $volume',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              pick != null ? Icons.check_circle : Icons.chevron_right,
              color: pick != null ? AppColors.primary : AppColors.textHint,
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _PerfumePickerSheet extends StatelessWidget {
  final String volume;
  final List<ProductEntity> products;
  const _PerfumePickerSheet({required this.volume, required this.products});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.7,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Text(
              'Choose a $volume perfume',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Expanded(
            child: products.isEmpty
                ? Center(
                    child: Text(
                      'No $volume perfumes available',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final p = products[i];
                      return Semantics(
                        identifier: 'picker_item',
                        button: true,
                        child: ListTile(
                        onTap: () => Navigator.of(context).pop(p),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: AppColors.divider),
                        ),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: AppNetworkImage(
                            imageUrl: p.imageUrl,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                          ),
                        ),
                        title: Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          '${p.brand} · ${p.category}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing: Text(
                          'LE ${p.price.toStringAsFixed(0)}',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
