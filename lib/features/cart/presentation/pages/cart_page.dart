import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_util.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_state.dart';
import '../widgets/cart_item_widget.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final padding = ResponsiveUtil.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.myCart),
        automaticallyImplyLeading: false,
      ),
      body: BlocBuilder<CartBloc, CartState>(
        builder: (context, state) {
          if (state.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.shopping_bag_outlined,
              title: AppStrings.emptyCart,
              subtitle: AppStrings.emptyCartSub,
              actionLabel: 'Shop Now',
              onAction: () => context.go('/home'),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.fromLTRB(padding, 16, padding, 16),
                  itemCount: state.items.length,
                  itemBuilder: (context, index) {
                    return CartItemWidget(item: state.items[index]);
                  },
                ),
              ),
              _buildOrderSummary(context, state, padding),
            ],
          );
        },
      ),
    );
  }

  void _showGuestCheckoutDialog(BuildContext context) {
    showDialog(
      context: context,

      builder: (ctx) => AlertDialog(
        title: const Text('Sign in to Checkout'),
        content: const Text(
          'You need an account to place an order. Sign in or create a free account to continue.',
        ),
        actions: [
          Align(
            alignment: Alignment.topLeft,
            child: TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
          ),
          Align(
            alignment: Alignment.topLeft,
            child: TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.read<AuthBloc>().add(const AuthReturnToRegister());
              },
              child: const Text('Create Account'),
            ),
          ),
          Align(
            alignment: Alignment.topLeft,
            child: TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.read<AuthBloc>().add(const AuthReturnToSignIn());
              },
              child: const Text('Sign In'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary(BuildContext context, CartState state, double padding) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.fromLTRB(padding, 20, padding, 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(AppStrings.subtotal, style: textTheme.bodyMedium),
                Text(
                  'LE ${state.subtotalAmount.toStringAsFixed(0)}',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            if (state.totalBottleFee > 0) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Bottle Fees', style: textTheme.bodyMedium),
                  Text(
                    '+LE ${state.totalBottleFee.toStringAsFixed(0)}',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Delivery', style: textTheme.bodyMedium),
                Text(
                  'Cash on Delivery',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.primary),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppStrings.total,
                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'LE ${state.totalAmount.toStringAsFixed(0)}',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            BlocBuilder<AuthBloc, AuthState>(
              builder: (context, authState) {
                final isGuest = authState is AuthGuest;
                return Semantics(
                  identifier: 'proceed_to_checkout_btn',
                  button: true,
                  child: ElevatedButton(
                  onPressed: isGuest
                      ? () => _showGuestCheckoutDialog(context)
                      : () => context.push('/orders/checkout'),
                  child: Text(AppStrings.checkout.toUpperCase()),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
