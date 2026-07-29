import 'package:flutter_bloc/flutter_bloc.dart';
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
      final filtered = event.category == null || event.category!.isEmpty
          ? current.products
          : current.products.where((p) => p.category == event.category).toList();
      emit(ProductsLoaded(
        products: current.products,
        filteredProducts: filtered,
        selectedCategory: event.category,
        searchQuery: null,
      ));
    } else {
      add(LoadProducts(category: event.category));
    }
  }

  Future<void> _onSearchProducts(
    SearchProducts event,
    Emitter<ProductsState> emit,
  ) async {
    final current = state;
    if (current is ProductsLoaded) {
      final query = event.query.toLowerCase();
      final filtered = query.isEmpty
          ? (current.selectedCategory == null
              ? current.products
              : current.products.where((p) => p.category == current.selectedCategory).toList())
          : current.products
              .where((p) =>
                  p.name.toLowerCase().contains(query) ||
                  p.brand.toLowerCase().contains(query) ||
                  p.category.toLowerCase().contains(query))
              .toList();
      emit(ProductsLoaded(
        products: current.products,
        filteredProducts: filtered,
        selectedCategory: current.selectedCategory,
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
}
