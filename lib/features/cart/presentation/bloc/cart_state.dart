import 'package:equatable/equatable.dart';
import '../../domain/entities/cart_item_entity.dart';

class CartState extends Equatable {
  final List<CartItemEntity> items;

  const CartState({this.items = const []});

  double get subtotalAmount =>
      items.fold(0, (sum, item) => sum + item.product.price * item.quantity);

  double get totalBottleFee =>
      items.fold(0, (sum, item) => sum + (item.withBottle ? CartItemEntity.bottleFee : 0));

  double get totalAmount => subtotalAmount + totalBottleFee;

  int get totalItems => items.fold(0, (sum, item) => sum + item.quantity);

  bool get isEmpty => items.isEmpty;

  @override
  List<Object> get props => [items];
}
