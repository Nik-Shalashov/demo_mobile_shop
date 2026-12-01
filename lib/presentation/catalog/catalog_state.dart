import 'package:demo_mobile_shop/domain/entities/product.dart';
import 'package:demo_mobile_shop/domain/entities/product_filters.dart';

class CatalogState {
  final List<Product> allProducts;

  final List<Product> filteredProducts;

  final List<String> availableCategories;

  final ProductFilters filters;

  final bool isFromCache;

  const CatalogState({
    required this.allProducts,
    required this.filteredProducts,
    required this.availableCategories,
    required this.filters,
    required this.isFromCache,
  });

  CatalogState.initial()
    : allProducts = const [],
      filteredProducts = const [],
      availableCategories = const [],
      filters = ProductFilters.empty,
      isFromCache = false;

  CatalogState copyWith({
    List<Product>? allProducts,
    List<Product>? filteredProducts,
    List<String>? availableCategories,
    ProductFilters? filters,
    bool? isFromCache,
  }) {
    return CatalogState(
      allProducts: allProducts ?? this.allProducts,
      filteredProducts: filteredProducts ?? this.filteredProducts,
      availableCategories: availableCategories ?? this.availableCategories,
      filters: filters ?? this.filters,
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }

  double get minPrice {
    if (allProducts.isEmpty) return 0;
    return allProducts.map((p) => p.price).reduce((a, b) => a < b ? a : b);
  }

  double get maxPrice {
    if (allProducts.isEmpty) return 1000;
    return allProducts.map((p) => p.price).reduce((a, b) => a > b ? a : b);
  }

  bool get isEmpty => filteredProducts.isEmpty;
}
