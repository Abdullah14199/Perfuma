import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class UpdateProfileUseCase extends UseCase<UserEntity, UpdateProfileParams> {
  final AuthRepository repository;
  UpdateProfileUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(UpdateProfileParams params) {
    return repository.updateProfile(
      uid: params.uid,
      name: params.name,
      phone: params.phone,
      address: params.address,
    );
  }
}

class UpdateProfileParams extends Equatable {
  final String uid;
  final String name;
  final String? phone;
  final String? address;

  const UpdateProfileParams({
    required this.uid,
    required this.name,
    this.phone,
    this.address,
  });

  @override
  List<Object?> get props => [uid, name, phone, address];
}
