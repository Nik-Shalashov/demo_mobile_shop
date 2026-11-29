import 'package:demo_mobile_shop/di/get_it_bridge.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_field.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_form.dart';
import 'package:demo_mobile_shop/domain/entities/order_result.dart';
import 'package:demo_mobile_shop/presentation/cart/cart_notifier.dart';
import 'package:demo_mobile_shop/presentation/checkout/checkout_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'checkout_notifier.g.dart';

@riverpod
class CheckoutNotifier extends _$CheckoutNotifier {
  @override
  CheckoutState build() => CheckoutState.initial();

  void updateName(String value) =>
      _updateForm(state.form.copyWith(name: value));

  void updateEmail(String value) =>
      _updateForm(state.form.copyWith(email: value));

  void updatePhone(String value) =>
      _updateForm(state.form.copyWith(phone: value));

  void updateAddress(String value) =>
      _updateForm(state.form.copyWith(address: value));

  void markTouched(CheckoutField field) {
    if (state.touched.contains(field)) return;
    state = state.copyWith(touched: {...state.touched, field});
  }

  Future<OrderResult?> submit() async {
    if (state.isSubmitting) return null;

    if (!state.form.isValid) {
      state = state.copyWith(touched: CheckoutField.values.toSet());
      return null;
    }

    state = state.copyWith(isSubmitting: true);

    try {
      final placeOrder = ref.read(placeOrderUseCaseProvider);
      final result = await placeOrder();

      ref.invalidate(cartProvider);

      return result;
    } finally {
      if (ref.mounted) {
        state = state.copyWith(isSubmitting: false);
      }
    }
  }

  void _updateForm(CheckoutForm form) {
    if (state.isSubmitting) return;
    state = state.copyWith(form: form);
  }
}
