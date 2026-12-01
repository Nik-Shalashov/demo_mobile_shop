import 'package:demo_mobile_shop/domain/entities/price_range.dart';
import 'package:demo_mobile_shop/domain/entities/product_filters.dart';
import 'package:demo_mobile_shop/domain/usecases/filter_products_usecase.dart';
import 'package:test/test.dart';

import '../../../../helpers/test_factories.dart';

void main() {
  group('FilterProductsUseCase', () {
    const useCase = FilterProductsUseCase();

    // --- Без фильтров ---

    group('без фильтров', () {
      test('возвращает тот же список (identical)', () {
        final products = makeProductList(count: 3);
        final result = useCase(products, ProductFilters.empty);

        expect(identical(result, products), isTrue);
      });

      test('пустой список → пустой результат', () {
        expect(useCase([], ProductFilters.empty), isEmpty);
      });

      test('фильтр с пустым PriceRange неактивен → identity', () {
        final products = makeProductList(count: 3);
        final filters = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(),
        );

        expect(identical(useCase(products, filters), products), isTrue);
      });

      test('фильтр с пустым Set категорий неактивен → identity', () {
        final products = makeProductList(count: 3);
        final filters = ProductFilters.empty.copyWith(categories: {});

        expect(identical(useCase(products, filters), products), isTrue);
      });
    });

    // --- Фильтр по категории ---

    group('фильтр по категории', () {
      test('одна категория → только товары этой категории', () {
        final products = [
          makeProduct(id: 1, category: 'electronics'),
          makeProduct(id: 2, category: 'jewelery'),
          makeProduct(id: 3, category: 'electronics'),
        ];
        final filters = ProductFilters.empty.copyWith(
          categories: {'electronics'},
        );

        final result = useCase(products, filters);

        expect(result, hasLength(2));
        expect(result.map((p) => p.id), [1, 3]);
      });

      test('несколько категорий → товары из любой (OR)', () {
        final products = [
          makeProduct(id: 1, category: 'electronics'),
          makeProduct(id: 2, category: 'jewelery'),
          makeProduct(id: 3, category: "men's clothing"),
          makeProduct(id: 4, category: 'electronics'),
        ];
        final filters = ProductFilters.empty.copyWith(
          categories: {'electronics', 'jewelery'},
        );

        final result = useCase(products, filters);

        expect(result, hasLength(3));
        expect(result.map((p) => p.id), [1, 2, 4]);
      });

      test('категория без совпадений → пустой результат', () {
        final products = [
          makeProduct(id: 1, category: 'electronics'),
        ];
        final filters = ProductFilters.empty.copyWith(
          categories: {'unknown'},
        );

        expect(useCase(products, filters), isEmpty);
      });

      test('не мутирует исходный список', () {
        final products = [
          makeProduct(id: 1, category: 'electronics'),
          makeProduct(id: 2, category: 'jewelery'),
        ];
        final original = List.of(products);
        final filters = ProductFilters.empty.copyWith(
          categories: {'electronics'},
        );

        useCase(products, filters);

        expect(products, original);
      });
    });

    // --- Фильтр по цене ---

    group('фильтр по цене', () {
      test('только min', () {
        final products = [
          makeProduct(id: 1, price: 5),
          makeProduct(id: 2, price: 15),
          makeProduct(id: 3, price: 25),
        ];
        final filters = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(min: 10),
        );

        final result = useCase(products, filters);

        expect(result.map((p) => p.id), [2, 3]);
      });

      test('только max', () {
        final products = [
          makeProduct(id: 1, price: 5),
          makeProduct(id: 2, price: 15),
          makeProduct(id: 3, price: 25),
        ];
        final filters = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(max: 20),
        );

        final result = useCase(products, filters);

        expect(result.map((p) => p.id), [1, 2]);
      });

      test('обе границы', () {
        final products = [
          makeProduct(id: 1, price: 5),
          makeProduct(id: 2, price: 15),
          makeProduct(id: 3, price: 25),
          makeProduct(id: 4, price: 35),
        ];
        final filters = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(min: 10, max: 30),
        );

        final result = useCase(products, filters);

        expect(result.map((p) => p.id), [2, 3]);
      });

      test('границы включительны', () {
        final products = [
          makeProduct(id: 1, price: 10),
          makeProduct(id: 2, price: 50),
        ];
        final filters = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(min: 10, max: 50),
        );

        final result = useCase(products, filters);

        expect(result, hasLength(2));
      });

      test('ничего не попало в диапазон → пустой результат', () {
        final products = [
          makeProduct(id: 1, price: 5),
          makeProduct(id: 2, price: 100),
        ];
        final filters = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(min: 20, max: 30),
        );

        expect(useCase(products, filters), isEmpty);
      });
    });

    // --- Комбинация фильтров (AND) ---

    group('комбинация фильтров', () {
      test('категория AND цена', () {
        final products = [
          makeProduct(id: 1, category: 'electronics', price: 10),
          makeProduct(id: 2, category: 'electronics', price: 100),
          makeProduct(id: 3, category: 'jewelery', price: 10),
          makeProduct(id: 4, category: 'jewelery', price: 100),
        ];
        final filters = ProductFilters.empty.copyWith(
          categories: {'electronics'},
          priceRange: const PriceRange(min: 5, max: 50),
        );

        final result = useCase(products, filters);

        expect(result.map((p) => p.id), [1]);
      });

      test('категория подходит, цена нет → отфильтрован', () {
        final products = [
          makeProduct(id: 1, category: 'electronics', price: 100),
        ];
        final filters = ProductFilters.empty.copyWith(
          categories: {'electronics'},
          priceRange: const PriceRange(max: 50),
        );

        expect(useCase(products, filters), isEmpty);
      });

      test('цена подходит, категория нет → отфильтрован', () {
        final products = [
          makeProduct(id: 1, category: 'jewelery', price: 10),
        ];
        final filters = ProductFilters.empty.copyWith(
          categories: {'electronics'},
          priceRange: const PriceRange(min: 5),
        );

        expect(useCase(products, filters), isEmpty);
      });
    });

    // --- Порядок результата ---

    group('порядок результата', () {
      test('порядок товаров сохраняется', () {
        final products = [
          makeProduct(id: 3, price: 30, category: 'x'),
          makeProduct(id: 1, price: 10, category: 'x'),
          makeProduct(id: 2, price: 20, category: 'x'),
        ];
        final filters = ProductFilters.empty.copyWith(
          categories: {'x'},
        );

        final result = useCase(products, filters);

        expect(result.map((p) => p.id), [3, 1, 2]);
      });
    });

    // --- Граничные случаи ---

    group('граничные случаи', () {
      test('все товары отфильтрованы → пустой список (не тот же)', () {
        final products = [
          makeProduct(id: 1, category: 'a'),
          makeProduct(id: 2, category: 'a'),
        ];
        final filters = ProductFilters.empty.copyWith(categories: {'b'});

        final result = useCase(products, filters);

        expect(result, isEmpty);
        expect(identical(result, products), isFalse,
            reason: 'отфильтрованный результат — новый список');
      });

      test('все товары проходят фильтр → не тот же, но равный', () {
        final products = [
          makeProduct(id: 1, category: 'a'),
          makeProduct(id: 2, category: 'a'),
        ];
        final filters = ProductFilters.empty.copyWith(categories: {'a'});

        final result = useCase(products, filters);

        expect(result, hasLength(2));
        expect(identical(result, products), isFalse,
            reason: 'при активном фильтре создаётся новый список');
        expect(result, products, reason: 'но содержимое эквивалентно');
      });
    });
  });
}