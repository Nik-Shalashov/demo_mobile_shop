abstract final class AppRoutes {

  static const catalog = '/catalog';

  static const productDetailTemplate = 'product/:id';

  static const productIdParam = 'id';

  static String productDetail(int id) => '$catalog/product/$id';

  static const cart = '/cart';

  static const checkout = '/checkout';
  static const checkoutSuccess = '/checkout/success';
}