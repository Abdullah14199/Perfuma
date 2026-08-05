import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/product_entity.dart';
import '../../domain/usecases/get_product_by_id_usecase.dart';
import '../../domain/usecases/get_products_usecase.dart';
import 'products_event.dart';
import 'products_state.dart';

class ProductsBloc extends Bloc<ProductsEvent, ProductsState> {
  final GetProductsUseCase getProductsUseCase;
  final GetProductByIdUseCase getProductByIdUseCase;

  ProductsBloc({
    required this.getProductsUseCase,
    required this.getProductByIdUseCase,
  }) : super(const ProductsInitial()) {
    on<LoadProducts>(_onLoadProducts);
    on<FilterByCategory>(_onFilterByCategory);
    on<FilterByGender>(_onFilterByGender);
    on<SearchProducts>(_onSearchProducts);
    on<LoadProductById>(_onLoadProductById);
  }

  Future<void> _onLoadProducts(
    LoadProducts event,
    Emitter<ProductsState> emit,
  ) async {
    emit(const ProductsLoading());
    final result = await getProductsUseCase(
      GetProductsParams(category: event.category),
    );
    result.fold(
      (failure) => emit(ProductsError(message: failure.message)),
      (products) => emit(ProductsLoaded(
        products: products,
        filteredProducts: products,
        selectedCategory: event.category,
      )),
    );
  }

  Future<void> _onFilterByCategory(
    FilterByCategory event,
    Emitter<ProductsState> emit,
  ) async {
    final current = state;
    if (current is ProductsLoaded) {
      emit(ProductsLoaded(
        products: current.products,
        filteredProducts: _applyFilters(
          current.products,
          category: event.category,
          gender: current.selectedGender,
        ),
        selectedCategory: event.category,
        selectedGender: current.selectedGender,
        searchQuery: null,
      ));
    } else {
      add(LoadProducts(category: event.category));
    }
  }

  Future<void> _onFilterByGender(
    FilterByGender event,
    Emitter<ProductsState> emit,
  ) async {
    final current = state;
    if (current is ProductsLoaded) {
      emit(ProductsLoaded(
        products: current.products,
        filteredProducts: _applyFilters(
          current.products,
          category: current.selectedCategory,
          gender: event.gender,
        ),
        selectedCategory: current.selectedCategory,
        selectedGender: event.gender,
        searchQuery: null,
      ));
    }
  }

  Future<void> _onSearchProducts(
    SearchProducts event,
    Emitter<ProductsState> emit,
  ) async {
    final current = state;
    if (current is ProductsLoaded) {
      emit(ProductsLoaded(
        products: current.products,
        filteredProducts: _applyFilters(
          current.products,
          category: current.selectedCategory,
          gender: current.selectedGender,
          query: event.query,
        ),
        selectedCategory: current.selectedCategory,
        selectedGender: current.selectedGender,
        searchQuery: event.query,
      ));
    }
  }

  Future<void> _onLoadProductById(
    LoadProductById event,
    Emitter<ProductsState> emit,
  ) async {
    emit(const ProductDetailLoading());
    final result = await getProductByIdUseCase(event.id);
    result.fold(
      (failure) => emit(ProductDetailError(message: failure.message)),
      (product) => emit(ProductDetailLoaded(product: product)),
    );
  }

  List<ProductEntity> _applyFilters(
    List<ProductEntity> products, {
    String? category,
    String? gender,
    String? query,
  }) {
    var result = products;
    if (category != null && category.isNotEmpty) {
      result = result.where((p) => p.category == category).toList();
    }
    if (gender != null && gender.isNotEmpty) {
      result = result.where((p) {
        // Unisex filter → exact match only
        if (gender == 'Unisex') return p.gender == 'Unisex';
        // Women / Men → include products marked for that gender + Unisex
        return p.gender == gender || p.gender == 'Unisex';
      }).toList();
    }
    if (query != null && query.isNotEmpty) {
      final q = query.toLowerCase();
      result = result
          .where((p) =>
              p.name.toLowerCase().contains(q) ||
              p.brand.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q))
          .toList();
    }
    return result;
  }
}
