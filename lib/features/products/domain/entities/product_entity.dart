import 'package:equatable/equatable.dart';

class ProductEntity extends Equatable {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final String brand;
  final String volume;
  final bool inStock;
  final double rating;
  final int reviewCount;

  const ProductEntity({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.brand,
    required this.volume,
    required this.inStock,
    this.rating = 0.0,
    this.reviewCount = 0,
  });

  @override
  List<Object> get props => [id, name, price, category, brand];
}
