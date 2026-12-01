import 'package:demo_mobile_shop/domain/entities/price_range.dart';
import 'package:test/test.dart';

void main() {
  group('PriceRange', () {
    // --- isEmpty ---

    group('isEmpty', () {
      test('true при отсутствии обеих границ', () {
        expect(const PriceRange().isEmpty, isTrue);
      });

      test('false при заданном min', () {
        expect(const PriceRange(min: 10).isEmpty, isFalse);
      });

      test('false при заданном max', () {
        expect(const PriceRange(max: 50).isEmpty, isFalse);
      });

      test('false при обеих границах', () {
        expect(const PriceRange(min: 10, max: 50).isEmpty, isFalse);
      });
    });

    // --- matches ---

    group('matches', () {
      group('без границ', () {
        test('любая цена проходит', () {
          const range = PriceRange();
          expect(range.matches(0), isTrue);
          expect(range.matches(100), isTrue);
          expect(range.matches(999999), isTrue);
        });
      });

      group('только min', () {
        test('цена равна min → проходит (включительно)', () {
          expect(const PriceRange(min: 10).matches(10), isTrue);
        });

        test('цена больше min → проходит', () {
          expect(const PriceRange(min: 10).matches(100), isTrue);
        });

        test('цена меньше min → не проходит', () {
          expect(const PriceRange(min: 10).matches(9.99), isFalse);
        });
      });

      group('только max', () {
        test('цена равна max → проходит (включительно)', () {
          expect(const PriceRange(max: 50).matches(50), isTrue);
        });

        test('цена меньше max → проходит', () {
          expect(const PriceRange(max: 50).matches(10), isTrue);
        });

        test('цена больше max → не проходит', () {
          expect(const PriceRange(max: 50).matches(50.01), isFalse);
        });
      });

      group('обе границы', () {
        test('цена в диапазоне → проходит', () {
          expect(const PriceRange(min: 10, max: 50).matches(30), isTrue);
        });

        test('цена на нижней границе → проходит', () {
          expect(const PriceRange(min: 10, max: 50).matches(10), isTrue);
        });

        test('цена на верхней границе → проходит', () {
          expect(const PriceRange(min: 10, max: 50).matches(50), isTrue);
        });

        test('цена ниже нижней границы → не проходит', () {
          expect(const PriceRange(min: 10, max: 50).matches(9.99), isFalse);
        });

        test('цена выше верхней границы → не проходит', () {
          expect(const PriceRange(min: 10, max: 50).matches(50.01), isFalse);
        });
      });

      group('перепутанные границы (min > max)', () {
        test('диапазон нормализуется — цена внутри проходит', () {
          const range = PriceRange(min: 50, max: 10);
          expect(range.matches(30), isTrue);
          expect(range.matches(10), isTrue);
          expect(range.matches(50), isTrue);
        });

        test('диапазон нормализуется — цена снаружи не проходит', () {
          const range = PriceRange(min: 50, max: 10);
          expect(range.matches(9), isFalse);
          expect(range.matches(51), isFalse);
        });
      });

      group('краевые случаи', () {
        test('цена 0 проходит без границ', () {
          expect(const PriceRange().matches(0), isTrue);
        });

        test('цена 0 проходит при min=0', () {
          expect(const PriceRange(min: 0).matches(0), isTrue);
        });

        test('цена 0 не проходит при min=1', () {
          expect(const PriceRange(min: 1).matches(0), isFalse);
        });

        test('min == max — проходит только точное значение', () {
          const range = PriceRange(min: 100, max: 100);
          expect(range.matches(100), isTrue);
          expect(range.matches(99.99), isFalse);
          expect(range.matches(100.01), isFalse);
        });
      });
    });

    // --- copyWith ---

    group('copyWith', () {
      test('изменяет min, сохраняет max', () {
        const original = PriceRange(min: 10, max: 50);
        final copy = original.copyWith(min: 20);

        expect(copy.min, 20);
        expect(copy.max, 50);
        expect(original.min, 10, reason: 'исходный не изменился');
      });

      test('изменяет max, сохраняет min', () {
        const original = PriceRange(min: 10, max: 50);
        final copy = original.copyWith(max: 100);

        expect(copy.min, 10);
        expect(copy.max, 100);
      });

      test('без аргументов возвращает эквивалентный объект', () {
        const original = PriceRange(min: 10, max: 50);
        final copy = original.copyWith();

        expect(copy, original);
      });

      test('clearMin обнуляет нижнюю границу', () {
        const original = PriceRange(min: 10, max: 50);
        final copy = original.copyWith(clearMin: true);

        expect(copy.min, isNull);
        expect(copy.max, 50);
      });

      test('clearMax обнуляет верхнюю границу', () {
        const original = PriceRange(min: 10, max: 50);
        final copy = original.copyWith(clearMax: true);

        expect(copy.min, 10);
        expect(copy.max, isNull);
      });

      test('clearMin перебивает min аргумент', () {
        const original = PriceRange(min: 10);
        final copy = original.copyWith(min: 20, clearMin: true);

        expect(copy.min, isNull);
      });
    });

    // --- == ---

    group('==', () {
      test('одинаковые значения → равны', () {
        expect(
          const PriceRange(min: 10, max: 50),
          const PriceRange(min: 10, max: 50),
        );
      });

      test('оба пустых → равны', () {
        expect(const PriceRange(), const PriceRange());
      });

      test('разный min → не равны', () {
        expect(
          const PriceRange(min: 10, max: 50),
          isNot(const PriceRange(min: 20, max: 50)),
        );
      });

      test('разный max → не равны', () {
        expect(
          const PriceRange(min: 10, max: 50),
          isNot(const PriceRange(min: 10, max: 100)),
        );
      });

      test('null vs значение → не равны', () {
        expect(
          const PriceRange(min: 10),
          isNot(const PriceRange()),
        );
      });

      test('сравнение с другим типом → false', () {
        expect(const PriceRange() == 'not a range', isFalse);
        expect(const PriceRange() == null, isFalse);
      });
    });

    // --- hashCode ---

    group('hashCode', () {
      test('равные объекты → одинаковый hashCode', () {
        const a = PriceRange(min: 10, max: 50);
        const b = PriceRange(min: 10, max: 50);
        expect(a.hashCode, b.hashCode);
      });

      test('разные объекты → разный hashCode (на практике)', () {
        const a = PriceRange(min: 10);
        const b = PriceRange(min: 20);
        expect(a.hashCode, isNot(b.hashCode));
      });
    });
  });
}