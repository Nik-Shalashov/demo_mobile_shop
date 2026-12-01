import 'package:demo_mobile_shop/data/core/dio/network_exceptions.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_exceptions.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_field.dart';
import 'package:demo_mobile_shop/domain/entities/checkout_form.dart';
import 'package:demo_mobile_shop/presentation/checkout/checkout_notifier.dart';
import 'package:demo_mobile_shop/presentation/core/navigation/app_routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _addressFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _bindBlur(_nameFocus, CheckoutField.name);
    _bindBlur(_emailFocus, CheckoutField.email);
    _bindBlur(_phoneFocus, CheckoutField.phone);
    _bindBlur(_addressFocus, CheckoutField.address);
  }

  void _bindBlur(FocusNode node, CheckoutField field) {
    node.addListener(() {
      if (!node.hasFocus) {
        ref.read(checkoutProvider.notifier).markTouched(field);
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    super.dispose();
  }

  void _syncControllers(CheckoutForm form) {
    if (_nameCtrl.text != form.name) _nameCtrl.text = form.name;
    if (_emailCtrl.text != form.email) _emailCtrl.text = form.email;
    if (_phoneCtrl.text != form.phone) _phoneCtrl.text = form.phone;
    if (_addressCtrl.text != form.address) _addressCtrl.text = form.address;
  }

  Future<void> _submit() async {
    final notifier = ref.read(checkoutProvider.notifier);
    try {
      final result = await notifier.submit();
      if (result == null) return;
      if (!mounted) return;
      context.go(AppRoutes.checkoutSuccess, extra: result);
    } on EmptyCartException {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Корзина пуста')),
        );
      context.go(AppRoutes.cart);
    } on NetworkException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(e.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(checkoutProvider);
    final notifier = ref.read(checkoutProvider.notifier);

    ref.listen<CheckoutForm>(
      checkoutProvider.select((s) => s.form),
      (_, next) => _syncControllers(next),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Назад',
          onPressed: state.isSubmitting ? null : () => context.pop(),
        ),
        title: const Text('Оформление заказа'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Контактные данные',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    _FormField(
                      controller: _nameCtrl,
                      focusNode: _nameFocus,
                      label: 'Имя',
                      hint: 'Иван Иванов',
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      errorText: state.visibleErrorFor(CheckoutField.name),
                      enabled: !state.isSubmitting,
                      onChanged: notifier.updateName,
                    ),
                    const SizedBox(height: 12),
                    _FormField(
                      controller: _emailCtrl,
                      focusNode: _emailFocus,
                      label: 'Email',
                      hint: 'ivan@example.com',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      errorText: state.visibleErrorFor(CheckoutField.email),
                      enabled: !state.isSubmitting,
                      onChanged: notifier.updateEmail,
                    ),
                    const SizedBox(height: 12),
                    _FormField(
                      controller: _phoneCtrl,
                      focusNode: _phoneFocus,
                      label: 'Телефон',
                      hint: '+7 (999) 123-45-67',
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      errorText: state.visibleErrorFor(CheckoutField.phone),
                      enabled: !state.isSubmitting,
                      onChanged: notifier.updatePhone,
                    ),
                    const SizedBox(height: 12),
                    _FormField(
                      controller: _addressCtrl,
                      focusNode: _addressFocus,
                      label: 'Адрес доставки',
                      hint: 'г. Москва, ул. Ленина, д. 1, кв. 10',
                      keyboardType: TextInputType.streetAddress,
                      textInputAction: TextInputAction.done,
                      maxLines: 2,
                      errorText: state.visibleErrorFor(CheckoutField.address),
                      enabled: !state.isSubmitting,
                      onChanged: notifier.updateAddress,
                    ),
                  ],
                ),
              ),
            ),
            _SubmitBar(
              canSubmit: state.canSubmit,
              isSubmitting: state.isSubmitting,
              onSubmit: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final String hint;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final int maxLines;
  final String? errorText;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const _FormField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.hint,
    required this.keyboardType,
    required this.textInputAction,
    this.maxLines = 1,
    required this.errorText,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: maxLines,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: errorText,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _SubmitBar extends StatelessWidget {
  final bool canSubmit;
  final bool isSubmitting;
  final VoidCallback onSubmit;

  const _SubmitBar({
    required this.canSubmit,
    required this.isSubmitting,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: canSubmit ? onSubmit : null,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Оформить'),
            ),
          ),
        ),
      ),
    );
  }
}