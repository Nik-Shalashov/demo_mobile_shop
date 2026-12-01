import 'package:demo_mobile_shop/data/datasources/local/cart_local_datasource.dart';
import 'package:demo_mobile_shop/data/datasources/local/product_local_datasource.dart';
import 'package:demo_mobile_shop/data/datasources/models/create_cart_request_model.dart';
import 'package:demo_mobile_shop/data/datasources/remote/product_remote_data_source.dart';
import 'package:demo_mobile_shop/domain/entities/cart.dart';
import 'package:demo_mobile_shop/domain/entities/cart_item.dart';
import 'package:demo_mobile_shop/domain/entities/product.dart';
import 'package:demo_mobile_shop/domain/entities/product_filters.dart';
import 'package:demo_mobile_shop/domain/repositories/cart_repository.dart';
import 'package:demo_mobile_shop/domain/repositories/checkout_repository.dart';
import 'package:demo_mobile_shop/domain/repositories/product_repository.dart';
import 'package:demo_mobile_shop/domain/services/order_number_generator.dart';
import 'package:demo_mobile_shop/domain/usecases/add_to_cart_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/clear_cart_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/filter_products_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/get_cart_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/get_categories_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/get_products_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/place_order_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/remove_from_cart_usecase.dart';
import 'package:demo_mobile_shop/domain/usecases/update_cart_item_quantity_usecase.dart';
import 'package:mocktail/mocktail.dart';

// ============================================================================
// Repository mocks
// ============================================================================

class MockCartRepository extends Mock implements CartRepository {}

class MockProductRepository extends Mock implements ProductRepository {}

class MockCheckoutRepository extends Mock implements CheckoutRepository {}

// ============================================================================
// Data source mocks
// ============================================================================

class MockProductRemoteDataSource extends Mock
    implements ProductRemoteDataSource {}

class MockProductLocalDataSource extends Mock
    implements ProductLocalDataSource {}

class MockCartLocalDataSource extends Mock implements CartLocalDataSource {}

// ============================================================================
// Use case mocks
// ============================================================================

class MockGetProductsUseCase extends Mock implements GetProductsUseCase {}

class MockGetCartUseCase extends Mock implements GetCartUseCase {}

class MockAddToCartUseCase extends Mock implements AddToCartUseCase {}

class MockRemoveFromCartUseCase extends Mock implements RemoveFromCartUseCase {}

class MockUpdateCartItemQuantityUseCase extends Mock
    implements UpdateCartItemQuantityUseCase {}

class MockClearCartUseCase extends Mock implements ClearCartUseCase {}

class MockPlaceOrderUseCase extends Mock implements PlaceOrderUseCase {}

// ============================================================================
// Service mocks
// ============================================================================

class MockOrderNumberGenerator extends Mock implements OrderNumberGenerator {}

// ============================================================================
// Fallback values for mocktail `any()`
// ============================================================================

class FakeCart extends Fake implements Cart {}

class FakeProduct extends Fake implements Product {}

class FakeCartItem extends Fake implements CartItem {}

class FakeCreateCartRequestModel extends Fake
    implements CreateCartRequestModel {}

class MockGetCategoriesUseCase extends Mock implements GetCategoriesUseCase {}

class MockFilterProductsUseCase extends Mock implements FilterProductsUseCase {}

class FakeProductFilters extends Fake implements ProductFilters {}

void registerTestFallbackValues() {
  registerFallbackValue(FakeCart());
  registerFallbackValue(FakeProduct());
  registerFallbackValue(FakeCartItem());
  registerFallbackValue(FakeCreateCartRequestModel());
  registerFallbackValue(FakeProductFilters());
  registerFallbackValue(<Product>[]);
}
