import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_util.dart';
import '../../../../core/widgets/custom_loading.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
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
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      context.read<OrdersBloc>().add(LoadOrders(userId: authState.user.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = ResponsiveUtil.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.myOrders),
        automaticallyImplyLeading: false,
      ),
      body: BlocConsumer<OrdersBloc, OrdersState>(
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
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          if (state is OrdersLoading) {
            return const CustomLoading();
          } else if (state is OrdersLoaded) {
            if (state.orders.isEmpty) {
              return const EmptyStateWidget(
                icon: Icons.receipt_long_outlined,
                title: AppStrings.noOrders,
                subtitle: AppStrings.noOrdersSub,
              );
            }
            return RefreshIndicator(
              onRefresh: () async => _loadOrders(),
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
            return ErrorStateWidget(
              message: state.message,
              onRetry: _loadOrders,
            );
          }
          return const EmptyStateWidget(
            icon: Icons.receipt_long_outlined,
            title: AppStrings.noOrders,
            subtitle: AppStrings.noOrdersSub,
          );
        },
      ),
    );
  }
}
