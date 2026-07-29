import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/order_entity.dart';

abstract class OrderRepository {
  Future<Either<Failure, String>> placeOrder(OrderEntity order);
  Future<Either<Failure, List<OrderEntity>>> getUserOrders(String userId);
  Future<Either<Failure, void>> cancelOrder(String orderId);
}
