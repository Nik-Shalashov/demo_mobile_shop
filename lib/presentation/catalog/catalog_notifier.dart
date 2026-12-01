import 'package:demo_mobile_shop/di/get_it_bridge.dart';
import 'package:demo_mobile_shop/domain/entities/catalog_result.dart';
import 'package:demo_mobile_shop/domain/entities/product_filters.dart';
import 'package:demo_mobile_shop/presentation/catalog/catalog_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'catalog_notifier.g.dart';

@riverpod
class CatalogNotifier extends _$CatalogNotifier {
  @override
  Future<CatalogState> build() async {
    final getProducts = ref.watch(getProductsUseCaseProvider);
    final getCategories = ref.watch(getCategoriesUseCaseProvider);

    ref.listen<AsyncValue<bool>>(networkStatusStreamProvider, (prev, next) {
      final wasOnline = prev?.value ?? false;
      final isOnline = next.value ?? false;

      if (!wasOnline && isOnline) {
        _refreshIfNeeded();
      }
    });

    final CatalogResult result = await getProducts();
    final categories = getCategories(result.products);

    return CatalogState(
      allProducts: result.products,
      filteredProducts: result.products,
      availableCategories: categories,
      filters: ProductFilters.empty,
      isFromCache: result.isFromCache,
    );
  }

  void _refreshIfNeeded() {
    if (!ref.mounted) return;

    final current = state;
    final shouldRefresh =
        (current.value?.isFromCache ?? false) || current.hasError;
    if (!shouldRefresh) return;

    refresh();
  }

  void applyFilters(ProductFilters newFilters) {
    final current = state.value;
    if (current == null) return;

    final filterProducts = ref.read(filterProductsUseCaseProvider);
    final filtered = filterProducts(current.allProducts, newFilters);

    state = AsyncData(
      current.copyWith(
        filters: newFilters,
        filteredProducts: filtered,
      ),
    );
  }

  void resetFilters() {
    applyFilters(ProductFilters.empty);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}