import 'dart:async';

import 'package:demo_mobile_shop/data/core/dio/network_exceptions.dart';
import 'package:demo_mobile_shop/di/get_it_bridge.dart';
import 'package:demo_mobile_shop/domain/entities/catalog_result.dart';
import 'package:demo_mobile_shop/domain/entities/price_range.dart';
import 'package:demo_mobile_shop/domain/entities/product.dart';
import 'package:demo_mobile_shop/domain/entities/product_filters.dart';
import 'package:demo_mobile_shop/presentation/catalog/catalog_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../../helpers/test_factories.dart';
import '../../../helpers/test_mocks.dart';

void main() {
  setUpAll(registerTestFallbackValues);

  late MockGetProductsUseCase getProducts;
  late MockGetCategoriesUseCase getCategories;
  late MockFilterProductsUseCase filterProducts;
  late StreamController<bool> networkController;
  late ProviderContainer container;

  setUp(() {
    getProducts = MockGetProductsUseCase();
    getCategories = MockGetCategoriesUseCase();
    filterProducts = MockFilterProductsUseCase();
    networkController = StreamController<bool>.broadcast();

    when(() => getCategories(any())).thenReturn([]);

    container = ProviderContainer(
      overrides: [
        getProductsUseCaseProvider.overrideWithValue(getProducts),
        getCategoriesUseCaseProvider.overrideWithValue(getCategories),
        filterProductsUseCaseProvider.overrideWithValue(filterProducts),
        networkStatusStreamProvider.overrideWith(
          (ref) => networkController.stream,
        ),
      ],
    );

    container.listen(catalogProvider, (_, _) {});
  });

  tearDown(() async {
    container.dispose();
    await networkController.close();
  });

  // ==========================================================================
  // build()
  // ==========================================================================

  group('build', () {
    test('успех → AsyncData с товарами и категориями', () async {
      final products = [
        makeProduct(id: 1, category: 'electronics'),
        makeProduct(id: 2, category: 'jewelery'),
      ];
      when(() => getProducts()).thenAnswer(
        (_) async => CatalogResult.network(products),
      );
      when(() => getCategories(products)).thenReturn(
        ['electronics', 'jewelery'],
      );

      final state = await container.read(catalogProvider.future);

      expect(state.allProducts, products);
      expect(state.filteredProducts, products);
      expect(state.availableCategories, ['electronics', 'jewelery']);
      expect(state.filters, ProductFilters.empty);
      expect(state.isFromCache, isFalse);
    });

    test('офлайн + кеш → isFromCache = true', () async {
      final products = [makeProduct(id: 1)];
      when(() => getProducts()).thenAnswer(
        (_) async => CatalogResult.cache(products),
      );

      final state = await container.read(catalogProvider.future);

      expect(state.isFromCache, isTrue);
      expect(state.allProducts, products);
    });

    test('NoConnectionException → AsyncError', () async {
      when(() => getProducts()).thenThrow(const NoConnectionException());

      await expectLater(
        container.read(catalogProvider.future),
        throwsA(isA<NoConnectionException>()),
      );

      expect(container.read(catalogProvider), isA<AsyncError>());
    });

    test('EmptyResponseException → AsyncError', () async {
      when(() => getProducts()).thenThrow(const EmptyResponseException());

      await expectLater(
        container.read(catalogProvider.future),
        throwsA(isA<EmptyResponseException>()),
      );
    });
  });

  // ==========================================================================
  // applyFilters
  // ==========================================================================

  group('applyFilters', () {
    late List<Product> products;

    setUp(() async {
      products = [
        makeProduct(id: 1, category: 'electronics', price: 10),
        makeProduct(id: 2, category: 'electronics', price: 100),
        makeProduct(id: 3, category: 'jewelery', price: 50),
      ];
      when(() => getProducts()).thenAnswer(
        (_) async => CatalogResult.network(products),
      );
      when(() => getCategories(any())).thenReturn(
        ['electronics', 'jewelery'],
      );
      when(() => filterProducts(any(), any())).thenAnswer((invocation) {
        final input = invocation.positionalArguments[0] as List<Product>;
        final filters = invocation.positionalArguments[1] as ProductFilters;
        return input.where((p) {
          if (filters.categories.isNotEmpty &&
              !filters.categories.contains(p.category)) {
            return false;
          }
          return filters.priceRange.matches(p.price);
        }).toList();
      });
      await container.read(catalogProvider.future);
    });

    test('фильтр по категории обновляет filteredProducts', () async {
      final notifier = container.read(catalogProvider.notifier);
      notifier.applyFilters(
        ProductFilters.empty.copyWith(categories: {'electronics'}),
      );

      final state = container.read(catalogProvider).value!;
      expect(state.filteredProducts.map((p) => p.id), [1, 2]);
      expect(state.allProducts, products,
          reason: 'allProducts не меняется');
    });

    test('фильтр по цене', () async {
      final notifier = container.read(catalogProvider.notifier);
      notifier.applyFilters(
        ProductFilters.empty.copyWith(
          priceRange: const PriceRange(min: 20, max: 60),
        ),
      );

      final state = container.read(catalogProvider).value!;
      expect(state.filteredProducts.map((p) => p.id), [3]);
    });

    test('комбинация фильтров', () async {
      final notifier = container.read(catalogProvider.notifier);
      notifier.applyFilters(
        ProductFilters.empty.copyWith(
          categories: {'electronics'},
          priceRange: const PriceRange(max: 50),
        ),
      );

      final state = container.read(catalogProvider).value!;
      expect(state.filteredProducts.map((p) => p.id), [1]);
    });

    test('сохраняет filters в state', () async {
      final filters = ProductFilters.empty.copyWith(
        categories: {'electronics'},
      );
      container.read(catalogProvider.notifier).applyFilters(filters);

      expect(container.read(catalogProvider).value!.filters, filters);
    });

    test('no-op в состоянии AsyncLoading (state.value == null)', () {
      final freshContainer = ProviderContainer(overrides: [
        getProductsUseCaseProvider.overrideWithValue(getProducts),
        getCategoriesUseCaseProvider.overrideWithValue(getCategories),
        filterProductsUseCaseProvider.overrideWithValue(filterProducts),
        networkStatusStreamProvider.overrideWith(
          (ref) => networkController.stream,
        ),
      ]);
      addTearDown(freshContainer.dispose);
      freshContainer.listen(catalogProvider, (_, _) {});

      when(() => getProducts()).thenAnswer((_) async {
        return Completer<CatalogResult>().future;
      });

      freshContainer
          .read(catalogProvider.notifier)
          .applyFilters(ProductFilters.empty.copyWith(categories: {'x'}));

      verifyNever(() => filterProducts(any(), any()));
    });
  });

  // ==========================================================================
  // resetFilters
  // ==========================================================================

  group('resetFilters', () {
    setUp(() async {
      final products = [
        makeProduct(id: 1, category: 'electronics'),
        makeProduct(id: 2, category: 'jewelery'),
      ];
      when(() => getProducts()).thenAnswer(
        (_) async => CatalogResult.network(products),
      );
      when(() => filterProducts(any(), any())).thenAnswer((invocation) {
        final input = invocation.positionalArguments[0] as List<Product>;
        final filters = invocation.positionalArguments[1] as ProductFilters;
        if (!filters.isActive) return input;
        return input.where((p) {
          if (filters.categories.isNotEmpty &&
              !filters.categories.contains(p.category)) {
            return false;
          }
          return filters.priceRange.matches(p.price);
        }).toList();
      });
      await container.read(catalogProvider.future);
    });

    test('сбрасывает фильтры и возвращает полный список', () async {
      final notifier = container.read(catalogProvider.notifier);

      notifier.applyFilters(
        ProductFilters.empty.copyWith(categories: {'electronics'}),
      );
      expect(
        container.read(catalogProvider).value!.filteredProducts.length,
        1,
      );

      notifier.resetFilters();

      final state = container.read(catalogProvider).value!;
      expect(state.filters, ProductFilters.empty);
      expect(state.filteredProducts.length, 2);
    });
  });

  // ==========================================================================
  // refresh
  // ==========================================================================

  group('refresh', () {
    test('перезапускает build и обновляет данные', () async {
      final first = [makeProduct(id: 1)];
      final second = [makeProduct(id: 2), makeProduct(id: 3)];

      var callCount = 0;
      when(() => getProducts()).thenAnswer((_) async {
        callCount++;
        return CatalogResult.network(callCount == 1 ? first : second);
      });
      when(() => getCategories(any())).thenReturn(['electronics']);

      await container.read(catalogProvider.future);
      expect(container.read(catalogProvider).value!.allProducts, first);

      await container.read(catalogProvider.notifier).refresh();

      expect(callCount, 2);
      expect(container.read(catalogProvider).value!.allProducts, second);
    });
  });

  // ==========================================================================
  // Реакция на восстановление сети
  // ==========================================================================

  group('network status listener', () {
    test('офлайн-кеш + возврат сети → refresh', () async {
      final cached = [makeProduct(id: 1)];
      final fresh = [makeProduct(id: 2)];

      var callCount = 0;
      when(() => getProducts()).thenAnswer((_) async {
        callCount++;
        return callCount == 1
            ? CatalogResult.cache(cached)
            : CatalogResult.network(fresh);
      });
      when(() => getCategories(any())).thenReturn([]);

      await container.read(catalogProvider.future);
      expect(container.read(catalogProvider).value!.isFromCache, isTrue);

      networkController.add(true);
      await Future<void>.delayed(Duration.zero);
      await container.read(catalogProvider.future);

      expect(callCount, 2, reason: 'getProducts вызван повторно');
      expect(container.read(catalogProvider).value!.isFromCache, isFalse);
    });

    test('свежие данные + флап сети → no-op', () async {
      when(() => getProducts()).thenAnswer(
        (_) async => CatalogResult.network([makeProduct()]),
      );
      when(() => getCategories(any())).thenReturn([]);

      await container.read(catalogProvider.future);

      networkController.add(true);
      await Future<void>.delayed(Duration.zero);

      verify(() => getProducts()).called(1);
    });

    test('ошибка + возврат сети → refresh', () async {
      var callCount = 0;
      when(() => getProducts()).thenAnswer((_) async {
        callCount++;
        if (callCount == 1) throw const NoConnectionException();
        return CatalogResult.network([makeProduct()]);
      });
      when(() => getCategories(any())).thenReturn([]);

      await expectLater(
        container.read(catalogProvider.future),
        throwsA(isA<NoConnectionException>()),
      );
      expect(container.read(catalogProvider), isA<AsyncError>());

      networkController.add(true);
      await Future<void>.delayed(Duration.zero);
      await container.read(catalogProvider.future);

      expect(callCount, 2);
      expect(container.read(catalogProvider).value, isNotNull);
    });

    test('переход онлайн → офлайн → онлайн не ломается', () async {
      when(() => getProducts()).thenAnswer(
        (_) async => CatalogResult.network([makeProduct()]),
      );
      when(() => getCategories(any())).thenReturn([]);

      await container.read(catalogProvider.future);

      networkController.add(false);
      await Future<void>.delayed(Duration.zero);

      networkController.add(true);
      await Future<void>.delayed(Duration.zero);

      verify(() => getProducts()).called(1);
    });
  });
}