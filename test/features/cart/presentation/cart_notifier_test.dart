import 'package:demo_mobile_shop/di/get_it_bridge.dart';
import 'package:demo_mobile_shop/domain/entities/cart.dart';
import 'package:demo_mobile_shop/presentation/cart/cart_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../../helpers/test_factories.dart';
import '../../../helpers/test_mocks.dart';

void main() {
  setUpAll(registerTestFallbackValues);

  late MockGetCartUseCase getCart;
  late MockAddToCartUseCase addToCart;
  late MockRemoveFromCartUseCase removeFromCart;
  late MockUpdateCartItemQuantityUseCase updateQuantity;
  late MockClearCartUseCase clearCart;
  late ProviderContainer container;

  setUp(() {
    getCart = MockGetCartUseCase();
    addToCart = MockAddToCartUseCase();
    removeFromCart = MockRemoveFromCartUseCase();
    updateQuantity = MockUpdateCartItemQuantityUseCase();
    clearCart = MockClearCartUseCase();

    container = ProviderContainer(
      overrides: [
        getCartUseCaseProvider.overrideWithValue(getCart),
        addToCartUseCaseProvider.overrideWithValue(addToCart),
        removeFromCartUseCaseProvider.overrideWithValue(removeFromCart),
        updateCartItemQuantityUseCaseProvider.overrideWithValue(updateQuantity),
        clearCartUseCaseProvider.overrideWithValue(clearCart),
      ],
    );

    container.listen(cartProvider, (_, _) {});
  });

  tearDown(() {
    container.dispose();
  });

  // ==========================================================================
  // build()
  // ==========================================================================

  group('build', () {
    test('успех → AsyncData<Cart> с позициями', () async {
      final cart = Cart(items: [
        makeCartItem(product: makeProduct(id: 1), quantity: 2),
        makeCartItem(product: makeProduct(id: 2), quantity: 1),
      ]);
      when(() => getCart()).thenAnswer((_) async => cart);

      final state = await container.read(cartProvider.future);

      expect(state.items, hasLength(2));
      expect(state.totalQuantity, 3);
    });

    test('пустая корзина → AsyncData<Cart.empty>', () async {
      when(() => getCart()).thenAnswer((_) async => Cart.empty);

      final state = await container.read(cartProvider.future);

      expect(state.isEmpty, isTrue);
    });

    test('ошибка Hive при чтении → AsyncError', () async {
      when(() => getCart()).thenThrow(Exception('Hive read failed'));

      await expectLater(
        container.read(cartProvider.future),
        throwsA(isA<Exception>()),
      );
      expect(container.read(cartProvider), isA<AsyncError>());
    });
  });

  // ==========================================================================
  // addProduct
  // ==========================================================================

  group('addProduct', () {
    test('вызывает use case и обновляет state', () async {
      final product = makeProduct(id: 42, price: 100);
      final updated = Cart(items: [
        makeCartItem(product: product, quantity: 1),
      ]);
      when(() => getCart()).thenAnswer((_) async => Cart.empty);
      when(() => addToCart(product, quantity: 1))
          .thenAnswer((_) async => updated);

      await container.read(cartProvider.future);
      await container.read(cartProvider.notifier).addProduct(product);

      final state = container.read(cartProvider).value!;
      expect(state.items, hasLength(1));
      expect(state.items.first.product.id, 42);
    });

    test('передаёт явный quantity в use case', () async {
      final product = makeProduct(id: 1);
      when(() => getCart()).thenAnswer((_) async => Cart.empty);
      when(() => addToCart(product, quantity: 5))
          .thenAnswer((_) async => Cart.empty);

      await container.read(cartProvider.future);
      await container.read(cartProvider.notifier)
          .addProduct(product, quantity: 5);

      verify(() => addToCart(product, quantity: 5)).called(1);
    });

    test('увеличивает количество существующего товара', () async {
      final product = makeProduct(id: 1);
      final cart1 = Cart(items: [makeCartItem(product: product, quantity: 1)]);
      final cart2 = Cart(items: [makeCartItem(product: product, quantity: 2)]);

      when(() => getCart()).thenAnswer((_) async => cart1);
      when(() => addToCart(product, quantity: 1))
          .thenAnswer((_) async => cart2);

      await container.read(cartProvider.future);
      await container.read(cartProvider.notifier).addProduct(product);

      expect(
        container.read(cartProvider).value!.items.first.quantity,
        2,
      );
    });

    test('ошибка use case пробрасывается, state не меняется', () async {
      final product = makeProduct(id: 1);
      when(() => getCart()).thenAnswer((_) async => Cart.empty);
      when(() => addToCart(product, quantity: 1))
          .thenThrow(Exception('Hive write failed'));

      await container.read(cartProvider.future);

      await expectLater(
        container.read(cartProvider.notifier).addProduct(product),
        throwsA(isA<Exception>()),
      );

      expect(container.read(cartProvider).value!.isEmpty, isTrue);
    });
  });

  // ==========================================================================
  // removeProduct
  // ==========================================================================

  group('removeProduct', () {
    test('вызывает use case и обновляет state', () async {
      final cart = Cart(items: [
        makeCartItem(product: makeProduct(id: 1)),
      ]);
      when(() => getCart()).thenAnswer((_) async => cart);
      when(() => removeFromCart(1)).thenAnswer((_) async => Cart.empty);

      await container.read(cartProvider.future);
      await container.read(cartProvider.notifier).removeProduct(1);

      final state = container.read(cartProvider).value!;
      expect(state.isEmpty, isTrue);
    });

    test('передаёт productId в use case', () async {
      when(() => getCart()).thenAnswer((_) async => Cart.empty);
      when(() => removeFromCart(42)).thenAnswer((_) async => Cart.empty);

      await container.read(cartProvider.future);
      await container.read(cartProvider.notifier).removeProduct(42);

      verify(() => removeFromCart(42)).called(1);
    });

    test('ошибка пробрасывается, state не меняется', () async {
      final cart = Cart(items: [makeCartItem(product: makeProduct(id: 1))]);
      when(() => getCart()).thenAnswer((_) async => cart);
      when(() => removeFromCart(1))
          .thenThrow(Exception('Hive write failed'));

      await container.read(cartProvider.future);

      await expectLater(
        container.read(cartProvider.notifier).removeProduct(1),
        throwsA(isA<Exception>()),
      );

      expect(container.read(cartProvider).value!.items, hasLength(1));
    });
  });

  // ==========================================================================
  // updateQuantity
  // ==========================================================================

  group('updateQuantity', () {
    test('обновляет количество в state', () async {
      final product = makeProduct(id: 1);
      final cart = Cart(items: [makeCartItem(product: product, quantity: 1)]);
      final updated = Cart(items: [makeCartItem(product: product, quantity: 5)]);

      when(() => getCart()).thenAnswer((_) async => cart);
      when(() => updateQuantity(1, 5)).thenAnswer((_) async => updated);

      await container.read(cartProvider.future);
      await container.read(cartProvider.notifier).updateQuantity(1, 5);

      expect(
        container.read(cartProvider).value!.items.first.quantity,
        5,
      );
    });

    test('quantity 0 → use case вызывается, товар исчезает', () async {
      final cart = Cart(items: [
        makeCartItem(product: makeProduct(id: 1), quantity: 1),
      ]);
      when(() => getCart()).thenAnswer((_) async => cart);
      when(() => updateQuantity(1, 0)).thenAnswer((_) async => Cart.empty);

      await container.read(cartProvider.future);
      await container.read(cartProvider.notifier).updateQuantity(1, 0);

      expect(container.read(cartProvider).value!.isEmpty, isTrue);
      verify(() => updateQuantity(1, 0)).called(1);
    });

    test('ошибка пробрасывается, state не меняется', () async {
      final cart = Cart(items: [
        makeCartItem(product: makeProduct(id: 1), quantity: 3),
      ]);
      when(() => getCart()).thenAnswer((_) async => cart);
      when(() => updateQuantity(1, 5))
          .thenThrow(Exception('Hive write failed'));

      await container.read(cartProvider.future);

      await expectLater(
        container.read(cartProvider.notifier).updateQuantity(1, 5),
        throwsA(isA<Exception>()),
      );

      expect(
        container.read(cartProvider).value!.items.first.quantity,
        3,
      );
    });
  });

  // ==========================================================================
  // clear
  // ==========================================================================

  group('clear', () {
    test('очищает корзину', () async {
      final cart = Cart(items: [
        makeCartItem(quantity: 3),
        makeCartItem(quantity: 2),
      ]);
      when(() => getCart()).thenAnswer((_) async => cart);
      when(() => clearCart()).thenAnswer((_) async => Cart.empty);

      await container.read(cartProvider.future);
      await container.read(cartProvider.notifier).clear();

      expect(container.read(cartProvider).value!.isEmpty, isTrue);
    });

    test('вызывает use case ровно один раз', () async {
      when(() => getCart()).thenAnswer((_) async => Cart.empty);
      when(() => clearCart()).thenAnswer((_) async => Cart.empty);

      await container.read(cartProvider.future);
      await container.read(cartProvider.notifier).clear();

      verify(() => clearCart()).called(1);
    });
  });

  // ==========================================================================
  // reload
  // ==========================================================================

  group('reload', () {
    test('перечитывает корзину', () async {
      var callCount = 0;
      when(() => getCart()).thenAnswer((_) async {
        callCount++;
        return callCount == 1
            ? Cart.empty
            : Cart(items: [makeCartItem(quantity: 2)]);
      });

      await container.read(cartProvider.future);
      expect(container.read(cartProvider).value!.isEmpty, isTrue);

      await container.read(cartProvider.notifier).reload();

      expect(callCount, 2);
      expect(container.read(cartProvider).value!.isEmpty, isFalse);
      expect(
        container.read(cartProvider).value!.items.first.quantity,
        2,
      );
    });

    test('дожидается завершения build', () async {
      when(() => getCart()).thenAnswer((_) async => Cart.empty);

      await container.read(cartProvider.future);
      await container.read(cartProvider.notifier).reload();

      expect(container.read(cartProvider), isA<AsyncData<Cart>>());
    });
  });

  // ==========================================================================
  // Серия операций
  // ==========================================================================

  group('серия операций (интеграционный сценарий)', () {
    test('add → update → remove обновляют state последовательно', () async {
      final product = makeProduct(id: 1, price: 10);

      when(() => getCart()).thenAnswer((_) async => Cart.empty);
      when(() => addToCart(product, quantity: 1)).thenAnswer(
        (_) async => Cart(items: [makeCartItem(product: product, quantity: 1)]),
      );
      when(() => updateQuantity(1, 3)).thenAnswer(
        (_) async => Cart(items: [makeCartItem(product: product, quantity: 3)]),
      );
      when(() => removeFromCart(1)).thenAnswer((_) async => Cart.empty);

      final notifier = container.read(cartProvider.notifier);
      await container.read(cartProvider.future);

      await notifier.addProduct(product);
      expect(container.read(cartProvider).value!.items, hasLength(1));

      await notifier.updateQuantity(1, 3);
      expect(container.read(cartProvider).value!.items.first.quantity, 3);

      await notifier.removeProduct(1);
      expect(container.read(cartProvider).value!.isEmpty, isTrue);
    });
  });
}