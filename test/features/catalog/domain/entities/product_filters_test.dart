import 'package:demo_mobile_shop/domain/entities/price_range.dart';
import 'package:demo_mobile_shop/domain/entities/product_filters.dart';
import 'package:test/test.dart';

void main() {
  group('ProductFilters', () {
    // --- empty и isActive ---

    group('empty и isActive', () {
      test('empty неактивен', () {
        expect(ProductFilters.empty.isActive, isFalse);
      });

      test('фильтр по категории активен', () {
        final filters = ProductFilters.empty.copyWith(
          categories: {'electronics'},
        );
        expect(filters.isActive, isTrue);
      });

      test('фильтр по цене активен', () {
        final filters = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(min: 10),
        );
        expect(filters.isActive, isTrue);
      });

      test('оба фильтра вместе — активен', () {
        final filters = ProductFilters.empty.copyWith(
          categories: {'electronics'},
          priceRange: const PriceRange(min: 10, max: 100),
        );
        expect(filters.isActive, isTrue);
      });

      test('пустой PriceRange не делает фильтр активным', () {
        final filters = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(),
        );
        expect(filters.isActive, isFalse);
      });

      test('пустой Set категорий не делает фильтр активным', () {
        final filters = ProductFilters.empty.copyWith(
          categories: {},
        );
        expect(filters.isActive, isFalse);
      });
    });

    // --- copyWith ---

    group('copyWith', () {
      test('заменяет categories', () {
        final original = ProductFilters.empty.copyWith(
          categories: {'electronics'},
        );
        final copy = original.copyWith(categories: {'jewelery'});

        expect(copy.categories, {'jewelery'});
        expect(original.categories, {'electronics'}, reason: 'исходный не изменился');
      });

      test('заменяет priceRange', () {
        final original = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(min: 10),
        );
        final copy = original.copyWith(
          priceRange: const PriceRange(min: 20, max: 100),
        );

        expect(copy.priceRange, const PriceRange(min: 20, max: 100));
        expect(original.priceRange, const PriceRange(min: 10));
      });

      test('без аргументов возвращает эквивалентный объект', () {
        final original = ProductFilters.empty.copyWith(
          categories: {'electronics'},
          priceRange: const PriceRange(min: 10),
        );
        final copy = original.copyWith();

        expect(copy, original);
        expect(identical(copy, original), isFalse);
      });
    });

    // --- == (важно: Set-сравнение) ---

    group('==', () {
      test('пустые фильтры равны', () {
        expect(
          ProductFilters.empty,
          const ProductFilters(
            categories: {},
            priceRange: PriceRange(),
          ),
        );
      });

      test('одинаковые категории в одном порядке → равны', () {
        final a = ProductFilters.empty.copyWith(categories: {'a', 'b', 'c'});
        final b = ProductFilters.empty.copyWith(categories: {'a', 'b', 'c'});

        expect(a, b);
      });

      test('одинаковые категории в разном порядке → равны', () {
        // Ключевое: Set не упорядочен, `==` должен сравнивать по содержимому.
        final a = ProductFilters.empty.copyWith(categories: {'a', 'b', 'c'});
        final b = ProductFilters.empty.copyWith(categories: {'c', 'a', 'b'});

        expect(a, b);
      });

      test('разный набор категорий → не равны', () {
        final a = ProductFilters.empty.copyWith(categories: {'a', 'b'});
        final b = ProductFilters.empty.copyWith(categories: {'a', 'c'});

        expect(a, isNot(b));
      });

      test('разное количество категорий → не равны', () {
        final a = ProductFilters.empty.copyWith(categories: {'a'});
        final b = ProductFilters.empty.copyWith(categories: {'a', 'b'});

        expect(a, isNot(b));
      });

      test('разный priceRange → не равны', () {
        final a = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(min: 10),
        );
        final b = ProductFilters.empty.copyWith(
          priceRange: const PriceRange(min: 20),
        );

        expect(a, isNot(b));
      });

      test('сравнение с другим типом → false', () {
        expect(ProductFilters.empty == 'not filters', isFalse);
        expect(ProductFilters.empty == null, isFalse);
      });
    });

    // --- hashCode (важно: hashAllUnordered) ---

    group('hashCode', () {
      test('равные объекты → одинаковый hashCode', () {
        final a = ProductFilters.empty.copyWith(
          categories: {'x', 'y'},
          priceRange: const PriceRange(min: 10),
        );
        final b = ProductFilters.empty.copyWith(
          categories: {'x', 'y'},
          priceRange: const PriceRange(min: 10),
        );

        expect(a.hashCode, b.hashCode);
      });

      test('одинаковые категории в разном порядке → одинаковый hashCode', () {
        // Ключевое: `Object.hashAllUnordered` должен давать одинаковый
        // хэш для {a, b, c} и {c, b, a}. Если кто-то заменит на
        // `Object.hashAll` (упорядоченный) — этот тест упадёт.
        final a = ProductFilters.empty.copyWith(categories: {'a', 'b', 'c'});
        final b = ProductFilters.empty.copyWith(categories: {'c', 'b', 'a'});

        expect(a.hashCode, b.hashCode);
      });

      test('разные фильтры → разный hashCode (на практике)', () {
        final a = ProductFilters.empty.copyWith(categories: {'a'});
        final b = ProductFilters.empty.copyWith(categories: {'b'});

        expect(a.hashCode, isNot(b.hashCode));
      });
    });

    // --- Работа в Set ---

    group('работа в Set', () {
      test('равные фильтры схлопываются, даже с разным порядком категорий', () {
        final set = {
          ProductFilters.empty.copyWith(categories: {'a', 'b'}),
          ProductFilters.empty.copyWith(categories: {'b', 'a'}),
        };

        expect(set, hasLength(1));
      });

      test('разные фильтры — разные элементы', () {
        final set = {
          ProductFilters.empty.copyWith(categories: {'a'}),
          ProductFilters.empty.copyWith(categories: {'b'}),
        };

        expect(set, hasLength(2));
      });
    });
  });
}