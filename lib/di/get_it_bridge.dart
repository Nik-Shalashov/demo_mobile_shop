import 'package:demo_mobile_shop/di/injection.dart';
import 'package:demo_mobile_shop/domain/services/network_status_service.dart';
import 'package:demo_mobile_shop/domain/usecases/add_to_cart_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/clear_cart_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/filter_products_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/get_cart_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/get_categories_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/get_products_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/place_order_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/remove_from_cart_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/update_cart_item_quantity_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final getProductsUseCaseProvider = Provider<GetProductsUseCase>((ref) {
  return getIt<GetProductsUseCase>();
});

final getCategoriesUseCaseProvider = Provider<GetCategoriesUseCase>((ref) {
  return getIt<GetCategoriesUseCase>();
});

final filterProductsUseCaseProvider = Provider<FilterProductsUseCase>((ref) {
  return getIt<FilterProductsUseCase>();
});

final getCartUseCaseProvider = Provider<GetCartUseCase>((ref) {
  return getIt<GetCartUseCase>();
});
final addToCartUseCaseProvider = Provider<AddToCartUseCase>((ref) {
  return getIt<AddToCartUseCase>();
});
final removeFromCartUseCaseProvider = Provider<RemoveFromCartUseCase>((ref) {
  return getIt<RemoveFromCartUseCase>();
});
final updateCartItemQuantityUseCaseProvider =
    Provider<UpdateCartItemQuantityUseCase>((ref) {
  return getIt<UpdateCartItemQuantityUseCase>();
});
final clearCartUseCaseProvider = Provider<ClearCartUseCase>((ref) {
  return getIt<ClearCartUseCase>();
});

final placeOrderUseCaseProvider = Provider<PlaceOrderUseCase>((ref) {
  return getIt<PlaceOrderUseCase>();
});

final networkStatusServiceProvider = Provider<NetworkStatusService>((ref) {
  return getIt<NetworkStatusService>();
});

final networkStatusStreamProvider = StreamProvider<bool>((ref) {
  return ref.watch(networkStatusServiceProvider).onStatusChanged;
});