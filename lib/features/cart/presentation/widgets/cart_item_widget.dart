import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/cart_item_entity.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_event.dart';

class CartItemWidget extends StatelessWidget {
  final CartItemEntity item;

  const CartItemWidget({super.key, required this.item});

  // Custom-request items carry a local photo path instead of a URL.
  Widget _buildImage() {
    final url = item.product.imageUrl;
    final placeholder = Container(
      width: 80,
      height: 80,
      color: AppColors.surfaceVariant,
      child: const Icon(Icons.spa, color: AppColors.border),
    );

    if (url.isEmpty) return placeholder;

    if (!url.startsWith('http')) {
      return Image.file(
        File(url),
        width: 80,
        height: 80,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    return CachedNetworkImage(
      imageUrl: url,
      width: 80,
      height: 80,
      fit: BoxFit.cover,
      placeholder: (_, __) => placeholder,
      errorWidget: (_, __, ___) => placeholder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          // ── Product row ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _buildImage(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.product.brand,
                        style: textTheme.bodySmall?.copyWith(color: AppColors.primary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.product.name,
                        style: textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(item.product.volume, style: textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'LE ${item.totalPrice.toStringAsFixed(0)}',
                                style: textTheme.titleSmall?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (item.withBottle)
                                Text(
                                  '+LE 120 bottle',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.primary,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                          const Spacer(),
                          _QuantityControl(item: item),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.textHint),
                  onPressed: () => context
                      .read<CartBloc>()
                      .add(RemoveFromCart(productId: item.product.id)),
                ),
              ],
            ),
          ),

          // ── Bottle option ────────────────────────────────────────────
          Semantics(
            identifier: 'add_bottle_toggle',
            button: true,
            child: InkWell(
            onTap: () => context
                .read<CartBloc>()
                .add(ToggleBottle(productId: item.product.id)),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: item.withBottle
                    ? AppColors.primary.withValues(alpha: 0.06)
                    : AppColors.surfaceVariant.withValues(alpha: 0.5),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                border: Border(
                  top: BorderSide(color: AppColors.divider),
                ),
              ),
              child: Row(
                children: [
                  IgnorePointer(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: Checkbox(
                        value: item.withBottle,
                        onChanged: (_) {},
                        activeColor: AppColors.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(Icons.local_florist_outlined, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Add original bottle',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                  Text(
                    '+LE 120',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  final CartItemEntity item;
  const _QuantityControl({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _CircleButton(
          icon: Icons.remove,
          semanticLabel: 'Decrease quantity',
          onTap: () => context.read<CartBloc>().add(
                UpdateCartQuantity(
                  productId: item.product.id,
                  quantity: item.quantity - 1,
                ),
              ),
        ),
        SizedBox(
          width: 32,
          child: Text(
            '${item.quantity}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        _CircleButton(
          icon: Icons.add,
          semanticLabel: 'Increase quantity',
          onTap: () => context.read<CartBloc>().add(
                UpdateCartQuantity(
                  productId: item.product.id,
                  quantity: item.quantity + 1,
                ),
              ),
        ),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? semanticLabel;
  const _CircleButton({required this.icon, required this.onTap, this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: true,
      child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 14, color: AppColors.textPrimary),
      ),
    ),
    );
  }
}
