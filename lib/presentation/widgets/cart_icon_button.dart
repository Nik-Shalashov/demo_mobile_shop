import 'package:demo_mobile_shop/presentation/cart/cart_notifier.dart';
import 'package:demo_mobile_shop/presentation/core/navigation/app_routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class CartIconButton extends ConsumerWidget {
  const CartIconButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(cartProvider).value?.totalQuantity ?? 0;

    return Badge.count(
      count: quantity,
      isLabelVisible: quantity > 0,
      child: IconButton(
        icon: const Icon(Icons.shopping_cart_outlined),
        tooltip: 'Корзина',
        onPressed: () => context.push(AppRoutes.cart),
      ),
    );
  }
}