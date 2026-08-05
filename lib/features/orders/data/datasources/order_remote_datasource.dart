import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/order_entity.dart';
import '../models/order_model.dart';

abstract class OrderRemoteDataSource {
  Future<String> placeOrder(OrderEntity order);
  Future<List<OrderModel>> getUserOrders(String userId);
  Future<void> cancelOrder(String orderId);
}

class OrderRemoteDataSourceImpl implements OrderRemoteDataSource {
  final FirebaseFirestore _firestore;

  OrderRemoteDataSourceImpl({required FirebaseFirestore firestore})
      : _firestore = firestore;

  @override
  Future<String> placeOrder(OrderEntity order) async {
    try {
      final itemsMaps = order.items.map((item) => {
        'productId': item.productId,
        'productName': item.productName,
        'productImage': item.productImage,
        'price': item.price,
        'quantity': item.quantity,
      }).toList();

      final docRef = await _firestore.collection('orders').add({
        'userId': order.userId,
        'items': itemsMaps,
        'totalAmount': order.totalAmount,
        'discountPercentage': order.discountPercentage,
        if (order.promoCode != null) 'promoCode': order.promoCode,
        'deliveryFee': order.deliveryFee,
        'finalAmount': order.finalAmount,
        'status': order.status.name,
        'deliveryAddress': order.deliveryAddress,
        'customerName': order.customerName,
        'customerPhone': order.customerPhone,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return docRef.id;
    } catch (e) {
      throw ServerException(message: e.toString());
    }
  }

  @override
  Future<List<OrderModel>> getUserOrders(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('orders')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw ServerException(message: e.toString());
    }
  }

  @override
  Future<void> cancelOrder(String orderId) async {
    try {
      await _firestore
          .collection('orders')
          .doc(orderId)
          .update({'status': 'cancelled'});
    } catch (e) {
      throw ServerException(message: e.toString());
    }
  }
}
