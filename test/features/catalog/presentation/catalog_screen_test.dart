import 'dart:async';
import 'dart:io';
import 'package:demo_mobile_shop/data/core/dio/network_exceptions.dart';
import 'package:demo_mobile_shop/di/get_it_bridge.dart';
import 'package:demo_mobile_shop/domain/entities/cart.dart';
import 'package:demo_mobile_shop/domain/entities/catalog_result.dart';
import 'package:demo_mobile_shop/domain/entities/product.dart';
import 'package:demo_mobile_shop/presentation/catalog/catalog_screen.dart';
import 'package:demo_mobile_shop/presentation/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/http_mock.dart';
import '../../../helpers/test_factories.dart';
import '../../../helpers/test_mocks.dart';

void main() {
  setUpAll(registerTestFallbackValues);

  setUp(() {
    HttpOverrides.global = TestHttpOverrides();
  });

  tearDown(() {
    HttpOverrides.global = null;
  });

  late MockGetProductsUseCase getProducts;
  late MockGetCategoriesUseCase getCategories;
  late MockFilterProductsUseCase filterProducts;
  late MockGetCartUseCase getCart;
  late MockAddToCartUseCase addToCart;
  late MockRemoveFromCartUseCase removeFromCart;
  late MockUpdateCartItemQuantityUseCase updateQuantity;
  late MockClearCartUseCase clearCart;

  setUp(() {
    getProducts = MockGetProductsUseCase();
    getCategories = MockGetCategoriesUseCase();
    filterProducts = MockFilterProductsUseCase();
    getCart = MockGetCartUseCase();
    addToCart = MockAddToCartUseCase();
    removeFromCart = MockRemoveFromCartUseCase();
    updateQuantity = MockUpdateCartItemQuantityUseCase();
    clearCart = MockClearCartUseCase();

    when(() => getCart()).thenAnswer((_) async => Cart.empty);
    when(() => getCategories(any())).thenReturn([]);
    when(() => filterProducts(any(), any())).thenAnswer((invocation) {
      final input = invocation.positionalArguments[0] as List<Product>;
      return input;
    });
  });

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        getProductsUseCaseProvider.overrideWithValue(getProducts),
        getCategoriesUseCaseProvider.overrideWithValue(getCategories),
        filterProductsUseCaseProvider.overrideWithValue(filterProducts),
        networkStatusStreamProvider.overrideWith(
          (ref) => const Stream<bool>.empty(),
        ),
        getCartUseCaseProvider.overrideWithValue(getCart),
        addToCartUseCaseProvider.overrideWithValue(addToCart),
        removeFromCartUseCaseProvider.overrideWithValue(removeFromCart),
        updateCartItemQuantityUseCaseProvider.overrideWithValue(updateQuantity),
        clearCartUseCaseProvider.overrideWithValue(clearCart),
      ],
      child: const MaterialApp(home: CatalogScreen()),
    );
  }

  // ==========================================================================
  // Loading
  // ==========================================================================

  group('Loading', () {
    testWidgets('показывает индикатор и текст загрузки', (tester) async {
      when(
        () => getProducts(),
      ).thenAnswer((_) => Completer<CatalogResult>().future);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Загрузка каталога...'), findsOneWidget);
      expect(find.byType(ProductCard), findsNothing);
    });

    testWidgets('AppBar с заголовком «Каталог» и CartIconButton', (
      tester,
    ) async {
      when(
        () => getProducts(),
      ).thenAnswer((_) => Completer<CatalogResult>().future);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('Каталог'), findsOneWidget);
      expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
    });
  });

  // ==========================================================================
  // Error
  // ==========================================================================

  group('Error', () {
    testWidgets('NoConnectionException → «Нет соединения» + иконка wifi_off', (
      tester,
    ) async {
      when(() => getProducts()).thenThrow(const NoConnectionException());

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Нет соединения'), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off), findsOneWidget);
      expect(find.text('Повторить'), findsOneWidget);
      expect(find.byType(ProductCard), findsNothing);
    });

    testWidgets('TimeoutException → «Сервер не отвечает»', (tester) async {
      when(() => getProducts()).thenThrow(const TimeoutException());

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Сервер не отвечает'), findsOneWidget);
      expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
    });

    testWidgets('ServerApiException(500) → «Ошибка сервера (500)»', (
      tester,
    ) async {
      when(
        () => getProducts(),
      ).thenThrow(const ServerApiException(httpCode: 500));

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Ошибка сервера (500)'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('ClientApiException(404) → «Ошибка запроса (404)»', (
      tester,
    ) async {
      when(
        () => getProducts(),
      ).thenThrow(const ClientApiException(httpCode: 404));

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Ошибка запроса (404)'), findsOneWidget);
    });

    testWidgets('EmptyResponseException → «Пустой каталог»', (tester) async {
      when(() => getProducts()).thenThrow(const EmptyResponseException());

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Пустой каталог'), findsOneWidget);
    });

    testWidgets('кнопка «Повторить» вызывает refresh', (tester) async {
      when(() => getProducts()).thenThrow(const NoConnectionException());

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      verify(() => getProducts()).called(1);

      // После нажатия «Повторить» — повторный вызов getProducts.
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();

      verify(() => getProducts()).called(2);
    });
  });

  // ==========================================================================
  // Success
  // ==========================================================================

  group('Success', () {
    late List<Product> products;

    setUp(() {
      products = [
        makeProduct(id: 1, price: 100, category: 'electronics'),
        makeProduct(id: 2, price: 200, category: 'jewelery'),
      ];
      when(
        () => getProducts(),
      ).thenAnswer((_) async => CatalogResult.network(products));
      when(
        () => getCategories(products),
      ).thenReturn(['electronics', 'jewelery']);
    });

    testWidgets('показывает карточки товаров', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(ProductCard), findsNWidgets(2));
      expect(find.text('Product 1'), findsOneWidget);
      expect(find.text('Product 2'), findsOneWidget);
    });

    testWidgets('показывает категории в фильтрах', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.widgetWithText(FilterChip, 'electronics'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'jewelery'), findsOneWidget);
    });

    testWidgets('показывает цены товаров', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('\$100.00'), findsOneWidget);
      expect(find.text('\$200.00'), findsOneWidget);
    });

    testWidgets('нет offline-плашки для network-результата', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.textContaining('Нет соединения. Показаны'), findsNothing);
    });

    testWidgets('нет error-экрана', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Повторить'), findsNothing);
    });
  });

  // ==========================================================================
  // Empty (каталог пуст)
  // ==========================================================================

  group('Empty', () {
    testWidgets('пустой каталог → «Каталог пуст» + «Обновить»', (tester) async {
      when(
        () => getProducts(),
      ).thenAnswer((_) async => CatalogResult.network([]));

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Каталог пуст'), findsOneWidget);
      expect(find.text('Обновить'), findsOneWidget);
      expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
      expect(find.byType(ProductCard), findsNothing);
    });
  });

  // ==========================================================================
  // Offline
  // ==========================================================================

  group('Offline (isFromCache = true)', () {
    testWidgets(
      'показывает плашку «Нет соединения. Показны сохранённые товары»',
      (tester) async {
        final products = [makeProduct(id: 1, category: 'electronics')];
        when(
          () => getProducts(),
        ).thenAnswer((_) async => CatalogResult.cache(products));
        when(() => getCategories(any())).thenReturn(['electronics']);

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Нет соединения. Показны сохранённые товары'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
        expect(find.byType(ProductCard), findsOneWidget);
      },
    );
  });
}
