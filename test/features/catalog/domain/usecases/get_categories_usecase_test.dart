import 'package:demo_mobile_shop/domain/usecases/get_categories_usecase.dart';
import 'package:test/test.dart';
import '../../../../helpers/test_factories.dart';

void main() {
  group('GetCategoriesUseCase', () {
    const useCase = GetCategoriesUseCase();

    // --- Пустой вход ---

    group('пустой вход', () {
      test('пустой список → пустой результат', () {
        expect(useCase([]), isEmpty);
      });
    });

    // --- Дедупликация ---

    group('дедупликация', () {
      test('одинаковые категории схлопываются в одну', () {
        final products = [
          makeProduct(id: 1, category: 'electronics'),
          makeProduct(id: 2, category: 'electronics'),
          makeProduct(id: 3, category: 'electronics'),
        ];

        expect(useCase(products), ['electronics']);
      });

      test('две категории, каждая встречается несколько раз', () {
        final products = [
          makeProduct(id: 1, category: 'electronics'),
          makeProduct(id: 2, category: 'jewelery'),
          makeProduct(id: 3, category: 'electronics'),
          makeProduct(id: 4, category: 'jewelery'),
        ];

        expect(useCase(products), ['electronics', 'jewelery']);
      });

      test('три категории, все уникальны', () {
        final products = [
          makeProduct(id: 1, category: 'electronics'),
          makeProduct(id: 2, category: 'jewelery'),
          makeProduct(id: 3, category: "men's clothing"),
        ];

        final result = useCase(products);
        expect(result, hasLength(3));
        expect(result, containsAll(['electronics', 'jewelery', "men's clothing"]));
      });
    });

    // --- Сортировка ---

    group('сортировка', () {
      test('результат отсортирован по алфавиту', () {
        final products = [
          makeProduct(id: 1, category: 'jewelery'),
          makeProduct(id: 2, category: 'electronics'),
          makeProduct(id: 3, category: "men's clothing"),
        ];

        expect(useCase(products), [
          'electronics',
          'jewelery',
          "men's clothing",
        ]);
      });

      test('сортировка не зависит от порядка появления', () {
        final products1 = [
          makeProduct(id: 1, category: 'z'),
          makeProduct(id: 2, category: 'a'),
          makeProduct(id: 3, category: 'm'),
        ];
        final products2 = [
          makeProduct(id: 1, category: 'm'),
          makeProduct(id: 2, category: 'z'),
          makeProduct(id: 3, category: 'a'),
        ];

        expect(useCase(products1), useCase(products2));
        expect(useCase(products1), ['a', 'm', 'z']);
      });

      test('uppercase и lowercase — раздельные категории (сортировка чувствительна)', () {
        // FakeStoreAPI не отдаёт таких данных, но поведение должно быть
        // предсказуемым: 'Z' < 'a' в ASCII/Unicode.
        final products = [
          makeProduct(id: 1, category: 'apple'),
          makeProduct(id: 2, category: 'Zebra'),
        ];

        expect(useCase(products), ['Zebra', 'apple']);
      });
    });

    // --- Пустые категории ---

    group('пустые категории', () {
      test('товары с пустой строкой категории игнорируются', () {
        final products = [
          makeProduct(id: 1, category: 'electronics'),
          makeProduct(id: 2, category: ''),
          makeProduct(id: 3, category: 'jewelery'),
        ];

        expect(useCase(products), ['electronics', 'jewelery']);
      });

      test('все категории пустые → пустой результат', () {
        final products = [
          makeProduct(id: 1, category: ''),
          makeProduct(id: 2, category: ''),
        ];

        expect(useCase(products), isEmpty);
      });

      test('пробельная категория не считается пустой (trim не применяется)', () {
        // В текущей реализации `product.category.isNotEmpty` — без trim.
        // '  ' (пробелы) — не пустая строка, попадёт в результат как есть.
        // Это осознанно: защита от грязных данных — задача сервера.
        final products = [
          makeProduct(id: 1, category: '  '),
          makeProduct(id: 2, category: 'electronics'),
        ];

        expect(useCase(products), ['  ', 'electronics']);
      });
    });

    // --- Один товар ---

    group('один товар', () {
      test('список из одного товара → одна категория', () {
        final products = [makeProduct(category: 'electronics')];
        expect(useCase(products), ['electronics']);
      });
    });

    // --- Идемпотентность ---

    group('идемпотентность', () {
      test('повторный вызов с тем же списком даёт тот же результат', () {
        final products = makeProductList(count: 5);
        expect(useCase(products), useCase(products));
      });

      test('не мутирует исходный список', () {
        final products = [
          makeProduct(id: 1, category: 'electronics'),
          makeProduct(id: 2, category: 'jewelery'),
        ];
        final original = List.of(products);

        useCase(products);

        expect(products, original, reason: 'входной список не изменился');
      });
    });
  });
}