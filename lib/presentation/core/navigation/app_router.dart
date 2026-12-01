import 'package:demo_mobile_shop/domain/entities/order_result.dart';
import 'package:demo_mobile_shop/domain/entities/product.dart';
import 'package:demo_mobile_shop/presentation/cart/cart_notifier.dart';
import 'package:demo_mobile_shop/presentation/cart/cart_screen.dart';
import 'package:demo_mobile_shop/presentation/catalog/catalog_screen.dart';
import 'package:demo_mobile_shop/presentation/checkout/checkout_screen.dart';
import 'package:demo_mobile_shop/presentation/checkout/order_success_screen.dart';
import 'package:demo_mobile_shop/presentation/core/navigation/app_routes.dart';
import 'package:demo_mobile_shop/presentation/details/product_detail_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.catalog,
    routes: [
      GoRoute(
        path: AppRoutes.catalog,
        builder: (context, state) => const CatalogScreen(),
        routes: [
          GoRoute(
            path: AppRoutes.productDetailTemplate,
            builder: (context, state) {
              final product = state.extra as Product?;
              if (product == null) {
                return const _ExtraMissingScreen(
                  message: 'Товар не найден. Вернитесь в каталог.',
                );
              }
              return ProductDetailScreen(product: product);
            },
          ),
        ],
      ),

      GoRoute(
        path: AppRoutes.cart,
        builder: (context, state) => const CartScreen(),
      ),

      GoRoute(
        path: AppRoutes.checkout,
        redirect: (context, state) {
          if (state.matchedLocation != AppRoutes.checkout) return null;

          final cart = ref.read(cartProvider).value;
          if (cart == null || cart.isEmpty) return AppRoutes.cart;
          return null;
        },
        builder: (context, state) => const CheckoutScreen(),
        routes: [
          GoRoute(
            path: 'success',
            builder: (context, state) {
              final result = state.extra as OrderResult?;
              if (result == null) {
                return const _ExtraMissingScreen(
                  message: 'Заказ не найден. Вернитесь в каталог.',
                );
              }
              return OrderSuccessScreen(result: result);
            },
          ),
        ],
      ),
    ],
  );
});

class _ExtraMissingScreen extends StatelessWidget {
  final String message;
  const _ExtraMissingScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ошибка')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go(AppRoutes.catalog),
                child: const Text('В каталог'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
