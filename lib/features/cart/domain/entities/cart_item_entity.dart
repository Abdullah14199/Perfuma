import 'package:equatable/equatable.dart';
import '../../../products/domain/entities/product_entity.dart';

class CartItemEntity extends Equatable {
  final ProductEntity product;
  final int quantity;
  final bool withBottle;

  static const double bottleFee = 120.0;

  const CartItemEntity({
    required this.product,
    required this.quantity,
    this.withBottle = false,
  });

  double get totalPrice =>
      product.price * quantity + (withBottle ? bottleFee : 0);

  CartItemEntity copyWith({
    ProductEntity? product,
    int? quantity,
    bool? withBottle,
  }) {
    return CartItemEntity(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      withBottle: withBottle ?? this.withBottle,
    );
  }

  @override
  List<Object> get props => [product.id, quantity, withBottle];
}
