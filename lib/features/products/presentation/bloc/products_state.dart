import 'package:equatable/equatable.dart';
import '../../domain/entities/product_entity.dart';

abstract class ProductsState extends Equatable {
  const ProductsState();
  @override
  List<Object?> get props => [];
}

class ProductsInitial extends ProductsState {
  const ProductsInitial();
}

class ProductsLoading extends ProductsState {
  const ProductsLoading();
}

class ProductsLoaded extends ProductsState {
  final List<ProductEntity> products;
  final List<ProductEntity> filteredProducts;
  final String? selectedCategory;
  final String? selectedGender;
  final String? selectedOccasion;
  final String? searchQuery;

  const ProductsLoaded({
    required this.products,
    required this.filteredProducts,
    this.selectedCategory,
    this.selectedGender,
    this.selectedOccasion,
    this.searchQuery,
  });

  @override
  List<Object?> get props => [
        products,
        filteredProducts,
        selectedCategory,
        selectedGender,
        selectedOccasion,
        searchQuery,
      ];
}

class ProductsError extends ProductsState {
  final String message;
  const ProductsError({required this.message});

  @override
  List<Object> get props => [message];
}

class ProductDetailLoading extends ProductsState {
  const ProductDetailLoading();
}

class ProductDetailLoaded extends ProductsState {
  final ProductEntity product;
  const ProductDetailLoaded({required this.product});

  @override
  List<Object> get props => [product];
}

class ProductDetailError extends ProductsState {
  final String message;
  const ProductDetailError({required this.message});

  @override
  List<Object> get props => [message];
}
