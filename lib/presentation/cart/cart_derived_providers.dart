import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:demo_mobile_shop/presentation/cart/cart_notifier.dart';

final productQuantityInCartProvider = Provider.family<int, int>(
  (ref, productId) {
    final cart = ref.watch(cartProvider).value;
    if (cart == null) return 0;
    return cart.itemFor(productId)?.quantity ?? 0;
  },
);