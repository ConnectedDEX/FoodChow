import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/cart_item.dart';
import '../providers/cart_provider.dart';
import '../widgets/common.dart';
import 'order_confirmation_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _instructions = TextEditingController();

  OrderType _type = OrderType.delivery;
  PaymentMethod _payment = PaymentMethod.cash;
  bool _placing = false;

  // Frozen copy of the basket so the summary does not flash empty while the
  // cart is cleared right after the order is placed.
  List<CartItem>? _frozen;
  double _frozenTotal = 0;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _place() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.mediumImpact();
      return;
    }
    final cart = context.read<CartProvider>();
    if (cart.isEmpty) return;
    final navigator = Navigator.of(context);

    setState(() {
      _placing = true;
      _frozen = cart.items;
      _frozenTotal = cart.total;
    });

    // Simulated order placement (no order API is provided).
    await Future<void>.delayed(const Duration(milliseconds: 1700));

    final now = DateTime.now();
    final order = PlacedOrder(
      number: 'FC${(now.millisecondsSinceEpoch % 900000 + 100000)}',
      items: _frozen!,
      total: _frozenTotal,
      type: _type,
      payment: _payment,
      customerName: _name.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      address: _type == OrderType.delivery ? _address.text.trim() : '',
      instructions: _instructions.text.trim(),
      placedAt: now,
    );

    HapticFeedback.heavyImpact();
    navigator.pushReplacement(MaterialPageRoute(
      builder: (_) => OrderConfirmationScreen(order: order),
    ));
    await cart.clear();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final items = _frozen ?? cart.items;
    final total = _frozen != null ? _frozenTotal : cart.total;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: _placing ? () {} : () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 14),
                  Text('Checkout', style: AppText.display(30)),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    _section('How would you like your order?'),
                    Row(
                      children: [
                        Expanded(
                          child: _TypePill(
                            icon: Icons.delivery_dining_rounded,
                            label: 'Delivery',
                            selected: _type == OrderType.delivery,
                            onTap: () => setState(() => _type = OrderType.delivery),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TypePill(
                            icon: Icons.shopping_bag_outlined,
                            label: 'Takeaway',
                            selected: _type == OrderType.takeaway,
                            onTap: () => setState(() => _type = OrderType.takeaway),
                          ),
                        ),
                      ],
                    ),
                    _section('Your details'),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      style: AppText.body(15),
                      decoration: const InputDecoration(
                        hintText: 'Full name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? 'Please enter your name'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      style: AppText.body(15),
                      decoration: const InputDecoration(
                        hintText: 'Mobile number (10 digits)',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return 'Please enter your mobile number';
                        if (!RegExp(r'^[6-9]\d{9}$').hasMatch(t)) {
                          return 'Enter a valid 10-digit mobile number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: _type == OrderType.delivery
                          ? TextInputAction.next
                          : TextInputAction.done,
                      style: AppText.body(15),
                      decoration: const InputDecoration(
                        hintText: 'Email address',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return 'Please enter your email';
                        if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(t)) {
                          return 'Enter a valid email address';
                        }
                        return null;
                      },
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      alignment: Alignment.topCenter,
                      child: _type == OrderType.delivery
                          ? Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: TextFormField(
                                controller: _address,
                                minLines: 2,
                                maxLines: 3,
                                textCapitalization: TextCapitalization.sentences,
                                style: AppText.body(15),
                                decoration: const InputDecoration(
                                  hintText: 'Delivery address',
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(bottom: 24),
                                    child: Icon(Icons.location_on_outlined),
                                  ),
                                ),
                                validator: (v) => (v == null || v.trim().length < 8)
                                    ? 'Please enter your full delivery address'
                                    : null,
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _instructions,
                      minLines: 1,
                      maxLines: 3,
                      style: AppText.body(15),
                      decoration: const InputDecoration(
                        hintText: 'Order instructions (optional)',
                        prefixIcon: Icon(Icons.edit_note_rounded),
                      ),
                    ),
                    _section('Payment (demo)'),
                    for (final m in PaymentMethod.values)
                      _PaymentTile(
                        method: m,
                        type: _type,
                        selected: _payment == m,
                        onTap: () => setState(() => _payment = m),
                      ),
                    _section('Order summary'),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          for (final i in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  VegBadgeSmall(isVeg: i.isVeg),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${i.quantity} x ${i.name}',
                                            style: AppText.body(14,
                                                weight: FontWeight.w700)),
                                        if (_summaryLine(i).isNotEmpty)
                                          Text(_summaryLine(i),
                                              style: AppText.body(12,
                                                  color: AppColors.muted)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(money(i.total),
                                      style: AppText.body(14,
                                          weight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          Divider(color: AppColors.surfaceHigh),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text('Total',
                                  style: AppText.body(16, weight: FontWeight.w800)),
                              const Spacer(),
                              Text(money(total),
                                  style: AppText.display(26, color: AppColors.lime)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 14),
              decoration: BoxDecoration(
                color: AppColors.bg,
                border: Border(top: BorderSide(color: AppColors.surface)),
              ),
              child: PillButton(
                label: 'Place order',
                loading: _placing,
                onPressed: cart.isEmpty && !_placing ? null : _place,
                trailing: Text(money(total),
                    style: AppText.display(20, color: AppColors.ink)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _summaryLine(CartItem i) {
    final parts = <String>[
      if (i.sizeName != null) i.sizeName!,
      ...i.extras.map((e) => e.name),
      ...i.prefs.map((p) => p.name),
    ];
    return parts.join(', ');
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Text(title, style: AppText.display(21)),
      );
}

class VegBadgeSmall extends StatelessWidget {
  const VegBadgeSmall({super.key, required this.isVeg});
  final bool isVeg;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: VegBadge(isVeg: isVeg, size: 13),
      );
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 60,
        decoration: BoxDecoration(
          color: selected ? AppColors.lime : AppColors.surface,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? AppColors.ink : AppColors.text),
            const SizedBox(width: 8),
            Text(label,
                style: AppText.body(15,
                    weight: FontWeight.w800,
                    color: selected ? AppColors.ink : AppColors.text)),
          ],
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.method,
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final OrderType type;
  final bool selected;
  final VoidCallback onTap;

  static String labelFor(PaymentMethod m, OrderType t) {
    switch (m) {
      case PaymentMethod.cash:
        return t == OrderType.delivery ? 'Cash on delivery' : 'Pay at counter';
      case PaymentMethod.upi:
        return 'UPI (demo)';
      case PaymentMethod.card:
        return 'Credit / debit card (demo)';
    }
  }

  IconData get _icon {
    switch (method) {
      case PaymentMethod.cash:
        return Icons.payments_outlined;
      case PaymentMethod.upi:
        return Icons.qr_code_2_rounded;
      case PaymentMethod.card:
        return Icons.credit_card_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
              color: selected ? AppColors.lime : Colors.transparent, width: 1.4),
        ),
        child: Row(
          children: [
            Icon(_icon, color: selected ? AppColors.lime : AppColors.muted),
            const SizedBox(width: 14),
            Expanded(
              child: Text(labelFor(method, type),
                  style: AppText.body(15, weight: FontWeight.w700)),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppColors.lime : AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
