import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/order_repository.dart';

class CancelOrderUseCase extends UseCase<void, String> {
  final OrderRepository repository;
  CancelOrderUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String orderId) {
    return repository.cancelOrder(orderId);
  }
}
