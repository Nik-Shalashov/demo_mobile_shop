import 'dart:async';

import 'package:demo_mobile_shop/data/core/dio/network_exceptions.dart';
import 'package:demo_mobile_shop/di/get_it_bridge.dart';
import 'package:demo_mobile_shop/domain/entities/cart.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_exceptions.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_field.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_form.dart';
import 'package:demo_mobile_shop/domain/entities/order_result.dart';
import 'package:demo_mobile_shop/presentation/cart/cart_notifier.dart';
import 'package:demo_mobile_shop/presentation/checkout/checkout_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../../helpers/test_factories.dart';
import '../../../helpers/test_mocks.dart';

void main() {
  setUpAll(registerTestFallbackValues);

  late MockPlaceOrderUseCase placeOrder;
  late MockGetCartUseCase getCart;
  late ProviderContainer container;

  setUp(() {
    placeOrder = MockPlaceOrderUseCase();
    getCart = MockGetCartUseCase();

    container = ProviderContainer(
      overrides: [
        placeOrderUseCaseProvider.overrideWithValue(placeOrder),
        getCartUseCaseProvider.overrideWithValue(getCart),
        addToCartUseCaseProvider.overrideWithValue(MockAddToCartUseCase()),
        removeFromCartUseCaseProvider
            .overrideWithValue(MockRemoveFromCartUseCase()),
        updateCartItemQuantityUseCaseProvider
            .overrideWithValue(MockUpdateCartItemQuantityUseCase()),
        clearCartUseCaseProvider.overrideWithValue(MockClearCartUseCase()),
      ],
    );

    container.listen(checkoutProvider, (_, _) {});
    container.listen(cartProvider, (_, _) {});
  });

  tearDown(() {
    container.dispose();
  });

  void fillValidForm(CheckoutNotifier notifier) {
    notifier.updateName('Иван');
    notifier.updateEmail('ivan@example.com');
    notifier.updatePhone('+79991234567');
    notifier.updateAddress('Москва');
  }

  // ==========================================================================
  // build
  // ==========================================================================

  group('build', () {
    test('возвращает CheckoutState.initial()', () {
      final state = container.read(checkoutProvider);

      expect(state.form, CheckoutForm.empty);
      expect(state.touched, isEmpty);
      expect(state.isSubmitting, isFalse);
      expect(state.canSubmit, isFalse);
    });
  });

  // ==========================================================================
  // Обновление полей
  // ==========================================================================

  group('updateName / updateEmail / updatePhone / updateAddress', () {
    test('обновляют соответствующие поля формы', () {
      final notifier = container.read(checkoutProvider.notifier);

      notifier.updateName('Иван');
      notifier.updateEmail('ivan@example.com');
      notifier.updatePhone('+79991234567');
      notifier.updateAddress('Москва');

      final state = container.read(checkoutProvider);
      expect(state.form.name, 'Иван');
      expect(state.form.email, 'ivan@example.com');
      expect(state.form.phone, '+79991234567');
      expect(state.form.address, 'Москва');
    });

    test('canSubmit становится true после заполнения', () {
      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      expect(container.read(checkoutProvider).canSubmit, isTrue);
    });

    test('частичное заполнение — canSubmit остаётся false', () {
      final notifier = container.read(checkoutProvider.notifier);
      notifier.updateName('Иван');
      notifier.updateEmail('ivan@example.com');

      expect(container.read(checkoutProvider).canSubmit, isFalse);
    });
  });

  // ==========================================================================
  // markTouched
  // ==========================================================================

  group('markTouched', () {
    test('добавляет поле в touched', () {
      container.read(checkoutProvider.notifier)
          .markTouched(CheckoutField.name);

      expect(
        container.read(checkoutProvider).touched,
        contains(CheckoutField.name),
      );
    });

    test('идемпотентен — повторный вызов не меняет state', () {
      final notifier = container.read(checkoutProvider.notifier);

      notifier.markTouched(CheckoutField.email);
      final touched1 = container.read(checkoutProvider).touched;

      notifier.markTouched(CheckoutField.email);
      final touched2 = container.read(checkoutProvider).touched;

      expect(identical(touched1, touched2), isTrue);
    });

    test('несколько полей — все в Set', () {
      final notifier = container.read(checkoutProvider.notifier);

      notifier.markTouched(CheckoutField.name);
      notifier.markTouched(CheckoutField.email);
      notifier.markTouched(CheckoutField.phone);

      expect(container.read(checkoutProvider).touched, {
        CheckoutField.name,
        CheckoutField.email,
        CheckoutField.phone,
      });
    });
  });

  // ==========================================================================
  // visibleErrorFor
  // ==========================================================================

  group('visibleErrorFor', () {
    test('возвращает null, пока поле не тронуто', () {
      final state = container.read(checkoutProvider);
      expect(state.visibleErrorFor(CheckoutField.name), isNull);
    });

    test('возвращает ошибку после markTouched', () {
      container.read(checkoutProvider.notifier)
          .markTouched(CheckoutField.name);

      expect(
        container.read(checkoutProvider).visibleErrorFor(CheckoutField.name),
        'Введите имя',
      );
    });

    test('возвращает null, если поле тронуто и валидно', () {
      final notifier = container.read(checkoutProvider.notifier);
      notifier.updateName('Иван');
      notifier.markTouched(CheckoutField.name);

      expect(
        container.read(checkoutProvider).visibleErrorFor(CheckoutField.name),
        isNull,
      );
    });

    test('после ввода валидного значения ошибка исчезает', () {
      final notifier = container.read(checkoutProvider.notifier);

      notifier.markTouched(CheckoutField.email);
      expect(
        container.read(checkoutProvider).visibleErrorFor(CheckoutField.email),
        'Введите email',
      );

      notifier.updateEmail('user@example.com');
      expect(
        container.read(checkoutProvider).visibleErrorFor(CheckoutField.email),
        isNull,
      );
    });
  });

  // ==========================================================================
  // submit — валидация
  // ==========================================================================

  group('submit — невалидная форма', () {
    test('возвращает null', () async {
      final result = await container.read(checkoutProvider.notifier).submit();
      expect(result, isNull);
    });

    test('помечает все поля touched', () async {
      await container.read(checkoutProvider.notifier).submit();

      expect(
        container.read(checkoutProvider).touched,
        CheckoutField.values.toSet(),
      );
    });

    test('не вызывает placeOrder', () async {
      await container.read(checkoutProvider.notifier).submit();
      verifyNever(() => placeOrder());
    });

    test('isSubmitting остаётся false', () async {
      await container.read(checkoutProvider.notifier).submit();
      expect(container.read(checkoutProvider).isSubmitting, isFalse);
    });
  });

  // ==========================================================================
  // submit — успех
  // ==========================================================================

  group('submit — успех', () {
    late OrderResult expectedResult;

    setUp(() {
      when(() => getCart()).thenAnswer((_) async => Cart.empty);
      expectedResult = makeOrderResult();
      when(() => placeOrder()).thenAnswer((_) async => expectedResult);
    });

    test('возвращает OrderResult', () async {
      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      final result = await notifier.submit();

      expect(result, expectedResult);
    });

    test('isSubmitting сбрасывается после успеха', () async {
      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      await notifier.submit();

      expect(container.read(checkoutProvider).isSubmitting, isFalse);
    });

    test('вызывает placeOrderUseCase ровно один раз', () async {
      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      await notifier.submit();

      verify(() => placeOrder()).called(1);
    });

    test('инвалидирует cartProvider после успеха', () async {
      await container.read(cartProvider.future);
      verify(() => getCart()).called(1);

      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);
      await notifier.submit();

      await container.read(cartProvider.future);

      verify(() => getCart()).called(2);
    });
  });

  // ==========================================================================
  // submit — ошибки
  // ==========================================================================

  group('submit — сетевые ошибки', () {
    setUp(() {
      when(() => getCart()).thenAnswer((_) async => Cart.empty);
    });

    test('NoConnectionException пробрасывается', () async {
      when(() => placeOrder()).thenThrow(const NoConnectionException());

      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      await expectLater(
        notifier.submit(),
        throwsA(isA<NoConnectionException>()),
      );
    });

    test('isSubmitting сбрасывается после ошибки', () async {
      when(() => placeOrder()).thenThrow(const NoConnectionException());

      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      try {
        await notifier.submit();
      } catch (_) {}

      expect(container.read(checkoutProvider).isSubmitting, isFalse);
    });

    test('cartProvider НЕ инвалидируется при ошибке', () async {
      await container.read(cartProvider.future);
      verify(() => getCart()).called(1);

      when(() => placeOrder()).thenThrow(const NoConnectionException());

      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      try {
        await notifier.submit();
      } catch (_) {}

      await Future<void>.delayed(Duration.zero);

      verifyNever(() => getCart());
      verify(() => getCart()).called(1); // только начальный build
    });
  });

  group('submit — EmptyCartException', () {
    setUp(() {
      when(() => getCart()).thenAnswer((_) async => Cart.empty);
    });

    test('пробрасывается', () async {
      when(() => placeOrder()).thenThrow(const EmptyCartException());

      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      await expectLater(
        notifier.submit(),
        throwsA(isA<EmptyCartException>()),
      );
    });

    test('cartProvider НЕ инвалидируется', () async {
      await container.read(cartProvider.future);
      verify(() => getCart()).called(1);

      when(() => placeOrder()).thenThrow(const EmptyCartException());

      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      try {
        await notifier.submit();
      } catch (_) {}

      await Future<void>.delayed(Duration.zero);

      verify(() => getCart()).called(1);
    });
  });

  // ==========================================================================
  // submit — двойной вызов
  // ==========================================================================

  group('submit — защита от двойного вызова', () {
    test('второй вызов во время первого возвращает null', () async {
      when(() => getCart()).thenAnswer((_) async => Cart.empty);

      final completer = Completer<OrderResult>();
      when(() => placeOrder()).thenAnswer((_) => completer.future);

      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      final first = notifier.submit();
      expect(container.read(checkoutProvider).isSubmitting, isTrue);

      final second = await notifier.submit();
      expect(second, isNull);

      completer.complete(makeOrderResult());
      final firstResult = await first;

      expect(firstResult, isNotNull);
      verify(() => placeOrder()).called(1);
    });

    test('после завершения submit можно снова вызвать', () async {
      when(() => getCart()).thenAnswer((_) async => Cart.empty);
      when(() => placeOrder()).thenAnswer((_) async => makeOrderResult());

      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      await notifier.submit();
      await notifier.submit();

      verify(() => placeOrder()).called(2);
    });
  });

  // ==========================================================================
  // Обновление формы во время submit
  // ==========================================================================

  group('обновление формы заблокировано во время submit', () {
    test('updateName игнорируется, пока isSubmitting', () async {
      when(() => getCart()).thenAnswer((_) async => Cart.empty);

      final completer = Completer<OrderResult>();
      when(() => placeOrder()).thenAnswer((_) => completer.future);

      final notifier = container.read(checkoutProvider.notifier);
      fillValidForm(notifier);

      final submitFuture = notifier.submit();
      expect(container.read(checkoutProvider).isSubmitting, isTrue);

      notifier.updateName('Пётр');

      expect(container.read(checkoutProvider).form.name, 'Иван',
          reason: 'изменение должно быть проигнорировано');

      completer.complete(makeOrderResult());
      await submitFuture;
    });
  });
}