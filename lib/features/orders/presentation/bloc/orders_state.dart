import 'package:equatable/equatable.dart';
import '../../domain/entities/order_entity.dart';

abstract class OrdersState extends Equatable {
  const OrdersState();
  @override
  List<Object?> get props => [];
}

class OrdersInitial extends OrdersState {
  const OrdersInitial();
}

class OrdersLoading extends OrdersState {
  const OrdersLoading();
}

class OrdersLoaded extends OrdersState {
  final List<OrderEntity> orders;
  const OrdersLoaded({required this.orders});

  @override
  List<Object> get props => [orders];
}

class OrdersError extends OrdersState {
  final String message;
  const OrdersError({required this.message});

  @override
  List<Object> get props => [message];
}

class OrderPlacing extends OrdersState {
  const OrderPlacing();
}

class OrderPlaced extends OrdersState {
  final String orderId;
  const OrderPlaced({required this.orderId});

  @override
  List<Object> get props => [orderId];
}

class OrderPlacingError extends OrdersState {
  final String message;
  const OrderPlacingError({required this.message});

  @override
  List<Object> get props => [message];
}

class OrderCancelled extends OrdersState {
  final String orderId;
  const OrderCancelled({required this.orderId});

  @override
  List<Object> get props => [orderId];
}

class OrderCancelError extends OrdersState {
  final String message;
  const OrderCancelError({required this.message});

  @override
  List<Object> get props => [message];
}
