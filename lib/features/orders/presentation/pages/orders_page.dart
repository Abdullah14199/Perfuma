import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_util.dart';
import '../../../../core/widgets/custom_loading.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/orders_bloc.dart';
import '../bloc/orders_event.dart';
import '../bloc/orders_state.dart';
import '../widgets/order_card.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  void _loadOrders() {
    final authState = context
        .read<AuthBloc>()
        .state;
    if (authState is AuthAuthenticated) {
      context.read<OrdersBloc>().add(LoadOrders(userId: authState.user.uid));
    }
  }

  Future<void> _refreshOrders() async {
    final completer = Completer<void>();
    final sub = context
        .read<OrdersBloc>()
        .stream
        .listen((state) {
      if ((state is OrdersLoaded || state is OrdersError) &&
          !completer.isCompleted) {
        completer.complete();
      }
    });
    _loadOrders();
    await completer.future;
    await sub.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.myOrders),
        automaticallyImplyLeading: false,
      ),
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, authState) {
          if (authState is AuthGuest) {
            return _buildGuestView(context);
          }
          return _buildOrdersList(context);
        },
      ),
    );
  }

  Widget _buildGuestView(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: AppColors.textHint,
            ),
            const SizedBox(height: 20),
            Text(
              'Sign in to see your orders',
              style: Theme
                  .of(context)
                  .textTheme
                  .titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Track your purchases and order history after signing in.',
              style: Theme
                  .of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () =>
                  context.read<AuthBloc>().add(const AuthReturnToSignIn()),
              icon: const Icon(Icons.login),
              label: const Text('SIGN IN'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersList(BuildContext context) {
    final padding = ResponsiveUtil.horizontalPadding(context);
    return BlocConsumer<OrdersBloc, OrdersState>(
      listener: (context, state) {
        if (state is OrderCancelled) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order cancelled successfully'),
              backgroundColor: AppColors.error,
            ),
          );
          _loadOrders();
        } else if (state is OrderCancelError) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.message)));
        }
      },
      builder: (context, state) {
        if (state is OrdersLoading) {
          return const CustomLoading();
        } else if (state is OrdersLoaded) {
          if (state.orders.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshOrders,
              color: AppColors.primary,
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    child: EmptyStateWidget(
                      icon: Icons.receipt_long_outlined,
                      title: AppStrings.noOrders,
                      subtitle: AppStrings.noOrdersSub,
                      actionLabel: 'Refresh',
                      onAction: _refreshOrders,
                    ),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refreshOrders,
            color: AppColors.primary,
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(padding, 16, padding, 100),
              itemCount: state.orders.length,
              itemBuilder: (context, index) {
                return OrderCard(order: state.orders[index]);
              },
            ),
          );
        } else if (state is OrdersError) {
          return ErrorStateWidget(message: state.message, onRetry: _loadOrders);
        }
        return EmptyStateWidget(
          icon: Icons.receipt_long_outlined,
          title: AppStrings.noOrders,
          subtitle: AppStrings.noOrdersSub,
          actionLabel: "Retry",
          onAction: _loadOrders,
        );
      },
    );
  }
}
