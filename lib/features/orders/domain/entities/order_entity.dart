import 'package:equatable/equatable.dart';

class OrderItemEntity extends Equatable {
  final String productId;
  final String productName;
  final String productImage;
  final double price;
  final int quantity;

  const OrderItemEntity({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.price,
    required this.quantity,
  });

  double get totalPrice => price * quantity;

  @override
  List<Object> get props => [productId, quantity];
}

enum OrderStatus { pending, confirmed, delivered, cancelled }

class OrderEntity extends Equatable {
  final String id;
  final String userId;
  final List<OrderItemEntity> items;
  final double totalAmount;
  final OrderStatus status;
  final String deliveryAddress;
  final String customerName;
  final String customerPhone;
  final DateTime createdAt;
  final String? promoCode;
  final int discountPercentage;
  final double deliveryFee;
  final String paymentMethod; // 'Cash on Delivery' | 'Card (Paid via Paymob)'

  double get discountAmount => totalAmount * discountPercentage / 100;
  double get finalAmount => totalAmount - discountAmount + deliveryFee;

  const OrderEntity({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.deliveryAddress,
    required this.customerName,
    required this.customerPhone,
    required this.createdAt,
    this.promoCode,
    this.discountPercentage = 0,
    this.deliveryFee = 0,
    this.paymentMethod = 'Cash on Delivery',
  });

  String get statusLabel {
    switch (status) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  @override
  List<Object?> get props =>
      [id, userId, status, promoCode, discountPercentage, deliveryFee, paymentMethod];
}
