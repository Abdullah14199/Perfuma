import 'package:equatable/equatable.dart';

abstract class ProductsEvent extends Equatable {
  const ProductsEvent();
  @override
  List<Object?> get props => [];
}

class LoadProducts extends ProductsEvent {
  final String? category;
  const LoadProducts({this.category});

  @override
  List<Object?> get props => [category];
}

class FilterByCategory extends ProductsEvent {
  final String? category;
  const FilterByCategory({this.category});

  @override
  List<Object?> get props => [category];
}

class SearchProducts extends ProductsEvent {
  final String query;
  const SearchProducts({required this.query});

  @override
  List<Object> get props => [query];
}

class FilterByGender extends ProductsEvent {
  final String? gender;
  const FilterByGender({this.gender});

  @override
  List<Object?> get props => [gender];
}

class FilterByOccasion extends ProductsEvent {
  final String? occasion; // matches ProductEntity.bestTime
  const FilterByOccasion({this.occasion});

  @override
  List<Object?> get props => [occasion];
}

class LoadProductById extends ProductsEvent {
  final String id;
  const LoadProductById({required this.id});

  @override
  List<Object> get props => [id];
}
