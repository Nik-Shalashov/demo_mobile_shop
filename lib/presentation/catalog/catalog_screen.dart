import 'package:demo_mobile_shop/data/core/dio/network_exceptions.dart';
import 'package:demo_mobile_shop/domain/entities/product.dart';
import 'package:demo_mobile_shop/domain/entities/product_filters.dart';
import 'package:demo_mobile_shop/presentation/catalog/catalog_notifier.dart';
import 'package:demo_mobile_shop/presentation/catalog/catalog_state.dart';
import 'package:demo_mobile_shop/presentation/widgets/cart_icon_button.dart';
import 'package:demo_mobile_shop/presentation/widgets/catalog_filters_panel.dart';
import 'package:demo_mobile_shop/presentation/widgets/product_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogAsync = ref.watch(catalogProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Каталог'),
        actions: const [CartIconButton()],
      ),
      body: catalogAsync.when(
        loading: () => const _LoadingView(),
        error: (error, _) => _ErrorView(
          error: error,
          onRetry: () => ref.read(catalogProvider.notifier).refresh(),
        ),
        data: (state) => _CatalogContent(state: state),
      ),
    );
  }
}

class _CatalogContent extends ConsumerWidget {
  final CatalogState state;

  const _CatalogContent({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(catalogProvider.notifier);

    return Column(
      children: [
        if (state.isFromCache) const _OfflineBanner(),
        CatalogFiltersPanel(
          availableCategories: state.availableCategories,
          currentFilters: state.filters,
          minPossiblePrice: state.minPrice,
          maxPossiblePrice: state.maxPrice,
          onChanged: notifier.applyFilters,
          onReset: notifier.resetFilters,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: notifier.refresh,
            child: state.filteredProducts.isEmpty
                ? _EmptyFilteredView(
                    filters: state.filters,
                    onReset: notifier.resetFilters,
                    onRefresh: notifier.refresh,
                  )
                : _ProductGrid(products: state.filteredProducts),
          ),
        ),
      ],
    );
  }
}

class _ProductGrid extends StatelessWidget {
  final List<Product> products;

  const _ProductGrid({required this.products});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = (constraints.maxWidth / 180).floor().clamp(2, 5);

        return GridView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(8),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 0.55,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) => ProductCard(product: products[index]),
        );
      },
    );
  }
}

class _EmptyFilteredView extends StatelessWidget {
  final ProductFilters filters;
  final VoidCallback onReset;
  final Future<void> Function() onRefresh;

  const _EmptyFilteredView({
    required this.filters,
    required this.onReset,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    filters.isActive
                        ? Icons.filter_alt_off_outlined
                        : Icons.inventory_2_outlined,
                    size: 64,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    filters.isActive
                        ? 'Ничего не найдено'
                        : 'Каталог пуст',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    filters.isActive
                        ? 'Попробуйте изменить фильтры'
                        : 'Потяните вниз, чтобы обновить',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  if (filters.isActive)
                    FilledButton.tonal(
                      onPressed: onReset,
                      child: const Text('Сбросить фильтры'),
                    )
                  else
                    FilledButton.tonal(
                      onPressed: onRefresh,
                      child: const Text('Обновить'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 18,
              color: theme.colorScheme.onTertiaryContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Нет соединения. Показаны сохранённые товары.',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onTertiaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Загрузка каталога...'),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, title, description) = _describe(error);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }

  (IconData, String, String) _describe(Object error) {
    return switch (error) {
      NoConnectionException() => (
          Icons.wifi_off,
          'Нет соединения',
          'Проверьте подключение к интернету и попробуйте снова.',
        ),
      TimeoutException() => (
          Icons.hourglass_empty,
          'Сервер не отвечает',
          'Превышено время ожидания. Попробуйте повторить запрос.',
        ),
      ServerApiException(:final httpCode) => (
          Icons.error_outline,
          'Ошибка сервера ($httpCode)',
          'На сервере произошла ошибка. Попробуйте позже.',
        ),
      ClientApiException(:final httpCode) => (
          Icons.bug_report_outlined,
          'Ошибка запроса ($httpCode)',
          'Запрос отклонён сервером. Попробуйте обновить данные.',
        ),
      EmptyResponseException() => (
          Icons.inventory_2_outlined,
          'Пустой каталог',
          'Сервер вернул пустой список товаров.',
        ),
      _ => (
          Icons.help_outline,
          'Неизвестная ошибка',
          'Что-то пошло не так. Попробуйте повторить.',
        ),
    };
  }
}