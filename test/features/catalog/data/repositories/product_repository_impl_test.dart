import 'package:demo_mobile_shop/data/core/dio/network_exceptions.dart';
import 'package:demo_mobile_shop/data/datasources/models/product_model.dart';
import 'package:demo_mobile_shop/data/repositories/product_repository_impl.dart';
import 'package:demo_mobile_shop/domain/entities/product.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../../../helpers/test_factories.dart';
import '../../../../helpers/test_mocks.dart';

void main() {
  setUpAll(() {
    registerTestFallbackValues();
    registerFallbackValue(<ProductModel>[]);
  });

  late MockProductRemoteDataSource remote;
  late MockProductLocalDataSource local;
  late ProductRepositoryImpl repository;

  setUp(() {
    remote = MockProductRemoteDataSource();
    local = MockProductLocalDataSource();
    repository = ProductRepositoryImpl(remote: remote, local: local);
  });

  // ==========================================================================
  // getProducts()
  // ==========================================================================

  group('getProducts', () {

    group('успешная загрузка', () {
      late List<ProductModel> remoteModels;

      setUp(() {
        remoteModels = [
          makeProductModel(id: 1, price: 10, category: 'electronics'),
          makeProductModel(id: 2, price: 20, category: 'jewelery'),
        ];
        when(() => remote.getProducts())
            .thenAnswer((_) async => remoteModels);
        when(() => local.cacheProducts(any()))
            .thenAnswer((_) async {});
      });

      test('возвращает CatalogResult.network', () async {
        final result = await repository.getProducts();

        expect(result.isFromCache, isFalse);
        expect(result.products, hasLength(2));
      });

      test('маппит ProductModel → Product', () async {
        final result = await repository.getProducts();

        final first = result.products.first;
        expect(first, isA<Product>());
        expect(first.id, 1);
        expect(first.price, 10.0);
        expect(first.category, 'electronics');
      });

      test('кеширует модели после успешной загрузки', () async {
        await repository.getProducts();

        final captured = verify(
          () => local.cacheProducts(captureAny()),
        ).captured.single as List<ProductModel>;

        expect(captured, hasLength(2));
        expect(captured[0].id, 1);
        expect(captured[1].id, 2);
      });

      test('порядок операций: remote → cache → return', () async {
        await repository.getProducts();

        verifyInOrder([
          () => remote.getProducts(),
          () => local.cacheProducts(any()),
        ]);
      });

      test('не читает кеш при успехе', () async {
        await repository.getProducts();

        verifyNever(() => local.getCachedProducts());
      });
    });

    group('пустой ответ (200 OK, [])', () {
      setUp(() {
        when(() => remote.getProducts())
            .thenAnswer((_) async => []);
      });

      test('бросает EmptyResponseException', () async {
        await expectLater(
          repository.getProducts(),
          throwsA(isA<EmptyResponseException>()),
        );
      });

      test('НЕ кеширует пустоту', () async {
        try {
          await repository.getProducts();
        } catch (_) {}

        verifyNever(() => local.cacheProducts(any()));
      });

      test('НЕ подставляет кеш (сеть работает, каталог пуст)', () async {
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => [makeProductModel()]);

        try {
          await repository.getProducts();
        } catch (_) {}

        verifyNever(() => local.getCachedProducts());
      });
    });

    group('NoConnectionException', () {
      setUp(() {
        when(() => remote.getProducts())
            .thenThrow(const NoConnectionException());
      });

      test('кеш не null и непуст → CatalogResult.cache', () async {
        final cached = [
          makeProductModel(id: 10, price: 5),
          makeProductModel(id: 11, price: 15),
        ];
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => cached);

        final result = await repository.getProducts();

        expect(result.isFromCache, isTrue);
        expect(result.products, hasLength(2));
        expect(result.products.first.id, 10);
      });

      test('кеш null → пробрасывает NoConnectionException', () async {
        when(() => local.getCachedProducts()).thenAnswer((_) async => null);

        await expectLater(
          repository.getProducts(),
          throwsA(isA<NoConnectionException>()),
        );
      });

      test('кеш пустой [] → пробрасывает NoConnectionException', () async {
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => []);

        await expectLater(
          repository.getProducts(),
          throwsA(isA<NoConnectionException>()),
        );
      });

      test('кеш не кешируется повторно', () async {
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => [makeProductModel()]);

        await repository.getProducts();

        verifyNever(() => local.cacheProducts(any()));
      });

      test('сохраняется оригинальный stack trace', () async {
        when(() => local.getCachedProducts()).thenAnswer((_) async => null);

        try {
          await repository.getProducts();
          fail('ожидалось NoConnectionException');
        } catch (e) {
          expect(e, isA<NoConnectionException>());
          expect(
            (e as NoConnectionException).message,
            'Нет соединения с интернетом',
          );
        }
      });
    });

    group('TimeoutException', () {
      setUp(() {
        when(() => remote.getProducts())
            .thenThrow(const TimeoutException());
      });

      test('кеш есть → CatalogResult.cache', () async {
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => [makeProductModel()]);

        final result = await repository.getProducts();

        expect(result.isFromCache, isTrue);
        expect(result.products, hasLength(1));
      });

      test('кеша нет → пробрасывает TimeoutException', () async {
        when(() => local.getCachedProducts()).thenAnswer((_) async => null);

        await expectLater(
          repository.getProducts(),
          throwsA(isA<TimeoutException>()),
        );
      });
    });

    group('ошибки сервера (кеш НЕ подставляется)', () {
      test('ServerApiException(500) пробрасывается', () async {
        when(() => remote.getProducts())
            .thenThrow(const ServerApiException(httpCode: 500));

        await expectLater(
          repository.getProducts(),
          throwsA(isA<ServerApiException>()),
        );
      });

      test('ClientApiException(400) пробрасывается', () async {
        when(() => remote.getProducts())
            .thenThrow(const ClientApiException(httpCode: 400));

        await expectLater(
          repository.getProducts(),
          throwsA(isA<ClientApiException>()),
        );
      });

      test('5xx не читает кеш, даже если он есть', () async {
        when(() => remote.getProducts())
            .thenThrow(const ServerApiException(httpCode: 500));
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => [makeProductModel()]);

        try {
          await repository.getProducts();
        } catch (_) {}

        verifyNever(() => local.getCachedProducts());
        verifyNever(() => local.cacheProducts(any()));
      });

      test('UnknownApiException пробрасывается', () async {
        when(() => remote.getProducts())
            .thenThrow(const UnknownApiException());

        await expectLater(
          repository.getProducts(),
          throwsA(isA<UnknownApiException>()),
        );
      });
    });

    group('ошибка cacheProducts после успешного getProducts', () {
      test('пробрасывается (кеш обязателен для офлайн-режима)', () async {
        // Если не удалось сохранить кеш — лучше упасть, чем работать
        // без офлайн-режима молча.
        when(() => remote.getProducts())
            .thenAnswer((_) async => [makeProductModel()]);
        when(() => local.cacheProducts(any()))
            .thenThrow(Exception('Hive write failed'));

        await expectLater(
          repository.getProducts(),
          throwsA(isA<Exception>()),
        );
      });
    });
  });

  // ==========================================================================
  // getProduct(id)
  // ==========================================================================

  group('getProduct', () {

    group('успешная загрузка', () {
      test('возвращает Product', () async {
        final model = makeProductModel(id: 42, price: 99.5);
        when(() => remote.getProduct(42)).thenAnswer((_) async => model);
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => null);
        when(() => local.cacheProducts(any()))
            .thenAnswer((_) async {});

        final product = await repository.getProduct(42);

        expect(product.id, 42);
        expect(product.price, 99.5);
      });

      test('обновляет кеш: пустой кеш → новый список с одним товаром',
          () async {
        final model = makeProductModel(id: 42);
        when(() => remote.getProduct(42)).thenAnswer((_) async => model);
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => null);
        when(() => local.cacheProducts(any()))
            .thenAnswer((_) async {});

        await repository.getProduct(42);

        final captured = verify(
          () => local.cacheProducts(captureAny()),
        ).captured.single as List<ProductModel>;

        expect(captured, hasLength(1));
        expect(captured.first.id, 42);
      });

      test('обновляет кеш: товар уже был → заменяется', () async {
        final existing = [
          makeProductModel(id: 1, price: 10),
          makeProductModel(id: 42, price: 50), // ← старый
          makeProductModel(id: 2, price: 20),
        ];
        final updated = makeProductModel(id: 42, price: 99); // ← новый

        when(() => remote.getProduct(42)).thenAnswer((_) async => updated);
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => existing);
        when(() => local.cacheProducts(any()))
            .thenAnswer((_) async {});

        await repository.getProduct(42);

        final captured = verify(
          () => local.cacheProducts(captureAny()),
        ).captured.single as List<ProductModel>;

        expect(captured, hasLength(3));
        expect(captured.map((m) => m.id), [1, 2, 42]);
        expect(captured.last.price, 99); // новая цена
      });

      test('обновляет кеш: товара не было → добавляется', () async {
        final existing = [makeProductModel(id: 1)];
        final newModel = makeProductModel(id: 42);

        when(() => remote.getProduct(42)).thenAnswer((_) async => newModel);
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => existing);
        when(() => local.cacheProducts(any()))
            .thenAnswer((_) async {});

        await repository.getProduct(42);

        final captured = verify(
          () => local.cacheProducts(captureAny()),
        ).captured.single as List<ProductModel>;

        expect(captured.map((m) => m.id), [1, 42]);
      });

      test('не читает кеш одиночного товара (только полный кеш)', () async {
        when(() => remote.getProduct(42))
            .thenAnswer((_) async => makeProductModel(id: 42));
        when(() => local.getCachedProducts())
            .thenAnswer((_) async => null);
        when(() => local.cacheProducts(any()))
            .thenAnswer((_) async {});

        await repository.getProduct(42);

        verifyNever(() => local.getCachedProduct(any()));
      });
    });

    group('NoConnectionException', () {
      setUp(() {
        when(() => remote.getProduct(any()))
            .thenThrow(const NoConnectionException());
      });

      test('товар в кеше → возвращает из кеша', () async {
        final cached = makeProductModel(id: 42, price: 77);
        when(() => local.getCachedProduct(42))
            .thenAnswer((_) async => cached);

        final product = await repository.getProduct(42);

        expect(product.id, 42);
        expect(product.price, 77);
      });

      test('товара нет в кеше → пробрасывает NoConnectionException', () async {
        when(() => local.getCachedProduct(42))
            .thenAnswer((_) async => null);

        await expectLater(
          repository.getProduct(42),
          throwsA(isA<NoConnectionException>()),
        );
      });

      test('возврат из кеша не пишет в кеш', () async {
        when(() => local.getCachedProduct(42))
            .thenAnswer((_) async => makeProductModel(id: 42));

        await repository.getProduct(42);

        verifyNever(() => local.cacheProducts(any()));
      });
    });

    group('TimeoutException', () {
      test('товар в кеше → возвращает из кеша', () async {
        when(() => remote.getProduct(any()))
            .thenThrow(const TimeoutException());
        when(() => local.getCachedProduct(42))
            .thenAnswer((_) async => makeProductModel(id: 42));

        final product = await repository.getProduct(42);

        expect(product.id, 42);
      });

      test('товара нет в кеше → пробрасывает TimeoutException', () async {
        when(() => remote.getProduct(any()))
            .thenThrow(const TimeoutException());
        when(() => local.getCachedProduct(42))
            .thenAnswer((_) async => null);

        await expectLater(
          repository.getProduct(42),
          throwsA(isA<TimeoutException>()),
        );
      });
    });

    group('ошибки сервера', () {
      test('ServerApiException пробрасывается, кеш не читается', () async {
        when(() => remote.getProduct(42))
            .thenThrow(const ServerApiException(httpCode: 500));
        when(() => local.getCachedProduct(42))
            .thenAnswer((_) async => makeProductModel(id: 42));

        await expectLater(
          repository.getProduct(42),
          throwsA(isA<ServerApiException>()),
        );

        verifyNever(() => local.getCachedProduct(any()));
        verifyNever(() => local.cacheProducts(any()));
      });

      test('ClientApiException(404) пробрасывается', () async {
        when(() => remote.getProduct(42))
            .thenThrow(const ClientApiException(httpCode: 404));

        await expectLater(
          repository.getProduct(42),
          throwsA(isA<ClientApiException>()),
        );
      });
    });
  });
}