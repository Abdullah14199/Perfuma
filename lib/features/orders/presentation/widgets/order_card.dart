import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/delivery_util.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../domain/entities/order_entity.dart';
import '../bloc/orders_bloc.dart';
import '../bloc/orders_event.dart';

class OrderCard extends StatelessWidget {
  final OrderEntity order;

  const OrderCard({super.key, required this.order});

  // Cairo delivery: pending=5d, confirmed=3d  |  Outside Cairo: +2 days
  static const int _cairoPendingDays = 5;
  static const int _cairoConfirmedDays = 3;
  static const int _outsidePendingDays = 7;
  static const int _outsideConfirmedDays = 5;

  _DeliveryInfo _getDeliveryInfo() {
    final inCairo = DeliveryUtil.isCairo(order.deliveryAddress);
    final pendingDays   = inCairo ? _cairoPendingDays   : _outsidePendingDays;
    final confirmedDays = inCairo ? _cairoConfirmedDays : _outsideConfirmedDays;
    final locationNote  = inCairo ? '' : ' (+2 days outside Cairo)';
    final now = DateTime.now();
    switch (order.status) {
      case OrderStatus.cancelled:
        return _DeliveryInfo(
          label: 'Order cancelled',
          icon: Icons.cancel_outlined,
          color: AppColors.error,
          showProgress: false,
        );

      case OrderStatus.delivered:
        return _DeliveryInfo(
          label: 'Delivered on ${DateFormat('MMM d').format(order.createdAt.add(Duration(days: confirmedDays)))}',
          icon: Icons.check_circle_outline,
          color: AppColors.success,
          showProgress: false,
        );

      case OrderStatus.pending: {
        final estimatedDate = order.createdAt.add(Duration(days: pendingDays));
        final daysLeft = estimatedDate.difference(now).inDays;
        if (daysLeft <= 0) {
          return _DeliveryInfo(
            label: 'Expected today or tomorrow',
            sublabel: inCairo ? null : 'Delivery outside Cairo',
            icon: Icons.local_shipping_outlined,
            color: AppColors.primary,
            daysLeft: 1,
            totalDays: pendingDays,
            showProgress: true,
          );
        }
        return _DeliveryInfo(
          label: 'Estimated delivery in $daysLeft day${daysLeft == 1 ? '' : 's'}',
          sublabel: 'By ${DateFormat('EEE, MMM d').format(estimatedDate)}$locationNote',
          icon: Icons.local_shipping_outlined,
          color: AppColors.warning,
          daysLeft: daysLeft,
          totalDays: pendingDays,
          showProgress: true,
        );
      }

      case OrderStatus.confirmed: {
        final estimatedDate = order.createdAt.add(Duration(days: confirmedDays));
        final daysLeft = estimatedDate.difference(now).inDays;
        if (daysLeft <= 0) {
          return _DeliveryInfo(
            label: 'Out for delivery today!',
            sublabel: inCairo ? null : 'Delivery outside Cairo',
            icon: Icons.local_shipping_outlined,
            color: AppColors.success,
            daysLeft: 0,
            totalDays: confirmedDays,
            showProgress: true,
          );
        }
        return _DeliveryInfo(
          label: 'Arrives in $daysLeft day${daysLeft == 1 ? '' : 's'}',
          sublabel: 'Expected ${DateFormat('EEE, MMM d').format(estimatedDate)}$locationNote',
          icon: Icons.local_shipping_outlined,
          color: AppColors.primary,
          daysLeft: daysLeft,
          totalDays: confirmedDays,
          showProgress: true,
        );
      }
    }
  }

