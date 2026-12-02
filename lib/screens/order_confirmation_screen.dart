import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/cart_item.dart';
import '../providers/nav_provider.dart';
import '../widgets/common.dart';
import 'checkout_screen.dart' show VegBadgeSmall;

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.order});

  final PlacedOrder order;

  void _home(BuildContext context) {
    context.read<NavProvider>().go(0);
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  String get _paymentLabel {
    switch (order.payment) {
      case PaymentMethod.cash:
        return order.type == OrderType.delivery
            ? 'Cash on delivery'
            : 'Pay at counter';
      case PaymentMethod.upi:
        return 'UPI (demo)';
      case PaymentMethod.card:
        return 'Card (demo)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final delivery = order.type == OrderType.delivery;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _home(context);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                  children: [
                    Center(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.elasticOut,
                        builder: (_, v, child) =>
                            Transform.scale(scale: v.clamp(0.0, 1.2).toDouble(), child: child),
                        child: Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            color: AppColors.lime,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.lime.op(0.4),
                                blurRadius: 36,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.check_rounded,
                              size: 64, color: AppColors.ink),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Text('Order placed!',
                        textAlign: TextAlign.center,
                        style: AppText.display(38)),
                    const SizedBox(height: 8),
                    Text(
                      delivery
                          ? 'Thanks ${order.customerName.split(' ').first}, your food is being prepared for delivery.'
                          : 'Thanks ${order.customerName.split(' ').first}, your order will be ready for pickup soon.',
                      textAlign: TextAlign.center,
                      style: AppText.body(14.5,
                          color: AppColors.muted, height: 1.45),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: AppColors.yellow,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          Text('Order number',
                              style: AppText.body(12.5,
                                  weight: FontWeight.w700,
                                  color: AppColors.ink.op(0.7))),
                          const SizedBox(height: 2),
                          Text('#${order.number}',
                              style: AppText.display(32, color: AppColors.ink)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _meta('Type', delivery ? 'Delivery' : 'Takeaway'),
                          if (delivery) _meta('Address', order.address),
                          _meta('Payment', _paymentLabel),
                          _meta('Contact', order.phone),
                          if (order.instructions.isNotEmpty)
                            _meta('Instructions', order.instructions),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Divider(color: AppColors.surfaceHigh, height: 1),
                          ),
                          for (final i in order.items)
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
                                        if (_line(i).isNotEmpty)
                                          Text(_line(i),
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
                          Divider(color: AppColors.surfaceHigh, height: 1),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Text('Total paid',
                                  style: AppText.body(16, weight: FontWeight.w800)),
                              const Spacer(),
                              Text(money(order.total),
                                  style: AppText.display(28, color: AppColors.lime)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'This is a demo order - no payment was taken and nothing was sent to the restaurant.',
                      textAlign: TextAlign.center,
                      style: AppText.body(12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, bottom + 14),
                child: PillButton(
                  label: 'Continue shopping',
                  onPressed: () => _home(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _line(CartItem i) {
    final parts = <String>[
      if (i.sizeName != null) i.sizeName!,
      ...i.extras.map((e) => e.name),
      ...i.prefs.map((p) => p.name),
    ];
    return parts.join(', ');
  }

  Widget _meta(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 96,
              child: Text(k, style: AppText.body(13, color: AppColors.muted)),
            ),
            Expanded(
              child: Text(v,
                  style: AppText.body(13.5, weight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
