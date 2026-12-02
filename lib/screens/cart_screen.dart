import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/cart_item.dart';
import '../providers/cart_provider.dart';
import '../providers/menu_provider.dart';
import '../providers/nav_provider.dart';
import '../widgets/common.dart';
import '../widgets/food_image.dart';
import '../widgets/nav_bar.dart';
import '../widgets/food_tint.dart';
import 'checkout_screen.dart';
import 'item_detail_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('Clear basket?', style: AppText.display(24)),
        content: Text('All items will be removed from your basket.',
            style: AppText.body(14, color: AppColors.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep items',
                style: AppText.body(14, color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Clear',
                style: AppText.body(14,
                    weight: FontWeight.w800, color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<CartProvider>().clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final bottom = navBarSpace(context) - 8; // clear the floating nav bar

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Your basket', style: AppText.display(30)),
                  ),
                  if (!cart.isEmpty)
                    TextButton(
                      onPressed: () => _confirmClear(context),
                      child: Text('Clear',
                          style: AppText.body(14,
                              weight: FontWeight.w800, color: AppColors.danger)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: cart.isEmpty
                  ? EmptyView(
                      emoji: '\u{1F6D2}',
                      title: 'Your basket is empty',
                      message:
                          'Add something tasty from the menu and it will show up here.',
                      actionLabel: 'Browse menu',
                      onAction: () => context.read<NavProvider>().go(0),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      itemCount: cart.items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, i) =>
                          _CartTile(item: cart.items[i]),
                    ),
            ),
            if (!cart.isEmpty)
              Container(
                padding: EdgeInsets.fromLTRB(22, 20, 22, bottom + 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SummaryRow(label: 'Subtotal', value: money(cart.subtotal)),
                    const SizedBox(height: 10),
                    Divider(color: AppColors.surfaceHigh, height: 1),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text('Total',
                            style: AppText.body(16, weight: FontWeight.w800)),
                        const Spacer(),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Text(
                            money(cart.total),
                            key: ValueKey(cart.total),
                            style: AppText.display(28, color: AppColors.lime),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    PillButton(
                      label: 'Proceed to checkout',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const CheckoutScreen()),
                      ),
                      trailing: const Icon(Icons.arrow_forward_rounded,
                          color: AppColors.ink),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: AppText.body(14, color: AppColors.muted)),
        const Spacer(),
        Text(value, style: AppText.body(14, weight: FontWeight.w700)),
      ],
    );
  }
}

class _CartTile extends StatelessWidget {
  const _CartTile({required this.item});

  final CartItem item;

  Future<void> _edit(BuildContext context) async {
    final menuItem = context.read<MenuProvider>().findItem(item.itemId);
    if (menuItem == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
            content: Text('This dish is no longer on the menu.')));
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ItemDetailScreen(item: menuItem, editing: item),
    ));
  }

  void _remove(BuildContext context) {
    final cart = context.read<CartProvider>();
    final index = cart.indexOfKey(item.key);
    final removed = item;
    cart.remove(item.key);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${removed.name} removed'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppColors.lime,
          onPressed: () => cart.restore(removed, index < 0 ? 0 : index),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();

    final details = <Widget>[];
    if (item.sizeName != null) {
      details.add(_detail('Size', item.sizeName!));
    }
    // Group extras by their group name.
    final byGroup = <String, List<SelectedExtra>>{};
    for (final e in item.extras) {
      byGroup.putIfAbsent(e.groupName, () => []).add(e);
    }
    byGroup.forEach((group, list) {
      details.add(_detail(
          group,
          list
              .map((e) => e.price > 0 ? '${e.name} (+${money(e.price)})' : e.name)
              .join(', ')));
    });
    final prefGroups = <String, List<SelectedPref>>{};
    for (final p in item.prefs) {
      prefGroups.putIfAbsent(p.groupName, () => []).add(p);
    }
    prefGroups.forEach((group, list) {
      details.add(_detail(group, list.map((p) => p.name).join(', ')));
    });
    if (item.note.isNotEmpty) {
      details.add(_detail('Note', item.note));
    }

    return Dismissible(
      key: ValueKey(item.key),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _remove(context),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: AppColors.danger,
          borderRadius: BorderRadius.circular(26),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 28),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FoodTintBuilder(
                  imageUrl: item.imageUrl,
                  seed: item.itemId,
                  builder: (_, tint) => AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: tint.card,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    padding: const EdgeInsets.all(5),
                    child: ClipOval(
                      child: FoodImage(url: item.imageUrl, name: item.name),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: VegBadge(isVeg: item.isVeg, size: 14),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(item.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.display(18)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('${money(item.unitPrice)} each',
                          style: AppText.body(12, color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
            if (details.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.bg.op(0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: details,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                if (item.isCustomised)
                  GestureDetector(
                    onTap: () => _edit(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceHigh,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.edit_rounded,
                              size: 15, color: AppColors.lime),
                          const SizedBox(width: 6),
                          Text('Edit',
                              style: AppText.body(12.5,
                                  weight: FontWeight.w700,
                                  color: AppColors.lime)),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _remove(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        size: 18, color: AppColors.danger),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(money(item.total),
                        key: ValueKey(item.total),
                        style: AppText.display(20, color: AppColors.lime)),
                  ),
                ),
                QtyStepper(
                  compact: true,
                  quantity: item.quantity,
                  onIncrement: () => cart.changeQuantity(item.key, 1),
                  onDecrement: () => cart.changeQuantity(item.key, -1),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(
              text: '$label: ',
              style: AppText.body(12.5,
                  color: AppColors.muted, weight: FontWeight.w600)),
          TextSpan(text: value, style: AppText.body(12.5, height: 1.3)),
        ]),
      ),
    );
  }
}
