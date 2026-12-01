import 'package:demo_mobile_shop/data/core/dio/network_exceptions.dart';
import 'package:demo_mobile_shop/domain/entities/cart.dart';
import 'package:demo_mobile_shop/domain/entities/cart_item.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_exceptions.dart';
import 'package:demo_mobile_shop/domain/usecases/place_order_usecase.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../../../helpers/test_factories.dart';
import '../../../../helpers/test_mocks.dart';

void main() {
  setUpAll(() {
    registerTestFallbackValues();
    registerFallbackValue(<CartItem>[]);
  });

  late MockCartRepository cartRepository;
  late MockCheckoutRepository checkoutRepository;
  late MockOrderNumberGenerator orderNumberGenerator;
  late PlaceOrderUseCase useCase;

  setUp(() {
    cartRepository = MockCartRepository();
    checkoutRepository = MockCheckoutRepository();
    orderNumberGenerator = MockOrderNumberGenerator();
    useCase = PlaceOrderUseCase(
      checkoutRepository: checkoutRepository,
      cartRepository: cartRepository,
      orderNumberGenerator: orderNumberGenerator,
    );
  });

  group('PlaceOrderUseCase', () {
    // --- Успешный сценарий ---

    group('успешный заказ', () {
      late Cart cart;

      setUp(() {
        cart = Cart(items: [
          makeCartItem(product: makeProduct(id: 1, price: 10), quantity: 2),
          makeCartItem(product: makeProduct(id: 2, price: 5), quantity: 3),
        ]);

        when(() => cartRepository.getCart())
            .thenAnswer((_) async => cart);
        when(() => checkoutRepository.submitOrder(any()))
            .thenAnswer((_) async {});
        when(() => orderNumberGenerator.generate())
            .thenReturn('2811-48372');
        when(() => cartRepository.saveCart(any()))
            .thenAnswer((_) async {});
      });

      test('возвращает OrderResult с корректными данными', () async {
        final result = await useCase();

        expect(result.orderNumber, '2811-48372');
        expect(result.total, cart.total);
        expect(result.total, closeTo(35.0, 1e-9));
        expect(result.itemCount, cart.totalQuantity);
        expect(result.itemCount, 5);
      });

      test('completedAt — близко к текущему времени', () async {
        final before = DateTime.now();
        final result = await useCase();
        final after = DateTime.now();

        expect(
          result.completedAt.isAfter(before) ||
              result.completedAt.isAtSameMomentAs(before),
          isTrue,
        );
        expect(
          result.completedAt.isBefore(after) ||
              result.completedAt.isAtSameMomentAs(after),
          isTrue,
        );
      });

      test('очищает корзину через saveCart(Cart.empty)', () async {
        await useCase();

        final captured = verify(
          () => cartRepository.saveCart(captureAny()),
        ).captured;

        expect(captured, hasLength(1));
        final savedCart = captured.single as Cart;
        expect(savedCart.isEmpty, isTrue);
      });

      test('порядок операций: getCart → submitOrder → generate → saveCart',
          () async {
        await useCase();

        verifyInOrder([
          () => cartRepository.getCart(),
          () => checkoutRepository.submitOrder(any()),
          () => orderNumberGenerator.generate(),
          () => cartRepository.saveCart(any()),
        ]);
      });

      test('submitOrder получает позиции корзины', () async {
        await useCase();

        final captured = verify(
          () => checkoutRepository.submitOrder(captureAny()),
        ).captured;

        final sentItems = captured.single as List<CartItem>;
        expect(sentItems, hasLength(2));
        expect(sentItems[0].product.id, 1);
        expect(sentItems[0].quantity, 2);
        expect(sentItems[1].product.id, 2);
        expect(sentItems[1].quantity, 3);
      });
    });

    // --- Пустая корзина ---

    group('пустая корзина', () {
      test('бросает EmptyCartException', () async {
        when(() => cartRepository.getCart())
            .thenAnswer((_) async => Cart.empty);

        await expectLater(
          useCase(),
          throwsA(isA<EmptyCartException>()),
        );
      });

      test('не вызывает submitOrder', () async {
        when(() => cartRepository.getCart())
            .thenAnswer((_) async => Cart.empty);

        try {
          await useCase();
        } catch (_) {}

        verifyNever(() => checkoutRepository.submitOrder(any()));
      });

      test('не вызывает orderNumberGenerator.generate', () async {
        when(() => cartRepository.getCart())
            .thenAnswer((_) async => Cart.empty);

        try {
          await useCase();
        } catch (_) {}

        verifyNever(() => orderNumberGenerator.generate());
      });

      test('не вызывает saveCart', () async {
        when(() => cartRepository.getCart())
            .thenAnswer((_) async => Cart.empty);

        try {
          await useCase();
        } catch (_) {}

        verifyNever(() => cartRepository.saveCart(any()));
      });
    });

    // --- Сетевые ошибки ---

    group('сетевые ошибки', () {
      late Cart validCart;

      setUp(() {
        validCart = Cart(items: [makeCartItem(quantity: 1)]);
        when(() => cartRepository.getCart())
            .thenAnswer((_) async => validCart);
        when(() => cartRepository.saveCart(any())).thenAnswer((_) async {});
        when(() => orderNumberGenerator.generate()).thenReturn('X');
      });

      test('NoConnectionException пробрасывается', () async {
        when(() => checkoutRepository.submitOrder(any()))
            .thenThrow(const NoConnectionException());

        await expectLater(
          useCase(),
          throwsA(isA<NoConnectionException>()),
        );
      });

      test('TimeoutException пробрасывается', () async {
        when(() => checkoutRepository.submitOrder(any()))
            .thenThrow(const TimeoutException());

        await expectLater(
          useCase(),
          throwsA(isA<TimeoutException>()),
        );
      });

      test('ServerApiException пробрасывается', () async {
        when(() => checkoutRepository.submitOrder(any()))
            .thenThrow(const ServerApiException(httpCode: 500));

        await expectLater(
          useCase(),
          throwsA(isA<ServerApiException>()),
        );
      });

      test('при ошибке корзина НЕ очищается', () async {
        when(() => checkoutRepository.submitOrder(any()))
            .thenThrow(const NoConnectionException());

        try {
          await useCase();
        } catch (_) {}

        verifyNever(() => cartRepository.saveCart(any()));
      });

      test('при ошибке номер заказа НЕ генерируется', () async {
        when(() => checkoutRepository.submitOrder(any()))
            .thenThrow(const NoConnectionException());

        try {
          await useCase();
        } catch (_) {}

        verifyNever(() => orderNumberGenerator.generate());
      });

      test('сообщение об ошибке сохраняется', () async {
        when(() => checkoutRepository.submitOrder(any()))
            .thenThrow(const NoConnectionException());

        try {
          await useCase();
          fail('ожидалось NoConnectionException');
        } on NoConnectionException catch (e) {
          expect(e.message, 'Нет соединения с интернетом');
        }
      });
    });

    // --- Ошибки чтения корзины ---

    group('ошибка getCart', () {
      test('пробрасывается наверх', () async {
        when(() => cartRepository.getCart())
            .thenThrow(Exception('Hive read failed'));

        await expectLater(
          useCase(),
          throwsA(isA<Exception>()),
        );

        verifyNever(() => checkoutRepository.submitOrder(any()));
        verifyNever(() => cartRepository.saveCart(any()));
        verifyNever(() => orderNumberGenerator.generate());
      });
    });

    // --- Ошибка очистки корзины ---

    group('ошибка saveCart после успешного submitOrder', () {
      test('пробрасывается, но OrderResult сформирован', () async {
        final cart = Cart(items: [makeCartItem(quantity: 1)]);

        when(() => cartRepository.getCart()).thenAnswer((_) async => cart);
        when(() => checkoutRepository.submitOrder(any()))
            .thenAnswer((_) async {});
        when(() => orderNumberGenerator.generate()).thenReturn('X');
        when(() => cartRepository.saveCart(any()))
            .thenThrow(Exception('Hive write failed'));

        await expectLater(
          useCase(),
          throwsA(isA<Exception>()),
        );

        verify(() => checkoutRepository.submitOrder(any())).called(1);
        verify(() => orderNumberGenerator.generate()).called(1);
      });
    });
  });
}