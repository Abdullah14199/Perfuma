import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/product_entity.dart';
import '../repositories/product_repository.dart';

class GetProductByIdUseCase extends UseCase<ProductEntity, String> {
  final ProductRepository repository;
  GetProductByIdUseCase(this.repository);

  @override
  Future<Either<Failure, ProductEntity>> call(String id) {
    return repository.getProductById(id);
  }
}
