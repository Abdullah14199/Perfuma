import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_util.dart';
import '../../../../core/utils/delivery_util.dart';
import '../../../../core/services/paymob_service.dart';
import '../../../../injection_container.dart';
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
import 'paymob_payment_page.dart';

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
  final _promoController = TextEditingController();

  bool _locationPickedFromMap = false;

  // Payment method: 'cod' or 'card'
  String _paymentMethod = 'cod';
  bool _payingWithCard = false;

  // ⚠️ TEMPORARY — for testing a real card charge with a small amount.
  // When set, the card is charged this amount (EGP) instead of the order
  // total. SET BACK TO null BEFORE RELEASING THE APP!
  // ignore: unnecessary_nullable_for_final_variable_declarations
  static const double? _paymobTestAmount = null;

  // Promo code state
  String? _appliedPromoCode;
  int _discountPercentage = 0;
  bool _isCheckingPromo = false;
  String? _promoError;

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
    _promoController.dispose();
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

  Future<void> _applyPromoCode() async {
    final code = _promoController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    setState(() {
      _isCheckingPromo = true;
      _promoError = null;
      _appliedPromoCode = null;
      _discountPercentage = 0;
    });

    try {
      final snapshot = await sl<FirebaseFirestore>()
          .collection('promoCodes')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();

      if (!mounted) return;

      if (snapshot.docs.isEmpty) {
        setState(() {
          _isCheckingPromo = false;
          _promoError = 'Invalid promo code';
        });
        return;
      }

      final data = snapshot.docs.first.data();
      final isActive = data['isActive'] as bool? ?? false;

      if (!isActive) {
        setState(() {
          _isCheckingPromo = false;
          _promoError = 'This promo code has expired';
        });
        return;
      }

      final percentage = (data['percentage'] as num?)?.toInt() ?? 0;
      setState(() {
        _isCheckingPromo = false;
        _appliedPromoCode = code;
        _discountPercentage = percentage;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isCheckingPromo = false;
        _promoError = 'Could not verify code. Try again.';
      });
    }
  }

  OrderEntity _buildOrder(AuthAuthenticated authState, String paymentMethod) {
    final cartState = context.read<CartBloc>().state;
    final orderItems = cartState.items.map((item) => OrderItemEntity(
      productId: item.product.id,
      productName: item.product.name,
      productImage: item.product.imageUrl,
      price: item.product.price,
      quantity: item.quantity,
    )).toList();

    final address = _addressController.text.trim();
    return OrderEntity(
      id: '',
      userId: authState.user.uid,
      items: orderItems,
      totalAmount: cartState.totalAmount,
      status: OrderStatus.pending,
      deliveryAddress: address,
      customerName: _nameController.text.trim(),
      customerPhone: _phoneController.text.trim(),
      createdAt: DateTime.now(),
      promoCode: _appliedPromoCode,
      discountPercentage: _discountPercentage,
      deliveryFee: cartState.freeDelivery ? 0 : DeliveryUtil.feeFor(address),
      paymentMethod: paymentMethod,
    );
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;

    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return;
    final cartState = context.read<CartBloc>().state;
    if (cartState.isEmpty) return;

    if (_paymentMethod == 'card') {
      await _payWithCardThenOrder(authState);
      return;
    }

    final order = _buildOrder(authState, 'Cash on Delivery');
    _lastOrder = order;
    context.read<OrdersBloc>().add(PlaceOrder(order: order));
  }

  Future<void> _payWithCardThenOrder(AuthAuthenticated authState) async {
    if (!PaymobService.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Card payment is not configured yet. Please choose Cash on Delivery.'),
        ),
      );
      return;
    }

    setState(() => _payingWithCard = true);
    try {
      final order = _buildOrder(authState, 'Card (Paid via Paymob)');
      final url = await PaymobService().getPaymentUrl(
        amountEgp: _paymobTestAmount ?? order.finalAmount,
        customerName: order.customerName,
        customerPhone: order.customerPhone,
        customerEmail: authState.user.email,
      );
      if (!mounted) return;

      final success = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => PaymobPaymentPage(paymentUrl: url)),
      );
      if (!mounted) return;

      if (success == true) {
        _lastOrder = order;
        context.read<OrdersBloc>().add(PlaceOrder(order: order));
      } else if (success == false) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Payment was not completed. Try again or choose Cash on Delivery.'),
          ),
        );
      }
      // success == null → user closed the page; no message needed
    } on PaymobException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment error. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _payingWithCard = false);
    }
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
          child: Align(
            alignment: Alignment.topCenter,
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
                        Semantics(
                          identifier: 'checkout_name_field',
                          textField: true,
                          child: TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: AppStrings.fullName,
                            prefixIcon: Icon(Icons.person_outline, size: 20),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? AppStrings.fieldRequired
                              : null,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Phone
                        Semantics(
                          identifier: 'checkout_phone_field',
                          textField: true,
                          child: TextFormField(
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
                        Semantics(
                          identifier: 'checkout_address_field',
                          textField: true,
                          child: TextFormField(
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
                  child: Column(
                    children: [
                      _paymentOption(
                        context,
                        value: 'cod',
                        icon: Icons.payments_outlined,
                        title: AppStrings.cashOnDelivery,
                        subtitle: AppStrings.cashOnDeliveryDesc,
                        semanticsId: 'payment_cod_option',
                      ),
                      const SizedBox(height: 10),
                      _paymentOption(
                        context,
                        value: 'card',
                        icon: Icons.credit_card,
                        title: 'Credit / Debit Card',
                        subtitle:
                            'Pay securely with Visa or Mastercard via Paymob',
                        semanticsId: 'payment_card_option',
                        comingSoon: true,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                _buildTesterPolicySection(context),
                const SizedBox(height: 16),
                _buildPromoSection(context),
                const SizedBox(height: 16),
                _buildOrderSummarySection(context),
                const SizedBox(height: 24),

                BlocBuilder<OrdersBloc, OrdersState>(
                  builder: (context, state) {
                    final isLoading = state is OrderPlacing || _payingWithCard;
                    return Semantics(
                      identifier: 'place_order_btn',
                      button: true,
                      child: ElevatedButton(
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
                          : Text(
                              _paymentMethod == 'card'
                                  ? 'PAY & PLACE ORDER'
                                  : AppStrings.placeOrder.toUpperCase(),
                            ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _paymentOption(
    BuildContext context, {
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
    required String semanticsId,
    bool comingSoon = false,
  }) {
    final selected = _paymentMethod == value;
    return Semantics(
      identifier: semanticsId,
      button: true,
      child: GestureDetector(
        onTap: comingSoon
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Card payment is coming soon! 💳'),
                    duration: Duration(seconds: 2),
                  ),
                )
            : () => setState(() => _paymentMethod = value),
        child: Opacity(
          opacity: comingSoon ? 0.6 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: selected ? AppColors.surfaceVariant : AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.divider,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(icon,
                    color:
                        selected ? AppColors.primary : AppColors.textSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                  ),
                            ),
                          ),
                          if (comingSoon) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                gradient: AppColors.goldGradient,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'COMING SOON',
                                style: TextStyle(
                                  color: AppColors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(
                  comingSoon
                      ? Icons.lock_outline
                      : selected
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                  color: selected ? AppColors.primary : AppColors.border,
                  size: comingSoon ? 18 : 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── 5ml tester / refund policy ─────────────────────────────────────────────
  Widget _buildTesterPolicySection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.science_outlined,
                  color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                'Free 5ml Tester & Refund Policy',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.primary,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Your order comes with a FREE 5ml tester of your perfume. '
            'Smell the tester first when the courier arrives:\n'
            '• If you love it and take the bottle — the order cannot be refunded.\n'
            '• If it\'s not for you, hand the bottle back to the courier and you can refund it.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(height: 1.6, color: AppColors.textPrimary),
          ),
        ],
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

  Widget _buildPromoSection(BuildContext context) {
    return _buildSection(
      context,
      title: 'Promo Code',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _promoController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'Enter promo code',
                    prefixIcon: const Icon(Icons.local_offer_outlined, size: 20),
                    suffixIcon: _appliedPromoCode != null
                        ? const Icon(Icons.check_circle,
                            color: AppColors.success, size: 20)
                        : null,
                    errorText: _promoError,
                  ),
                  onChanged: (_) {
                    if (_appliedPromoCode != null || _promoError != null) {
                      setState(() {
                        _appliedPromoCode = null;
                        _discountPercentage = 0;
                        _promoError = null;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _isCheckingPromo ? null : _applyPromoCode,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(80, 56),
                ),
                child: _isCheckingPromo
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.white),
                      )
                    : const Text('Apply'),
              ),
            ],
          ),
          if (_appliedPromoCode != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline,
                      color: AppColors.success, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$_appliedPromoCode · $_discountPercentage% discount applied!',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() {
                      _appliedPromoCode = null;
                      _discountPercentage = 0;
                      _promoController.clear();
                    }),
                    child: Text(
                      'Remove',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOrderSummarySection(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, cartState) {
        final subtotal = cartState.totalAmount;
        final discountAmount = subtotal * _discountPercentage / 100;
        final address = _addressController.text.trim();
        final freeDelivery = cartState.freeDelivery;
        final fee = freeDelivery ? 0.0 : DeliveryUtil.feeFor(address);
        final inCairo = address.isEmpty || DeliveryUtil.isCairo(address);
        final finalAmount = subtotal - discountAmount + fee;
        final bottlesToFree = 4 - cartState.totalBottles;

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
                // Items
                ...cartState.items.map((item) => Padding(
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
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    )),

                const Divider(),

                // Subtotal + discount + delivery rows
                _summaryRow(
                  context,
                  label: 'Subtotal',
                  value: 'LE ${subtotal.toStringAsFixed(0)}',
                ),
                if (_discountPercentage > 0) ...[
                  const SizedBox(height: 6),
                  _summaryRow(
                    context,
                    label: 'Discount ($_discountPercentage%)',
                    value: '- LE ${discountAmount.toStringAsFixed(0)}',
                    valueColor: AppColors.success,
                  ),
                ],
                const SizedBox(height: 6),
                _summaryRow(
                  context,
                  label: freeDelivery
                      ? 'Delivery'
                      : inCairo
                          ? 'Delivery (Cairo)'
                          : 'Delivery (Outside Cairo)',
                  value: freeDelivery
                      ? 'FREE 🎉'
                      : '+ LE ${fee.toStringAsFixed(0)}',
                  valueColor: freeDelivery ? AppColors.success : null,
                ),

                // Free-delivery banner / hint
                const SizedBox(height: 10),
                if (freeDelivery)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      '🎉 You got FREE delivery for ordering more than 3 bottles!',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  )
                else if (cartState.totalBottles >= 2)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.25)),
                    ),
                    child: Text(
                      'Add $bottlesToFree more bottle${bottlesToFree > 1 ? 's' : ''} to get FREE delivery! 🚚',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(),
                ),

                // Final total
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
                      'LE ${finalAmount.toStringAsFixed(0)}',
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

  Widget _summaryRow(BuildContext context,
      {required String label, required String value, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: valueColor ?? AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }

  void _showSuccessDialog(BuildContext context, String orderId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                child:
                    const Icon(Icons.check, color: AppColors.white, size: 36),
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
              const SizedBox(height: 16),

              // Cancellation policy note
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.35)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline,
                        color: AppColors.warning, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Orders cannot be cancelled once confirmed by our team.',
                        style:
                            Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.warning,
                                  fontWeight: FontWeight.w500,
                                ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // WhatsApp button — tapping it opens WhatsApp then navigates to orders
              SizedBox(
                width: double.infinity,
                child: Semantics(
                  identifier: 'whatsapp_btn',
                  button: true,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await _sendWhatsAppNotification(orderId);
                      if (!context.mounted) return;
                      // Navigate to orders while WhatsApp is open.
                      // If the user presses Back from WhatsApp they land on /orders
                      // rather than the splash screen.
                      context.read<OrdersBloc>().add(const ResetOrderState());
                      Navigator.pop(ctx);
                      context.go('/orders');
                    },
                    icon: const Icon(Icons.send, size: 18),
                    label: const Text('Confirm via WhatsApp'),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tap to send your order details to us via WhatsApp.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textHint,
                      fontSize: 11,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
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

    final promoLine = order.discountPercentage > 0
        ? '\nPromo: ${order.promoCode} (${order.discountPercentage}% off  -LE ${order.discountAmount.toStringAsFixed(0)})'
        : '';
    final deliveryZone = DeliveryUtil.isCairo(order.deliveryAddress)
        ? 'Cairo'
        : 'Outside Cairo';
    final deliveryLine = order.deliveryFee == 0
        ? 'Delivery: FREE (more than 3 bottles) 🎉'
        : 'Delivery ($deliveryZone): LE ${order.deliveryFee.toStringAsFixed(0)}';

    final message = '''
🛍️ New Order — Perfuma

Order ID: ${orderId.substring(0, 8).toUpperCase()}
Customer: ${order.customerName}
Phone: ${order.customerPhone}
Address: ${order.deliveryAddress}

Items:
$itemLines

Subtotal: LE ${order.totalAmount.toStringAsFixed(0)}$promoLine
$deliveryLine
Total: LE ${order.finalAmount.toStringAsFixed(0)}
Payment: ${order.paymentMethod}

Note: Order includes a free 5ml tester — refund only possible if the bottle is not taken from the courier.
''';

    final encoded = Uri.encodeComponent(message.trim());
    // Try native WhatsApp URI first, fall back to wa.me web link
    final uris = [
      Uri.parse('whatsapp://send?phone=$_adminWhatsapp&text=$encoded'),
      Uri.parse('https://wa.me/$_adminWhatsapp?text=$encoded'),
    ];
    for (final uri in uris) {
      try {
        final launched = await launchUrl(uri, mode: LaunchMode.externalNonBrowserApplication);
        if (launched) return;
      } catch (_) {}
    }
  }
}
