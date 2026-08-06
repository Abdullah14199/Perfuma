import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/order_entity.dart';

class OrderItemModel extends OrderItemEntity {
  const OrderItemModel({
    required super.productId,
    required super.productName,
    required super.productImage,
    required super.price,
    required super.quantity,
  });

  factory OrderItemModel.fromMap(Map<String, dynamic> map) {
    return OrderItemModel(
      productId: map['productId'] as String? ?? '',
      productName: map['productName'] as String? ?? '',
      productImage: map['productImage'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      quantity: map['quantity'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'productImage': productImage,
      'price': price,
      'quantity': quantity,
    };
  }
}

class OrderModel extends OrderEntity {
  const OrderModel({
    required super.id,
    required super.userId,
    required super.items,
    required super.totalAmount,
    required super.status,
    required super.deliveryAddress,
    required super.customerName,
    required super.customerPhone,
    required super.createdAt,
    super.promoCode,
    super.discountPercentage,
    super.deliveryFee,
    super.paymentMethod,
  });

  factory OrderModel.fromMap(Map<String, dynamic> map, String docId) {
    final statusStr = (map['status'] as String? ?? 'pending').toLowerCase();
    final status = OrderStatus.values.firstWhere(
      (s) => s.name.toLowerCase() == statusStr,
      orElse: () => OrderStatus.pending,
    );
    final itemsList = (map['items'] as List<dynamic>? ?? [])
        .map((i) => OrderItemModel.fromMap(i as Map<String, dynamic>))
        .toList();
    final createdAt = map['createdAt'] is Timestamp
        ? (map['createdAt'] as Timestamp).toDate()
        : DateTime.now();

    return OrderModel(
      id: docId,
      userId: map['userId'] as String? ?? '',
      items: itemsList,
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      status: status,
      deliveryAddress: map['deliveryAddress'] as String? ?? '',
      customerName: map['customerName'] as String? ?? '',
      customerPhone: map['customerPhone'] as String? ?? '',
      createdAt: createdAt,
      promoCode: map['promoCode'] as String?,
      discountPercentage: (map['discountPercentage'] as num?)?.toInt() ?? 0,
      deliveryFee: (map['deliveryFee'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: map['paymentMethod'] as String? ?? 'Cash on Delivery',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'items': items.map((i) => {
        'productId': i.productId,
        'productName': i.productName,
        'productImage': i.productImage,
        'price': i.price,
        'quantity': i.quantity,
      }).toList(),
      'totalAmount': totalAmount,
      'discountPercentage': discountPercentage,
      if (promoCode != null) 'promoCode': promoCode,
      'deliveryFee': deliveryFee,
      'finalAmount': finalAmount,
      'paymentMethod': paymentMethod,
      'status': status.name,
      'deliveryAddress': deliveryAddress,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
