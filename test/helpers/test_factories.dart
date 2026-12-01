import 'package:demo_mobile_shop/data/datasources/models/cart_item_model.dart';
import 'package:demo_mobile_shop/data/datasources/models/product_model.dart';
import 'package:demo_mobile_shop/data/datasources/models/rating_model.dart';
import 'package:demo_mobile_shop/domain/entities/cart.dart';
import 'package:demo_mobile_shop/domain/entities/cart_item.dart';
import 'package:demo_mobile_shop/domain/entities/order_result.dart';
import 'package:demo_mobile_shop/domain/entities/product.dart';
import 'package:demo_mobile_shop/domain/entities/rating.dart';

// Domain entities

Rating makeRating({double rate = 4.5, int count = 100}) =>
    Rating(rate: rate, count: count);

Product makeProduct({
  int id = 1,
  String? title,
  double price = 100.0,
  String? description,
  String? category,
  String? image,
  Rating? rating,
}) {
  return Product(
    id: id,
    title: title ?? 'Product $id',
    price: price,
    description: description ?? 'Description for product $id',
    category: category ?? "men's clothing",
    image: image ?? 'https://example.com/img/$id.jpg',
    rating: rating ?? makeRating(),
  );
}

List<Product> makeProductList({
  int count = 3,
  String? category,
  double basePrice = 10.0,
}) {
  const defaultCategories = ['electronics', "men's clothing", 'jewelery'];
  return List.generate(
    count,
    (i) => makeProduct(
      id: i + 1,
      price: basePrice + i * 10,
      category: category ?? defaultCategories[i % defaultCategories.length],
    ),
  );
}

CartItem makeCartItem({Product? product, int quantity = 1}) {
  return CartItem(
    product: product ?? makeProduct(),
    quantity: quantity,
  );
}

Cart makeCart({List<CartItem> items = const []}) => Cart(items: items);

// Data models

RatingModel makeRatingModel({double rate = 4.5, int count = 100}) =>
    RatingModel(rate: rate, count: count);

ProductModel makeProductModel({
  int id = 1,
  String? title,
  double price = 100.0,
  String? description,
  String? category,
  String? image,
  RatingModel? rating,
}) {
  return ProductModel(
    id: id,
    title: title ?? 'Product $id',
    price: price,
    description: description ?? 'Description for product $id',
    category: category ?? "men's clothing",
    image: image ?? 'https://example.com/img/$id.jpg',
    rating: rating ?? makeRatingModel(),
  );
}

List<ProductModel> makeProductModelList({
  int count = 3,
  String? category,
  double basePrice = 10.0,
}) {
  const defaultCategories = ['electronics', "men's clothing", 'jewelery'];
  return List.generate(
    count,
    (i) => makeProductModel(
      id: i + 1,
      price: basePrice + i * 10,
      category: category ?? defaultCategories[i % defaultCategories.length],
    ),
  );
}

CartItemModel makeCartItemModel({ProductModel? product, int quantity = 1}) {
  return CartItemModel(
    product: product ?? makeProductModel(),
    quantity: quantity,
  );
}

OrderResult makeOrderResult({
  String orderNumber = 'TEST-001',
  DateTime? completedAt,
  double total = 100.0,
  int itemCount = 2,
}) {
  return OrderResult(
    orderNumber: orderNumber,
    completedAt: completedAt ?? DateTime(2026, 11, 28, 14, 32),
    total: total,
    itemCount: itemCount,
  );
}