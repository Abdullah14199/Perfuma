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
  final String gender;   // 'Women' | 'Men' | 'Unisex'
  final String season;   // 'Summer' | 'Winter' | 'Spring' | 'Autumn' | 'All Seasons'
  final String strength; // 'Strong' | 'Moderate' | 'Light'
  final String bestTime; // 'Morning' | 'Night' | 'Party' | 'Anytime'
  final String longevity; // hours range, e.g. '6-8' (empty = derive from strength)
  final List<String> topNotes;
  final List<String> middleNotes;
  final List<String> baseNotes;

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
    this.gender = 'Unisex',
    this.season = 'All Seasons',
    this.strength = 'Moderate',
    this.bestTime = 'Anytime',
    this.longevity = '',
    this.topNotes = const [],
    this.middleNotes = const [],
    this.baseNotes = const [],
  });

  /// Hours range the perfume lasts on skin, e.g. '6-8'. Falls back to an
  /// estimate from [strength] when no explicit value is stored.
  String get longevityRange {
    if (longevity.isNotEmpty) return longevity;
    switch (strength.toLowerCase()) {
      case 'strong':
        return '8-12';
      case 'light':
        return '3-5';
      default:
        return '5-8';
    }
  }

  @override
  List<Object> get props => [id, name, price, category, brand, gender, season];
}
