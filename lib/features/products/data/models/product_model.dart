import '../../domain/entities/product_entity.dart';

class ProductModel extends ProductEntity {
  const ProductModel({
    required super.id,
    required super.name,
    required super.description,
    required super.price,
    required super.imageUrl,
    required super.category,
    required super.brand,
    required super.volume,
    required super.inStock,
    super.rating,
    super.reviewCount,
    super.gender,
    super.season,
  });

  factory ProductModel.fromMap(Map<String, dynamic> map, String docId) {
    return ProductModel(
      id: docId,
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      imageUrl: map['imageUrl'] as String? ?? '',
      category: map['category'] as String? ?? '',
      brand: map['brand'] as String? ?? '',
      volume: map['volume'] as String? ?? '',
      inStock: map['inStock'] as bool? ?? true,
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: map['reviewCount'] as int? ?? 0,
      gender: map['gender'] as String? ?? 'Unisex',
      season: map['season'] as String? ?? 'All Seasons',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'category': category,
      'brand': brand,
      'volume': volume,
      'inStock': inStock,
      'rating': rating,
      'reviewCount': reviewCount,
      'gender': gender,
      'season': season,
    };
  }
}
