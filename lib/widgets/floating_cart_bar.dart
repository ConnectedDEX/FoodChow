import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../providers/cart_provider.dart';
import '../screens/cart_screen.dart';

/// Floating pill (like the reference's bottom nav) summarising the basket.
class FloatingCartBar extends StatelessWidget {
  const FloatingCartBar({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final bottom = MediaQuery.paddingOf(context).bottom;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, anim) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 1.2), end: Offset.zero)
            .animate(anim),
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: cart.isEmpty
          ? const SizedBox.shrink(key: ValueKey('empty'))
          : Padding(
              key: const ValueKey('bar'),
              padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 14),
              child: TweenAnimationBuilder<double>(
                key: ValueKey(cart.addPulse),
                tween: Tween(begin: 1.06, end: 1.0),
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CartScreen())),
                  child: Container(
                    height: 68,
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(34),
                      border: Border.all(color: AppColors.surfaceHigh),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.op(0.45),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: const BoxDecoration(
                              color: AppColors.lime, shape: BoxShape.circle),
                          child: const Icon(Icons.shopping_bag_rounded,
                              color: AppColors.ink, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${cart.itemCount} ${cart.itemCount == 1 ? 'item' : 'items'}',
                                style: AppText.body(12,
                                    color: AppColors.muted,
                                    weight: FontWeight.w600),
                              ),
                              Text(money(cart.total),
                                  style: AppText.display(20)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: Row(
                            children: [
                              Text('View basket',
                                  style: AppText.body(14,
                                      weight: FontWeight.w800,
                                      color: AppColors.ink)),
                              const SizedBox(width: 6),
                              const Icon(Icons.arrow_forward_rounded,
                                  size: 18, color: AppColors.ink),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
