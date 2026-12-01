import 'package:demo_mobile_shop/domain/entities/cart.dart';
import 'package:test/test.dart';

import '../../../../helpers/test_factories.dart';

void main() {
  group('Cart', () {
    // --- Конструктор и начальное состояние ---

    group('конструктор и empty', () {
      test('Cart.empty — пустая корзина', () {
        expect(Cart.empty.items, isEmpty);
        expect(Cart.empty.isEmpty, isTrue);
        expect(Cart.empty.total, 0.0);
        expect(Cart.empty.totalQuantity, 0);
        expect(Cart.empty.distinctItemCount, 0);
      });

      test('конструктор принимает список позиций', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(id: 1), quantity: 2),
          makeCartItem(product: makeProduct(id: 2), quantity: 3),
        ]);

        expect(cart.items, hasLength(2));
        expect(cart.isEmpty, isFalse);
      });
    });

    // --- total ---

    group('total', () {
      test('пустая корзина → 0.0', () {
        expect(Cart.empty.total, 0.0);
      });

      test('одна позиция → subtotal', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(price: 10), quantity: 3),
        ]);

        expect(cart.total, 30.0);
      });

      test('несколько позиций → сумма subtotal', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(price: 10), quantity: 3),
          makeCartItem(product: makeProduct(price: 5.5), quantity: 2),
          makeCartItem(product: makeProduct(price: 100), quantity: 1),
        ]);

        expect(cart.total, closeTo(141.0, 1e-9));
      });
    });

    // --- totalQuantity ---

    group('totalQuantity', () {
      test('пустая корзина → 0', () {
        expect(Cart.empty.totalQuantity, 0);
      });

      test('сумма quantities всех позиций', () {
        final cart = Cart(items: [
          makeCartItem(quantity: 2),
          makeCartItem(quantity: 3),
          makeCartItem(quantity: 5),
        ]);

        expect(cart.totalQuantity, 10);
      });

      test('отличается от distinctItemCount', () {
        final cart = Cart(items: [
          makeCartItem(quantity: 5),
          makeCartItem(quantity: 3),
        ]);

        expect(cart.totalQuantity, 8);
        expect(cart.distinctItemCount, 2);
      });
    });

    // --- distinctItemCount / isEmpty ---

    group('distinctItemCount / isEmpty', () {
      test('distinctItemCount = количество позиций', () {
        final cart = Cart(items: [
          makeCartItem(quantity: 10),
          makeCartItem(quantity: 1),
        ]);

        expect(cart.distinctItemCount, 2);
      });

      test('isEmpty для пустой корзины', () {
        expect(Cart.empty.isEmpty, isTrue);
        expect(Cart(items: const []).isEmpty, isTrue);
      });

      test('isEmpty для непустой корзины', () {
        final cart = Cart(items: [makeCartItem()]);
        expect(cart.isEmpty, isFalse);
      });
    });

    // --- contains / itemFor ---

    group('contains', () {
      test('товар присутствует → true', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(id: 42)),
        ]);

        expect(cart.contains(42), isTrue);
      });

      test('товара нет → false', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(id: 1)),
        ]);

        expect(cart.contains(99), isFalse);
      });

      test('пустая корзина → false', () {
        expect(Cart.empty.contains(1), isFalse);
      });
    });

    group('itemFor', () {
      test('возвращает позицию для существующего товара', () {
        final item = makeCartItem(product: makeProduct(id: 7), quantity: 3);
        final cart = Cart(items: [item]);

        expect(cart.itemFor(7), item);
      });

      test('возвращает null для несуществующего', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(id: 1)),
        ]);

        expect(cart.itemFor(99), isNull);
      });
    });

    // --- withProductAdded ---

    group('withProductAdded', () {
      test('новый товар → добавляет позицию с quantity 1', () {
        final product = makeProduct(id: 1, price: 10);
        final cart = Cart.empty.withProductAdded(product);

        expect(cart.items, hasLength(1));
        expect(cart.items.first.product, product);
        expect(cart.items.first.quantity, 1);
      });

      test('существующий товар → увеличивает количество', () {
        final product = makeProduct(id: 1);
        final cart = Cart.empty
            .withProductAdded(product)
            .withProductAdded(product);

        expect(cart.items, hasLength(1));
        expect(cart.items.first.quantity, 2);
      });

      test('с явным quantity добавляет сразу несколько', () {
        final product = makeProduct(id: 1);
        final cart = Cart.empty.withProductAdded(product, quantity: 5);

        expect(cart.items.first.quantity, 5);
      });

      test('к существующей позиции прибавляет quantity', () {
        final product = makeProduct(id: 1);
        final cart = Cart.empty
            .withProductAdded(product, quantity: 2)
            .withProductAdded(product, quantity: 3);

        expect(cart.items.first.quantity, 5);
      });

      test('quantity < 1 → no-op (возвращает this)', () {
        final product = makeProduct(id: 1);
        final cart = Cart.empty;
        final result = cart.withProductAdded(product, quantity: 0);

        expect(identical(cart, result), isTrue);
        expect(result.items, isEmpty);
      });

      test('не мутирует исходную корзину', () {
        final original = Cart.empty;
        final modified = original.withProductAdded(makeProduct(id: 1));

        expect(original.items, isEmpty, reason: 'исходная не изменилась');
        expect(modified.items, hasLength(1));
        expect(identical(original, modified), isFalse);
      });

      test('добавление разных товаров → разные позиции', () {
        final cart = Cart.empty
            .withProductAdded(makeProduct(id: 1))
            .withProductAdded(makeProduct(id: 2));

        expect(cart.items, hasLength(2));
        expect(cart.totalQuantity, 2);
      });
    });

    // --- withProductRemoved ---

    group('withProductRemoved', () {
      test('удаляет существующий товар', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(id: 1)),
          makeCartItem(product: makeProduct(id: 2)),
        ]).withProductRemoved(1);

        expect(cart.items, hasLength(1));
        expect(cart.contains(1), isFalse);
        expect(cart.contains(2), isTrue);
      });

      test('несуществующий товар → no-op (возвращает this)', () {
        final cart = Cart(items: [makeCartItem(product: makeProduct(id: 1))]);
        final result = cart.withProductRemoved(99);

        expect(identical(cart, result), isTrue);
        expect(result.items, hasLength(1));
      });

      test('на пустой корзине → no-op', () {
        final cart = Cart.empty;
        final result = cart.withProductRemoved(1);

        expect(identical(cart, result), isTrue);
      });
    });

    // --- withProductQuantity ---

    group('withProductQuantity', () {
      test('устанавливает точное количество', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(id: 1), quantity: 2),
        ]).withProductQuantity(1, 7);

        expect(cart.itemFor(1)?.quantity, 7);
      });

      test('quantity == 0 → удаляет товар', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(id: 1), quantity: 3),
        ]).withProductQuantity(1, 0);

        expect(cart.contains(1), isFalse);
        expect(cart.items, isEmpty);
      });

      test('отрицательное quantity → удаляет товар', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(id: 1), quantity: 3),
        ]).withProductQuantity(1, -5);

        expect(cart.contains(1), isFalse);
      });

      test('несуществующий товар → no-op', () {
        final cart = Cart(items: [makeCartItem(product: makeProduct(id: 1))]);
        final result = cart.withProductQuantity(99, 5);

        expect(identical(cart, result), isTrue);
      });

      test('уменьшение quantity', () {
        final cart = Cart(items: [
          makeCartItem(product: makeProduct(id: 1), quantity: 5),
        ]).withProductQuantity(1, 2);

        expect(cart.itemFor(1)?.quantity, 2);
      });
    });

    // --- cleared ---

    group('cleared', () {
      test('возвращает пустую корзину', () {
        final cart = Cart(items: [
          makeCartItem(quantity: 3),
          makeCartItem(quantity: 2),
        ]).cleared();

        expect(cart.isEmpty, isTrue);
        expect(cart.total, 0.0);
      });

      test('на пустой корзине возвращает Cart.empty', () {
        final cart = Cart.empty.cleared();
        expect(cart.isEmpty, isTrue);
      });
    });

    // --- == ---

    group('==', () {
      test('пустые корзины равны', () {
        expect(Cart.empty, Cart(items: const []));
      });

      test('одинаковые позиции в одинаковом порядке → равны', () {
        final p1 = makeProduct(id: 1);
        final p2 = makeProduct(id: 2);

        final a = Cart(items: [
          makeCartItem(product: p1, quantity: 2),
          makeCartItem(product: p2, quantity: 3),
        ]);
        final b = Cart(items: [
          makeCartItem(product: p1, quantity: 2),
          makeCartItem(product: p2, quantity: 3),
        ]);

        expect(a, b);
      });

      test('разный порядок позиций → не равны', () {
        final p1 = makeProduct(id: 1);
        final p2 = makeProduct(id: 2);

        final a = Cart(items: [
          makeCartItem(product: p1),
          makeCartItem(product: p2),
        ]);
        final b = Cart(items: [
          makeCartItem(product: p2),
          makeCartItem(product: p1),
        ]);

        expect(a, isNot(b));
      });

      test('разные quantity → не равны', () {
        final p = makeProduct(id: 1);
        final a = Cart(items: [makeCartItem(product: p, quantity: 1)]);
        final b = Cart(items: [makeCartItem(product: p, quantity: 2)]);

        expect(a, isNot(b));
      });

      test('разное количество позиций → не равны', () {
        final a = Cart(items: [makeCartItem()]);
        final b = Cart(items: [makeCartItem(), makeCartItem()]);

        expect(a, isNot(b));
      });

      test('сравнение с другим типом → false', () {
        expect(Cart.empty == 'not a cart', isFalse);
        expect(Cart.empty == null, isFalse);
      });
    });

    // --- hashCode ---

    group('hashCode', () {
      test('равные корзины → одинаковый hashCode', () {
        final p = makeProduct(id: 1);
        final a = Cart(items: [makeCartItem(product: p, quantity: 2)]);
        final b = Cart(items: [makeCartItem(product: p, quantity: 2)]);

        expect(a.hashCode, b.hashCode);
      });

      test('разные корзины → разный hashCode (на практике)', () {
        final a = Cart(items: [makeCartItem(quantity: 1)]);
        final b = Cart(items: [makeCartItem(quantity: 2)]);

        expect(a.hashCode, isNot(b.hashCode));
      });
    });

    // --- Работа в Set ---

    group('работа в Set', () {
      test('равные корзины схлопываются', () {
        final p = makeProduct(id: 1);
        final set = {
          Cart(items: [makeCartItem(product: p, quantity: 2)]),
          Cart(items: [makeCartItem(product: p, quantity: 2)]),
        };

        expect(set, hasLength(1));
      });

      test('разные корзины — разные элементы', () {
        final set = {
          Cart(items: [makeCartItem(quantity: 1)]),
          Cart(items: [makeCartItem(quantity: 2)]),
        };

        expect(set, hasLength(2));
      });
    });

    // --- Интеграционные сценарии ---

    group('интеграционные сценарии (цепочки операций)', () {
      test('добавить 3 товара → удалить 1 → изменить количество', () {
        final p1 = makeProduct(id: 1, price: 10);
        final p2 = makeProduct(id: 2, price: 20);
        final p3 = makeProduct(id: 3, price: 30);

        final cart = Cart.empty
            .withProductAdded(p1) // 1 × 10
            .withProductAdded(p2) // 1 × 20
            .withProductAdded(p3) // 1 × 30
            .withProductRemoved(2) // убрали p2
            .withProductQuantity(1, 5); // p1 → 5 × 10

        expect(cart.items, hasLength(2));
        expect(cart.itemFor(1)?.quantity, 5);
        expect(cart.contains(2), isFalse);
        expect(cart.itemFor(3)?.quantity, 1);
        expect(cart.total, closeTo(50 + 30, 1e-9)); // 5*10 + 1*30
        expect(cart.totalQuantity, 6);
      });

      test('добавить → очистить → добавить снова', () {
        final p = makeProduct(id: 1);

        final cart = Cart.empty
            .withProductAdded(p, quantity: 5)
            .cleared()
            .withProductAdded(p);

        expect(cart.items, hasLength(1));
        expect(cart.itemFor(1)?.quantity, 1);
      });
    });
  });
}
