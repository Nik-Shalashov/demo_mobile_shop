import 'package:demo_mobile_shop/domain/entities/cart_item.dart';
import 'package:test/test.dart';
import '../../../../helpers/test_factories.dart';

void main() {
  group('CartItem', () {
    // --- Конструктор и инвариант ---

    group('конструктор', () {
      test('создаётся с валидными данными', () {
        final product = makeProduct(id: 1);
        final item = CartItem(product: product, quantity: 3);

        expect(item.product, product);
        expect(item.quantity, 3);
      });

      test('assert срабатывает при quantity == 0', () {
        expect(
          () => CartItem(product: makeProduct(), quantity: 0),
          throwsA(isA<AssertionError>()),
        );
      });

      test('assert срабатывает при отрицательном quantity', () {
        expect(
          () => CartItem(product: makeProduct(), quantity: -1),
          throwsA(isA<AssertionError>()),
        );
      });
    });

    // --- subtotal ---

    group('subtotal', () {
      test('равен price × quantity', () {
        final item = CartItem(
          product: makeProduct(price: 10.5),
          quantity: 3,
        );

        expect(item.subtotal, 31.5);
      });

      test('для quantity == 1 равен price товара', () {
        final item = CartItem(
          product: makeProduct(price: 99.99),
          quantity: 1,
        );

        expect(item.subtotal, 99.99);
      });

      test('вычисляется динамически при изменении цены через новый product', () {
        final item1 = CartItem(product: makeProduct(price: 100), quantity: 2);
        final item2 = CartItem(product: makeProduct(price: 50), quantity: 2);

        expect(item1.subtotal, 200);
        expect(item2.subtotal, 100);
      });

      test('для больших quantity не теряет точность в double', () {
        final item = CartItem(
          product: makeProduct(price: 0.1),
          quantity: 10,
        );

        expect(item.subtotal, closeTo(1.0, 1e-9));
      });
    });

    // --- copyWith ---

    group('copyWith', () {
      test('копирует с новым quantity', () {
        final original = CartItem(product: makeProduct(price: 10), quantity: 2);
        final copy = original.copyWith(quantity: 5);

        expect(copy.quantity, 5);
        expect(copy.product, original.product);
        expect(original.quantity, 2, reason: 'исходный объект не меняется');
      });

      test('без аргументов возвращает эквивалентный объект', () {
        final original = CartItem(product: makeProduct(price: 10), quantity: 2);
        final copy = original.copyWith();

        expect(copy, original);
        expect(copy, isNot(same(original)), reason: 'новый инстанс, не тот же');
      });

      test('с quantity: 0 бросает AssertionError', () {
        final original = CartItem(product: makeProduct(), quantity: 2);
        expect(
          () => original.copyWith(quantity: 0),
          throwsA(isA<AssertionError>()),
        );
      });
    });

    // --- == ---

    group('==', () {
      test('равные по всем полям объекты равны', () {
        final product = makeProduct(id: 1, price: 10);
        final a = CartItem(product: product, quantity: 2);
        final b = CartItem(product: product, quantity: 2);

        expect(a, b);
      });

      test('разные quantity — не равны', () {
        final product = makeProduct(id: 1);
        final a = CartItem(product: product, quantity: 2);
        final b = CartItem(product: product, quantity: 3);

        expect(a, isNot(b));
      });

      test('разные product — не равны', () {
        final a = CartItem(product: makeProduct(id: 1), quantity: 2);
        final b = CartItem(product: makeProduct(id: 2), quantity: 2);

        expect(a, isNot(b));
      });

      test('сравнение с объектом другого типа — false', () {
        final item = CartItem(product: makeProduct(), quantity: 2);
        expect(item == 'not a cart item', isFalse);
        expect(item == null, isFalse);
      });

      test('одинаковые объекты — equal (identical short-circuit)', () {
        final item = CartItem(product: makeProduct(), quantity: 2);
        // ignore: unnecessary_this
        expect(item == item, isTrue);
      });
    });

    // --- hashCode ---

    group('hashCode', () {
      test('равные объекты имеют одинаковый hashCode', () {
        final product = makeProduct(id: 1);
        final a = CartItem(product: product, quantity: 2);
        final b = CartItem(product: product, quantity: 2);

        expect(a.hashCode, b.hashCode);
      });

      test('разные quantity → разный hashCode (на практике)', () {
        final a = CartItem(product: makeProduct(id: 1), quantity: 2);
        final b = CartItem(product: makeProduct(id: 1), quantity: 3);

        expect(a.hashCode, isNot(b.hashCode));
      });
    });

    // --- Взаимодействие с коллекциями ---

    group('работа в Set/Map', () {
      test('дубликаты схлопываются в Set', () {
        final product = makeProduct(id: 1);
        final set = {
          CartItem(product: product, quantity: 2),
          CartItem(product: product, quantity: 2),
        };

        expect(set, hasLength(1));
      });

      test('разные quantity — разные элементы Set', () {
        final product = makeProduct(id: 1);
        final set = {
          CartItem(product: product, quantity: 2),
          CartItem(product: product, quantity: 3),
        };

        expect(set, hasLength(2));
      });
    });
  });
}