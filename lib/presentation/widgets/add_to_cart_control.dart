import 'package:demo_mobile_shop/domain/entities/product.dart';
import 'package:demo_mobile_shop/presentation/cart/cart_derived_providers.dart';
import 'package:demo_mobile_shop/presentation/cart/cart_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

enum AddToCartControlSize { compact, full }

class AddToCartControl extends ConsumerWidget {
  final Product product;
  final AddToCartControlSize size;

  const AddToCartControl({
    super.key,
    required this.product,
    this.size = AddToCartControlSize.compact,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(productQuantityInCartProvider(product.id));

    if (quantity == 0) {
      return _buildAddButton(context, ref);
    }
    return _buildCounter(context, ref, quantity);
  }

  Widget _buildAddButton(BuildContext context, WidgetRef ref) {
    void onPressed() => _add(ref);

    switch (size) {
      case AddToCartControlSize.compact:
        return FilledButton.tonalIcon(
          onPressed: onPressed,
          icon: const Icon(Icons.add_shopping_cart, size: 16),
          label: const Text('В корзину', style: TextStyle(fontSize: 12)),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            minimumSize: const Size(0, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
        );

      case AddToCartControlSize.full:
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('В корзину'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        );
    }
  }

  Widget _buildCounter(BuildContext context, WidgetRef ref, int quantity) {
    switch (size) {
      case AddToCartControlSize.compact:
        return _buildCompactCounter(ref, quantity);

      case AddToCartControlSize.full:
        return _buildFullCounter(context, ref, quantity);
    }
  }

  Widget _buildCompactCounter(WidgetRef ref, int quantity) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _compactIconButton(
          icon: Icons.remove_circle_outline,
          onPressed: () => _decrement(ref, quantity),
          tooltip: 'Убрать',
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
        _compactIconButton(
          icon: Icons.add_circle_outline,
          onPressed: () => _add(ref),
          tooltip: 'Добавить',
        ),
      ],
    );
  }

  Widget _compactIconButton({
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildFullCounter(BuildContext context, WidgetRef ref, int quantity) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => _decrement(ref, quantity),
            icon: const Icon(Icons.remove),
            tooltip: 'Убрать',
            iconSize: 28,
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'В корзине',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                '$quantity',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: () => _add(ref),
            icon: const Icon(Icons.add),
            tooltip: 'Добавить',
            iconSize: 28,
          ),
        ],
      ),
    );
  }

  void _add(WidgetRef ref) {
    ref.read(cartProvider.notifier).addProduct(product);
  }

  void _decrement(WidgetRef ref, int currentQuantity) {
    ref.read(cartProvider.notifier).updateQuantity(product.id, currentQuantity - 1);
  }
}