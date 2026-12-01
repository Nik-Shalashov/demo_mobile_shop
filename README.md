# Demo Mobile Shop

Тестовое задание: каталог товаров с корзиной и оформлением заказа.
Работает онлайн и офлайн (кеш каталога + корзина в Hive), данные — с
[FakeStoreAPI](https://fakestoreapi.com).

## Стек и почему такой

**Flutter 3.x + Dart 3.** Android — целевая платформа по ТЗ.

**Riverpod (с кодогенерацией).** Bloc знаю, но здесь он избыточен:
асинхронна только загрузка каталога, корзина и чек-аут — синхронные
операции. Provider — предыдущее поколение, без типобезопасности и
`AsyncValue`. Riverpod даёт:
- ошибки типов и забытые провайдеры ловятся на компиляции;
- `AsyncValue<T>` — Loading/Data/Error из коробки;
- `Provider.family` — точечная реактивность (`productQuantityInCartProvider(id)`);
- `ProviderContainer.overrides` для тестов — как `@HiltAndroidTest`, но в одну строку.

**get_it + мост к Riverpod.** `get_it` управляет зависимостями
(репозитории, use cases), Riverpod — состоянием. Тонкие провайдеры-обёртки
в `get_it_bridge.dart` — единственная точка пересечения. В тестах `get_it`
не участвует вообще.

**Dio + Retrofit.** Dio — из-за интерцепторов и структурированных
`DioException` (нужно для 5 типов ошибок из ТЗ). Retrofit — декларативные
HTTP-методы без ручного парсинга.

**Hive CE.** `shared_preferences` не подходит для списка товаров, `drift` —
избыточен для 20 товаров и корзины (ещё один кодогенератор + миграции).
`hive_ce` — активно поддерживаемый форк заброшенного `hive`, API идентичен,
сериализация через уже готовый `json_serializable`.

**go_router.** Официальное решение Flutter-команды. Декларативные маршруты,
guards (`/checkout` с пустой корзиной → `/cart`), передача объектов через
`extra` без повторных запросов. Router — Riverpod-провайдер, guard читает
состояние корзины без `BuildContext`-хаков.

## Архитектура

Clean Architecture:
lib/
├── domain/ # entities, repository services, usecases
├── data/ # core, datasources, repositories
└── presentation/ # cart, checkout, core, details, widgets


`domain` не знает о Flutter, Hive, HTTP. `data` импортирует domain, но не
наоборот.

**Отдельный `CatalogState`, но `Cart` без обёртки.** `CatalogState` —
композиция из 5 полей (allProducts, filteredProducts, categories, filters,
isFromCache). `Cart` уже готовая сущность, всё нужное внутри — оборачивать
в `CartState { Cart cart }` смысла нет.

**5 типов ошибок** из ТЗ (`NoConnection`, `Timeout`, `5xx`, `4xx`, `Empty`)
живут в `NetworkException` (sealed). `ErrorsInterceptor` превращает
`DioException` → `NetworkException`, `DioUnwrapper` достаёт её в
Retrofit-методах. UI рендерит по типу через `switch`.

## Что сделано

- **Каталог:** загрузка, Loading/Error/Empty/Success, кнопка «Повторить»,
  фильтры по категории (FilterChip) и цене (RangeSlider), локальная
  фильтрация, «Сбросить».
- **Карточка товара:** большое изображение, описание, рейтинг, кнопка
  «В корзину» → `− N +` с индикацией.
- **Корзина:** add/remove/±, пересчёт суммы, сохраняется в Hive между
  запусками, пустое состояние с переходом в каталог.
- **Чек-аут:** форма (имя, email, телефон, адрес), валидация, ошибки
  под полями после `onBlur`, кнопка «Оформить» disabled при невалидной
  форме, экран успеха с локально сгенерированным номером (`DDMM-XXXXX`),
  корзина очищается после успеха.
- **Офлайн:** каталог кешируется при успехе, без сети — кеш + плашка
  «Нет соединения», корзина работает всегда, автообновление каталога при
  восстановлении сети (`networkStatusStreamProvider` + `ref.listen` в
  `CatalogNotifier`).
- **5 типов ошибок** с разными сообщениями и иконками.

## Тесты

`mocktail` (zero-codegen). Покрыто:

- **Unit:** `Cart`, `CartItem`, `PriceRange`, `ProductFilters`,
  `CheckoutForm` — без моков, чистая логика.
- **Use cases:** `PlaceOrderUseCase` (успех / пустая корзина / сетевая
  ошибка + проверка порядка через `verifyInOrder`), `ProductRepositoryImpl`
  (успех / пустой ответ / `NoConnection`+кеш / `5xx` без fallback).
- **Riverpod:** `CatalogNotifier`, `CartNotifier`, `CheckoutNotifier`
  через `ProviderContainer.overrides`.
- **Widget:** `CatalogScreen` — Loading / Error (все 5 типов) / Success /
  Empty / Offline.

## Что не сделал / где сомневался
- Локализация. Формат даты на экране успеха захардкожен, цены — $ без
учёта локали, склонения штук/штуки/штука — простая функция на 3 формы.
Доделывал бы через intl + ARB. Сейчас не сделал: ТЗ не требует, а вес
и сложность ради одной фразы — не оправданы.

- Deep links. /catalog/product/:id и /checkout/success принимают
данные через extra. При холодном старте по URL extra == null —
показывается _ExtraMissingScreen. GetProductUseCase готов и
зарегистрирован в DI, но не используется. Доделывал бы через
ProductDetailNotifier (family) — при появлении шеринга.

- Hive-обёртки без unit-тестов. ProductLocalDataSourceImpl и
CartLocalDataSourceImpl покрыты косвенно (через репозиторий с моками и
widget-тест в офлайне). Отдельный тест = тестирование Hive, а не своего
кода. В CI — flaky из-за файловой системы.

- connectivity_plus ≠ реальный интернет. Пакет сообщает про сетевой
интерфейс, а не про доступ к серверу. Captive portal (Wi-Fi в аэропорту)
покажет «онлайн», но запросы упадут. В текущем коде это не баг:
плашка офлайна строится по isFromCache (факт «запрос упал»), а
connectivity_plus — только триггер «попробуй перезагрузить».
Доделывал бы через ReachabilityService с ping/pong на лёгкий endpoint.

- CheckoutNotifier auto-dispose — форма не сохраняется. Ушёл с
экрана и вернулся — форма пустая. Осознанно: PII (имя, телефон, адрес)
не копим в памяти. Доделывал бы через keepAlive + шифрование.

- refreshListenable в роутере не настроен. Guard /checkout
срабатывает при навигации, но не реактивно. В текущем UI сценарий
недостижим (нельзя очистить корзину с /checkout). Доделывал бы через
GoRouterRefreshStream(ref.watch(cartProvider.stream)) при появлении
второго окна / фоновой синхронизации.

- go_router_builder не использован. Type-safe маршруты через
кодогенерацию дают плюс, но: четвёртый кодогенератор поверх
json_serializable, retrofit_generator, riverpod_generator; для
extra всё равно as Product?; на 6 маршрутов не окупается. Добавлю
при росте до 20+.
