import 'package:demo_mobile_shop/domain/entities/checkout_field.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_form.dart';

class CheckoutState {
  final CheckoutForm form;
  final Set<CheckoutField> touched;
  final bool isSubmitting;

  const CheckoutState({
    required this.form,
    required this.touched,
    required this.isSubmitting,
  });

  CheckoutState.initial()
      : form = CheckoutForm.empty,
        touched = const {},
        isSubmitting = false;

  String? visibleErrorFor(CheckoutField field) {
    if (!touched.contains(field)) return null;
    return form.errors[field];
  }

  bool get canSubmit => form.isValid && !isSubmitting;

  CheckoutState copyWith({
    CheckoutForm? form,
    Set<CheckoutField>? touched,
    bool? isSubmitting,
  }) {
    return CheckoutState(
      form: form ?? this.form,
      touched: touched ?? this.touched,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}