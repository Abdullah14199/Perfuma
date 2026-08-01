import 'package:equatable/equatable.dart';
import '../../domain/entities/user_entity.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthSignInRequested extends AuthEvent {
  final String email;
  final String password;
  const AuthSignInRequested({required this.email, required this.password});

  @override
  List<Object> get props => [email, password];
}

class AuthSignUpRequested extends AuthEvent {
  final String name;
  final String email;
  final String password;
  final String? phone;

  const AuthSignUpRequested({
    required this.name,
    required this.email,
    required this.password,
    this.phone,
  });

  @override
  List<Object?> get props => [name, email, password, phone];
}

class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

class AuthContinueAsGuest extends AuthEvent {
  const AuthContinueAsGuest();
}

class AuthReturnToSignIn extends AuthEvent {
  const AuthReturnToSignIn();
}

class AuthReturnToRegister extends AuthEvent {
  const AuthReturnToRegister();
}

class AuthProfileUpdated extends AuthEvent {
  final UserEntity user;
  const AuthProfileUpdated({required this.user});
  @override
  List<Object> get props => [user];
}
