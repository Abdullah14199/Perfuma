import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_util.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../cart/presentation/bloc/cart_event.dart';
import '../../../cart/presentation/bloc/cart_state.dart';
import '../../../location/presentation/pages/location_picker_page.dart';
import '../../domain/entities/order_entity.dart';
import '../bloc/orders_bloc.dart';
import '../bloc/orders_event.dart';
import '../bloc/orders_state.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const String _adminWhatsapp = '201551213128';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  bool _locationPickedFromMap = false;

  // Snapshot captured at place-order time so the success dialog can use it.
  OrderEntity? _lastOrder;

  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      _nameController.text = authState.user.name;
      _phoneController.text = authState.user.phone ?? '';
      if (authState.user.address != null && authState.user.address!.isNotEmpty) {
        _addressController.text = authState.user.address!;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _openLocationPicker() async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(builder: (_) => const LocationPickerPage()),
    );
    if (result != null && mounted) {
      setState(() {
        _addressController.text = result.address as String;
        _locationPickedFromMap = true;
      });
    }
  }

  void _placeOrder() {
    if (!_formKey.currentState!.validate()) return;

    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return;
    final cartState = context.read<CartBloc>().state;
    if (cartState.isEmpty) return;

    final orderItems = cartState.items.map((item) => OrderItemEntity(
      productId: item.product.id,
      productName: item.product.name,
      productImage: item.product.imageUrl,
      price: item.product.price,
      quantity: item.quantity,
    )).toList();

    final order = OrderEntity(
      id: '',
      userId: authState.user.uid,
      items: orderItems,
      totalAmount: cartState.totalAmount,
      status: OrderStatus.pending,
      deliveryAddress: _addressController.text.trim(),
      customerName: _nameController.text.trim(),
      customerPhone: _phoneController.text.trim(),
      createdAt: DateTime.now(),
    );

    _lastOrder = order;
    context.read<OrdersBloc>().add(PlaceOrder(order: order));
  }

  @override
  Widget build(BuildContext context) {
    final padding = ResponsiveUtil.horizontalPadding(context);

    return BlocListener<OrdersBloc, OrdersState>(
      listener: (context, state) {
        if (state is OrderPlaced) {
          context.read<CartBloc>().add(const ClearCart());
          _showSuccessDialog(context, state.orderId);
        } else if (state is OrderPlacingError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text(AppStrings.checkoutTitle)),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSection(
                  context,
                  title: AppStrings.deliveryInfo,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Name
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: AppStrings.fullName,
                            prefixIcon: Icon(Icons.person_outline, size: 20),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? AppStrings.fieldRequired
                              : null,
                        ),
                        const SizedBox(height: 12),

                        // Phone
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: AppStrings.phone,
                            prefixIcon: Icon(Icons.phone_outlined, size: 20),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? AppStrings.fieldRequired
                              : null,
                        ),
                        const SizedBox(height: 20),

                        // ── Delivery Location ───────────────────────────────
                        Text(
                          'Delivery Location',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 12),

                        // Option 1 — Pick from map
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _openLocationPicker,
                            icon: const Icon(Icons.map_outlined),
                            label: Text(
                              _locationPickedFromMap
                                  ? 'Change Location on Map'
                                  : 'Pick Location on Map',
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(
                                color: _locationPickedFromMap
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: _locationPickedFromMap ? 1.5 : 1,
                              ),
                              foregroundColor: _locationPickedFromMap
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),

                        // Map selected badge
                        if (_locationPickedFromMap) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.check_circle,
                                  color: AppColors.primary, size: 14),
                              const SizedBox(width: 6),
                              Text(
                                'Location pinned from map',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () => setState(() {
                                  _locationPickedFromMap = false;
                                  _addressController.clear();
                                }),
                                child: Text(
                                  'Clear',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.error,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 16),

                        // OR divider
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'OR type it manually',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textHint,
                                    ),
                              ),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Option 2 — Type address
                        TextFormField(
                          controller: _addressController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Full Address',
                            hintText: 'Street, building, floor, apartment...',
                            alignLabelWithHint: true,
                            prefixIcon: const Padding(
                              padding: EdgeInsets.only(bottom: 40),
                              child: Icon(Icons.edit_location_alt_outlined, size: 20),
                            ),
                            suffixIcon: _addressController.text.isNotEmpty
                                ? Padding(
                                    padding: const EdgeInsets.only(bottom: 40),
                                    child: IconButton(
                                      icon: const Icon(Icons.clear, size: 16),
                                      onPressed: () => setState(() {
                                        _addressController.clear();
                                        _locationPickedFromMap = false;
                                      }),
                                    ),
                                  )
                                : null,
                          ),
                          onChanged: (_) => setState(() {
                            _locationPickedFromMap = false;
                          }),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? AppStrings.fieldRequired
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Payment method
                _buildSection(
                  context,
                  title: AppStrings.paymentMethod,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.primary, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.payments_outlined, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.cashOnDelivery,
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                              Text(
                                AppStrings.cashOnDeliveryDesc,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.check_circle, color: AppColors.primary),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                _buildOrderSummarySection(context),
                const SizedBox(height: 24),

                BlocBuilder<OrdersBloc, OrdersState>(
                  builder: (context, state) {
                    final isLoading = state is OrderPlacing;
                    return ElevatedButton(
                      onPressed: isLoading ? null : _placeOrder,
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : Text(AppStrings.placeOrder.toUpperCase()),
                    );
                  },
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context,
      {required String title, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        child,
      ],
    );
  }

  Widget _buildOrderSummarySection(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        return _buildSection(
          context,
          title: AppStrings.orderSummary,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              children: [
                ...state.items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.quantity}x ${item.product.name}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: AppColors.textPrimary),
                            ),
                          ),
                          Text(
                            'LE ${item.totalPrice.toStringAsFixed(0)}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    )),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppStrings.total,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'LE ${state.totalAmount.toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSuccessDialog(BuildContext context, String orderId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                gradient: AppColors.goldGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: AppColors.white, size: 36),
            ),
            const SizedBox(height: 20),
            Text(
              AppStrings.orderPlaced,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.orderPlacedDesc,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            // WhatsApp notify button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _sendWhatsAppNotification(orderId),
                label: const Text('Confirm via WhatsApp'),

              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  context.read<OrdersBloc>().add(const ResetOrderState());
                  Navigator.pop(ctx);
                  context.go('/home');
                },
                child: Text(AppStrings.continueShopping.toUpperCase()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendWhatsAppNotification(String orderId) async {
    final order = _lastOrder;
    if (order == null) return;

    final itemLines = order.items.map((item) {
      return '  • ${item.quantity}x ${item.productName} — LE ${item.totalPrice.toStringAsFixed(0)}';
    }).join('\n');

    final message = '''
🛍️ New Order — Perfuma

Order ID: ${orderId.substring(0, 8).toUpperCase()}
Customer: ${order.customerName}
Phone: ${order.customerPhone}
Address: ${order.deliveryAddress}

Items:
$itemLines

Total: LE ${order.totalAmount.toStringAsFixed(0)}
Payment: Cash on Delivery
''';

    final encoded = Uri.encodeComponent(message.trim());
    // Try native WhatsApp URI first, fall back to wa.me web link
    final uris = [
      Uri.parse('whatsapp://send?phone=$_adminWhatsapp&text=$encoded'),
      Uri.parse('https://wa.me/$_adminWhatsapp?text=$encoded'),
    ];
    for (final uri in uris) {
      try {
        final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (launched) return;
      } catch (_) {}
    }
  }
}
