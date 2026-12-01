import 'package:demo_mobile_shop/domain/entities/checkout_field.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_form.dart';
import 'package:test/test.dart';

void main() {
  group('CheckoutForm', () {
    // --- empty ---

    group('empty', () {
      test('все поля пустые', () {
        expect(CheckoutForm.empty.name, '');
        expect(CheckoutForm.empty.email, '');
        expect(CheckoutForm.empty.phone, '');
        expect(CheckoutForm.empty.address, '');
      });

      test('невалиден', () {
        expect(CheckoutForm.empty.isValid, isFalse);
      });

      test('все 4 поля с ошибками', () {
        expect(CheckoutForm.empty.errors, hasLength(4));
        expect(
          CheckoutForm.empty.errors.keys,
          containsAll([
            CheckoutField.name,
            CheckoutField.email,
            CheckoutField.phone,
            CheckoutField.address,
          ]),
        );
      });
    });

    // --- nameError ---

    group('nameError', () {
      test('пустое имя → ошибка', () {
        const form = CheckoutForm();
        expect(form.nameError, 'Введите имя');
      });

      test('имя из пробелов → ошибка (trim)', () {
        const form = CheckoutForm(name: '   ');
        expect(form.nameError, 'Введите имя');
      });

      test('односимвольное имя → валидно', () {
        const form = CheckoutForm(name: 'Я');
        expect(form.nameError, isNull);
      });

      test('нормальное имя → валидно', () {
        const form = CheckoutForm(name: 'Иван Иванов');
        expect(form.nameError, isNull);
      });

      test('имя с пробелами по краям → валидно', () {
        const form = CheckoutForm(name: '  Иван  ');
        expect(form.nameError, isNull);
      });
    });

    // --- emailError ---

    group('emailError', () {
      test('пустой email → ошибка «Введите email»', () {
        const form = CheckoutForm();
        expect(form.emailError, 'Введите email');
      });

      test('email из пробелов → ошибка «Введите email»', () {
        const form = CheckoutForm(email: '   ');
        expect(form.emailError, 'Введите email');
      });

      group('валидные email', () {
        const validEmails = [
          'user@example.com',
          'first.last@example.com',
          'first.last+tag@example.com',
          'user_name@example.com',
          'user-name@sub.example.co.uk',
          'USER@EXAMPLE.COM',
          'a@b.co',
          '123@456.com',
          'user%test@example.com',
        ];

        for (final email in validEmails) {
          test('"$email" валиден', () {
            final form = CheckoutForm(email: email);
            expect(form.emailError, isNull, reason: 'ожидался валидный email');
          });
        }
      });

      group('невалидные email', () {
        const invalidEmails = [
          'not-an-email',
          'user@',
          'user@@example.com',
          'user@example',
          'user@.com',
          '@example.com',
          'user@example.',
          'user @example.com',
          'user@exam ple.com',
        ];

        for (final email in invalidEmails) {
          test('"$email" невалиден', () {
            final form = CheckoutForm(email: email);
            expect(form.emailError, 'Некорректный email',
                reason: 'ожидался невалидный email');
          });
        }
      });

      test('email с пробелами по краям → валиден (trim)', () {
        const form = CheckoutForm(email: '  user@example.com  ');
        expect(form.emailError, isNull);
      });
    });

    // --- phoneError ---

    group('phoneError', () {
      test('пустой телефон → ошибка «Введите телефон»', () {
        const form = CheckoutForm();
        expect(form.phoneError, 'Введите телефон');
      });

      test('телефон из пробелов → ошибка «Введите телефон»', () {
        const form = CheckoutForm(phone: '   ');
        expect(form.phoneError, 'Введите телефон');
      });

      group('валидные форматы (>= 10 цифр)', () {
        const validPhones = [
          '9991234567',
          '89991234567',
          '+79991234567',
          '+7 (999) 123-45-67',
          '8 999 123 45 67',
          '+7(999)1234567',
          '999-123-45-67',
        ];

        for (final phone in validPhones) {
          test('"$phone" валиден', () {
            final form = CheckoutForm(phone: phone);
            expect(form.phoneError, isNull, reason: 'ожидался валидный телефон');
          });
        }
      });

      group('невалидные форматы (< 10 цифр)', () {
        const invalidPhones = [
          '12345',
          '+7 (999) 123-45',
          '123456789',
          'abc',
          '+',
          '( ) - -',
        ];

        for (final phone in invalidPhones) {
          test('"$phone" невалиден', () {
            final form = CheckoutForm(phone: phone);
            expect(form.phoneError, contains('10'),
                reason: 'ожидалась ошибка про минимум 10 цифр');
          });
        }
      });

      test('ровно 10 цифр — граница валидности', () {
        const form = CheckoutForm(phone: '1234567890');
        expect(form.phoneError, isNull);
      });

      test('9 цифр — граница невалидности', () {
        const form = CheckoutForm(phone: '123456789');
        expect(form.phoneError, isNotNull);
      });

      test('телефон с пробелами по краям → валиден (trim)', () {
        const form = CheckoutForm(phone: '  +7 999 123 45 67  ');
        expect(form.phoneError, isNull);
      });
    });

    // --- addressError ---

    group('addressError', () {
      test('пустой адрес → ошибка', () {
        const form = CheckoutForm();
        expect(form.addressError, 'Введите адрес');
      });

      test('адрес из пробелов → ошибка (trim)', () {
        const form = CheckoutForm(address: '   ');
        expect(form.addressError, 'Введите адрес');
      });

      test('односимвольный адрес → валиден (по ТЗ минимальной длины нет)', () {
        const form = CheckoutForm(address: 'X');
        expect(form.addressError, isNull);
      });

      test('нормальный адрес → валиден', () {
        const form = CheckoutForm(address: 'г. Москва, ул. Ленина, д. 1');
        expect(form.addressError, isNull);
      });
    });

    // --- errors ---

    group('errors', () {
      test('валидная форма → пустая map', () {
        const form = CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '+7 (999) 123-45-67',
          address: 'г. Москва, ул. Ленина, д. 1',
        );

        expect(form.errors, isEmpty);
      });

      test('только имя невалидно → одна ошибка', () {
        const form = CheckoutForm(
          email: 'user@example.com',
          phone: '+7 (999) 123-45-67',
          address: 'г. Москва',
        );

        expect(form.errors, hasLength(1));
        expect(form.errors[CheckoutField.name], 'Введите имя');
        expect(form.errors.containsKey(CheckoutField.email), isFalse);
        expect(form.errors.containsKey(CheckoutField.phone), isFalse);
        expect(form.errors.containsKey(CheckoutField.address), isFalse);
      });

      test('все поля невалидны → 4 ошибки', () {
        expect(CheckoutForm.empty.errors, hasLength(4));
      });

      test('каждое невалидное поле представлено своим ключом', () {
        const form = CheckoutForm(
          name: 'Иван',
          email: 'invalid',
          phone: '12345',
          address: 'Москва',
        );

        expect(form.errors, hasLength(2));
        expect(form.errors[CheckoutField.email], 'Некорректный email');
        expect(form.errors[CheckoutField.phone], contains('10'));
      });
    });

    // --- isValid ---

    group('isValid', () {
      test('пустая форма → false', () {
        expect(CheckoutForm.empty.isValid, isFalse);
      });

      test('валидная форма → true', () {
        const form = CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '+7 (999) 123-45-67',
          address: 'г. Москва, ул. Ленина, д. 1',
        );

        expect(form.isValid, isTrue);
      });

      test('одно поле невалидно → false', () {
        const form = CheckoutForm(
          name: 'Иван',
          email: 'not-an-email',
          phone: '+7 (999) 123-45-67',
          address: 'г. Москва',
        );

        expect(form.isValid, isFalse);
      });

      test('isValid согласован с errors.isEmpty', () {
        const validForm = CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '+7 (999) 123-45-67',
          address: 'г. Москва',
        );

        expect(validForm.isValid, validForm.errors.isEmpty);
        expect(CheckoutForm.empty.isValid, CheckoutForm.empty.errors.isEmpty);
      });
    });

    // --- copyWith ---

    group('copyWith', () {
      test('изменяет одно поле, остальные сохраняет', () {
        const original = CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '1234567890',
          address: 'Москва',
        );

        final copy = original.copyWith(name: 'Пётр');

        expect(copy.name, 'Пётр');
        expect(copy.email, 'user@example.com');
        expect(copy.phone, '1234567890');
        expect(copy.address, 'Москва');
      });

      test('не мутирует исходный объект', () {
        const original = CheckoutForm(name: 'Иван');
        final copy = original.copyWith(name: 'Пётр');

        expect(original.name, 'Иван', reason: 'исходный не изменился');
        expect(copy.name, 'Пётр');
      });

      test('без аргументов возвращает эквивалентный объект', () {
        const original = CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '1234567890',
          address: 'Москва',
        );
        final copy = original.copyWith();

        expect(copy, original);
        expect(identical(copy, original), isFalse);
      });

      test('изменение поля влияет на валидность', () {
        const validForm = CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '1234567890',
          address: 'Москва',
        );
        expect(validForm.isValid, isTrue);

        final brokenForm = validForm.copyWith(email: 'invalid');
        expect(brokenForm.isValid, isFalse);
      });
    });

    // --- == ---

    group('==', () {
      test('все поля равны → объекты равны', () {
        const a = CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '1234567890',
          address: 'Москва',
        );
        const b = CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '1234567890',
          address: 'Москва',
        );

        expect(a, b);
      });

      test('разное имя → не равны', () {
        const a = CheckoutForm(name: 'Иван');
        const b = CheckoutForm(name: 'Пётр');
        expect(a, isNot(b));
      });

      test('разный email → не равны', () {
        const a = CheckoutForm(email: 'a@example.com');
        const b = CheckoutForm(email: 'b@example.com');
        expect(a, isNot(b));
      });

      test('разный телефон → не равны', () {
        const a = CheckoutForm(phone: '1234567890');
        const b = CheckoutForm(phone: '0987654321');
        expect(a, isNot(b));
      });

      test('разный адрес → не равны', () {
        const a = CheckoutForm(address: 'Москва');
        const b = CheckoutForm(address: 'Питер');
        expect(a, isNot(b));
      });

      test('сравнение с другим типом → false', () {
        expect(CheckoutForm.empty == 'not a form', isFalse);
        expect(CheckoutForm.empty == null, isFalse);
      });
    });

    // --- hashCode ---

    group('hashCode', () {
      test('равные формы → одинаковый hashCode', () {
        const a = CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '1234567890',
          address: 'Москва',
        );
        const b = CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '1234567890',
          address: 'Москва',
        );

        expect(a.hashCode, b.hashCode);
      });

      test('разные формы → разный hashCode (на практике)', () {
        const a = CheckoutForm(name: 'Иван');
        const b = CheckoutForm(name: 'Пётр');

        expect(a.hashCode, isNot(b.hashCode));
      });
    });

    // --- Интеграционные сценарии ---

    group('интеграционные сценарии', () {
      test('постепенное заполнение формы', () {
        var form = CheckoutForm.empty;
        expect(form.isValid, isFalse);

        form = form.copyWith(name: 'Иван');
        expect(form.isValid, isFalse);

        form = form.copyWith(email: 'user@example.com');
        expect(form.isValid, isFalse);

        form = form.copyWith(phone: '+7 (999) 123-45-67');
        expect(form.isValid, isFalse);

        form = form.copyWith(address: 'Москва');
        expect(form.isValid, isTrue, reason: 'последнее поле заполнено');
      });

      test('редактирование валидной формы ломает валидность', () {
        var form = const CheckoutForm(
          name: 'Иван',
          email: 'user@example.com',
          phone: '1234567890',
          address: 'Москва',
        );
        expect(form.isValid, isTrue);

        form = form.copyWith(email: 'broken');
        expect(form.isValid, isFalse);
        expect(form.errors[CheckoutField.email], 'Некорректный email');
      });
    });
  });
}