  void _confirmCancel(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Order?'),
        content: const Text(
          'Are you sure you want to cancel this order? This action cannot be undone.',
        ),
        actions: [
          Align(
            alignment: Alignment.topLeft,
            child: TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('No , Keep Order'),
            ),
          ),
          Align(
            alignment: Alignment.topLeft,
            child: TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                final authState = context.read<AuthBloc>().state;
                final userId = authState is AuthAuthenticated
                    ? authState.user.uid
                    : '';
                context.read<OrdersBloc>().add(
                  CancelOrder(orderId: order.id, userId: userId),
                );
              },
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Yes , Cancel Order'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final deliveryInfo = _getDeliveryInfo();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Order #${order.id.substring(0, 8).toUpperCase()}',
                    style: textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                _StatusBadge(status: order.status),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(
              'Placed on ${DateFormat('MMM d, yyyy').format(order.createdAt)}',
              style: textTheme.bodySmall,
            ),
          ),

          // Delivery estimate banner
          if (order.status != OrderStatus.cancelled) ...[
            const SizedBox(height: 12),
            _DeliveryBanner(info: deliveryInfo),
          ],

          // Items
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                ...order.items.take(2).map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.quantity}x ${item.productName}',
                          style: textTheme.bodyMedium?.copyWith(color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        'LE ${item.totalPrice.toStringAsFixed(0)}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                )),
                if (order.items.length > 2)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '+${order.items.length - 2} more items',
                      style: textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),

          const Divider(height: 24, indent: 16, endIndent: 16),

          // Footer
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${order.items.length} ${order.items.length == 1 ? 'item' : 'items'}',
                      style: textTheme.bodySmall,
                    ),
                    Text(
                      'Total: LE ${order.totalAmount.toStringAsFixed(0)}',
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textHint),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        order.deliveryAddress,
                        style: textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (order.status == OrderStatus.pending) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmCancel(context),
                      icon: const Icon(Icons.cancel_outlined, size: 16),
                      label: const Text('Cancel Order'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ] else if (order.status == OrderStatus.confirmed) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock_outline,
                            size: 14, color: AppColors.textHint),
                        const SizedBox(width: 6),
                        Text(
                          'Cannot cancel — order is confirmed',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textHint,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryInfo {
  final String label;
  final String? sublabel;
  final IconData icon;
  final Color color;
  final int daysLeft;
  final int totalDays;
  final bool showProgress;

  const _DeliveryInfo({
    required this.label,
    this.sublabel,
    required this.icon,
    required this.color,
    this.daysLeft = 0,
    this.totalDays = 1,
    required this.showProgress,
  });
}

class _DeliveryBanner extends StatelessWidget {
  final _DeliveryInfo info;
  const _DeliveryBanner({required this.info});

  @override
  Widget build(BuildContext context) {
    final progress = info.showProgress && info.totalDays > 0
        ? 1.0 - (info.daysLeft / info.totalDays).clamp(0.0, 1.0)
        : 1.0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: info.color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: info.color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(info.icon, size: 18, color: info.color),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: info.color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (info.sublabel != null)
                      Text(
                        info.sublabel!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: info.color.withValues(alpha: 0.8),
                        ),
                      ),
                  ],
                ),
              ),
              if (info.showProgress && info.daysLeft > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: info.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${info.daysLeft}d left',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: info.color,
                    ),
                  ),
                ),
            ],
          ),
          if (info.showProgress) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: info.color.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation<Color>(info.color),
                minHeight: 5,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order placed',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: info.color.withValues(alpha: 0.7),
                    fontSize: 10,
                  ),
                ),
                Text(
                  'Delivered',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: info.color.withValues(alpha: 0.7),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final OrderStatus status;
  const _StatusBadge({required this.status});

  Color get _color {
    switch (status) {
      case OrderStatus.pending:
        return AppColors.warning;
      case OrderStatus.confirmed:
        return AppColors.primary;
      case OrderStatus.delivered:
        return AppColors.success;
      case OrderStatus.cancelled:
        return AppColors.error;
    }
  }

  String get _label {
    switch (status) {
      case OrderStatus.pending:   return 'Pending';
      case OrderStatus.confirmed: return 'Confirmed';
      case OrderStatus.delivered: return 'Delivered';
      case OrderStatus.cancelled: return 'Cancelled';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: _color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
