import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/order_entity.dart';
import '../repositories/order_repository.dart';

class PlaceOrderUseCase extends UseCase<String, OrderEntity> {
  final OrderRepository repository;
  PlaceOrderUseCase(this.repository);

  @override
  Future<Either<Failure, String>> call(OrderEntity order) {
    return repository.placeOrder(order);
  }
}
