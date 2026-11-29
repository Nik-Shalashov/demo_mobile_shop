import 'package:demo_mobile_shop/di/get_it_bridge.dart';
import 'package:demo_mobile_shop/domain/entities/cart.dart';
import 'package:demo_mobile_shop/domain/entities/product.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cart_notifier.g.dart';

@riverpod
class CartNotifier extends _$CartNotifier {
  @override
  Future<Cart> build() async {
    final getCart = ref.watch(getCartUseCaseProvider);
    return getCart();
  }

  Future<void> addProduct(Product product, {int quantity = 1}) async {
    final useCase = ref.read(addToCartUseCaseProvider);
    final updated = await useCase(product, quantity: quantity);
    state = AsyncData(updated);
  }

  Future<void> removeProduct(int productId) async {
    final useCase = ref.read(removeFromCartUseCaseProvider);
    final updated = await useCase(productId);
    state = AsyncData(updated);
  }

  Future<void> updateQuantity(int productId, int quantity) async {
    final useCase = ref.read(updateCartItemQuantityUseCaseProvider);
    final updated = await useCase(productId, quantity);
    state = AsyncData(updated);
  }

  Future<void> clear() async {
    final useCase = ref.read(clearCartUseCaseProvider);
    final updated = await useCase();
    state = AsyncData(updated);
  }

  Future<void> reload() async {
    ref.invalidateSelf();
    await future;
  }
}