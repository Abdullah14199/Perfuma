import 'package:equatable/equatable.dart';
import '../../domain/entities/order_entity.dart';

abstract class OrdersEvent extends Equatable {
  const OrdersEvent();
  @override
  List<Object?> get props => [];
}

class LoadOrders extends OrdersEvent {
  final String userId;
  const LoadOrders({required this.userId});

  @override
  List<Object> get props => [userId];
}

class PlaceOrder extends OrdersEvent {
  final OrderEntity order;
  const PlaceOrder({required this.order});

  @override
  List<Object> get props => [order];
}

class ResetOrderState extends OrdersEvent {
  const ResetOrderState();
}

class CancelOrder extends OrdersEvent {
  final String orderId;
  final String userId;
  const CancelOrder({required this.orderId, required this.userId});

  @override
  List<Object> get props => [orderId, userId];
}
