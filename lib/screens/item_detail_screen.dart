import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/cart_item.dart';
import '../models/extras_models.dart';
import '../models/menu_models.dart';
import '../providers/cart_provider.dart';
import '../providers/customization_controller.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';
import '../widgets/food_image.dart';
import '../widgets/food_tint.dart';
import '../widgets/option_group.dart';

class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen(
      {super.key, required this.item, this.editing, this.heroTag});

  final MenuItem item;

  /// When set, the screen edits this cart line instead of adding a new one.
  final CartItem? editing;

  /// Matches the tapped card's hero tag; null skips the shared animation.
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => CustomizationController(
        item: item,
        api: ctx.read<ApiService>(),
        editing: editing,
      )..load(),
      child: _DetailView(item: item, editing: editing, heroTag: heroTag),
    );
  }
}

class _DetailView extends StatefulWidget {
  const _DetailView(
      {required this.item, required this.editing, required this.heroTag});

  final MenuItem item;
  final CartItem? editing;
  final String? heroTag;

  @override
  State<_DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends State<_DetailView> {
  final Map<String, GlobalKey> _groupKeys = {};
  late final TextEditingController _noteCtl;

  GlobalKey _keyFor(String k) => _groupKeys.putIfAbsent(k, () => GlobalKey());

  @override
  void initState() {
    super.initState();
    _noteCtl = TextEditingController(text: widget.editing?.note ?? '');
  }

  @override
  void dispose() {
    _noteCtl.dispose();
    super.dispose();
  }

  void _submit(CustomizationController c) {
    final firstError = c.validate();
    if (firstError != null) {
      HapticFeedback.mediumImpact();
      final ctx = _groupKeys[firstError]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            alignment: 0.12);
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
            content: Text('Please complete the highlighted options')));
      return;
    }

    final cart = context.read<CartProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final cartItem = c.buildCartItem();
    final editing = widget.editing;
    if (editing != null) {
      cart.replace(editing.key, cartItem);
    } else {
      cart.add(cartItem);
    }
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(milliseconds: 1600),
        content: Text(editing != null
            ? 'Basket updated'
            : '${cartItem.name} added to basket'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CustomizationController>();
    final item = widget.item;
    final top = MediaQuery.paddingOf(context).top;
    final screenH = MediaQuery.sizeOf(context).height;
    final heroH = top + 330;

    return FoodTintBuilder(
      imageUrl: item.imageUrl,
      seed: item.id,
      builder: (context, tint) {
        final firstWord = item.name.split(RegExp(r'[\s(]+')).first.toUpperCase();
        return Scaffold(
          backgroundColor: AppColors.bg,
          bottomNavigationBar: _BottomBar(
            controller: c,
            isEditing: widget.editing != null,
            onSubmit: () => _submit(c),
          ),
          body: Stack(
            children: [
              SingleChildScrollView(
                child: Stack(
                  children: [
                    // ---- tinted hero with giant faded name behind the photo
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: heroH,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        color: tint.hero,
                        child: ClipRect(
                          child: OverflowBox(
                            alignment: Alignment.topLeft,
                            maxWidth: double.infinity,
                            maxHeight: double.infinity,
                            child: Transform.translate(
                              offset: Offset(-10, top + 24),
                              child: Text(
                                '$firstWord\n$firstWord\n$firstWord',
                                softWrap: false,
                                style: AppText.display(150, color: tint.heroDeep)
                                    .copyWith(height: 0.92),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: top + 62,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Hero(
                          tag: widget.heroTag ?? 'detail-${item.id}-${identityHashCode(this)}',
                          child: Container(
                            width: 236,
                            height: 236,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.op(0.3),
                                  blurRadius: 30,
                                  offset: const Offset(0, 16),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: FoodImage(url: item.imageUrl, name: item.name),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // ---- content panel overlapping the hero
                    Column(
                      children: [
                        SizedBox(height: heroH - 36),
                        Container(
                          width: double.infinity,
                          constraints:
                              BoxConstraints(minHeight: screenH - heroH + 36),
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
                          decoration: BoxDecoration(
                            color: AppColors.bg,
                            borderRadius:
                                BorderRadius.vertical(top: Radius.circular(34)),
                          ),
                          child: _panel(c),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                top: top + 10,
                left: 16,
                child: CircleIconButton(
                  icon: Icons.arrow_back_rounded,
                  background: AppColors.bg.op(0.8),
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _panel(CustomizationController c) {
    final item = widget.item;
    final sizeLabel = item.usesSizes ? (c.selectedSize?.name ?? '-') : 'Regular';
    final extrasCount = c.selectedExtraCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: VegBadge(isVeg: item.isVeg, size: 14),
                  ),
                  const SizedBox(width: 8),
                  Text(item.isVeg ? 'Vegetarian' : 'Non-vegetarian',
                      style: AppText.body(12.5, weight: FontWeight.w700)),
                ],
              ),
            ),
            const Spacer(),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                          begin: const Offset(0, 0.3), end: Offset.zero)
                      .animate(anim),
                  child: child,
                ),
              ),
              child: Text(
                c.hasValidBase ? money(c.unitPrice) : '--',
                key: ValueKey(c.unitPrice),
                style: AppText.display(30, color: AppColors.lime),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(item.name, style: AppText.display(36)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _InfoTile(
                title: 'Size',
                value: sizeLabel,
                subtitle: item.usesSizes
                    ? '${item.availableSizes.length} available'
                    : 'One size',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InfoTile(
                title: 'Your picks',
                value: extrasCount == 0 ? 'None yet' : '$extrasCount chosen',
                subtitle: item.needsExtras ? 'Customisable' : 'Ready to serve',
              ),
            ),
          ],
        ),
        if (item.usesSizes) ...[
          const SizedBox(height: 22),
          Text('Choose size', style: AppText.body(16, weight: FontWeight.w800)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final s in item.sizes)
                _SizeChip(
                  size: s,
                  selected: c.selectedSize?.id == s.id,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    c.selectSize(s);
                  },
                ),
            ],
          ),
        ],
        if (item.description.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(item.description,
              style: AppText.body(14, color: AppColors.muted, height: 1.5)),
        ],
        if (!c.hasValidBase && !item.isSoldOut)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: _Notice(
                text: 'This dish has no price right now, so it cannot be ordered.'),
          ),
        if (item.isSoldOut)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: _Notice(text: 'This dish is sold out at the moment.'),
          ),
        const SizedBox(height: 22),
        _extrasSection(c),
        const SizedBox(height: 6),
        Text('Special instructions',
            style: AppText.body(16, weight: FontWeight.w800)),
        const SizedBox(height: 10),
        TextField(
          controller: _noteCtl,
          onChanged: c.setNote,
          maxLines: 2,
          maxLength: 120,
          style: AppText.body(14),
          cursorColor: AppColors.lime,
          decoration: const InputDecoration(
            hintText: 'Less spicy, no onions... (optional)',
            counterText: '',
          ),
        ),
      ],
    );
  }

  Widget _extrasSection(CustomizationController c) {
    switch (c.state) {
      case LoadState.loading:
        return Column(
          children: const [
            ShimmerBox(height: 130, radius: 24),
            SizedBox(height: 14),
            ShimmerBox(height: 130, radius: 24),
            SizedBox(height: 20),
          ],
        );
      case LoadState.error:
        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.danger.op(0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.wifi_off_rounded, color: AppColors.danger),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text("Couldn't load the options",
                        style: AppText.body(15, weight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(c.errorMessage ?? 'Please try again.',
                  style: AppText.body(13, color: AppColors.muted)),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: c.load,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.lime,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text('Retry',
                      style: AppText.body(13.5,
                          weight: FontWeight.w800, color: AppColors.ink)),
                ),
              ),
            ],
          ),
        );
      case LoadState.loaded:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final g in c.extras.extraGroups) _extraGroup(c, g),
            for (final g in c.extras.prefGroups) _prefGroup(c, g),
          ],
        );
    }
  }

  Widget _extraGroup(CustomizationController c, ExtraGroup g) {
    final selectable = c.selectableIngredients(g).length;
    final max = g.effectiveMax;
    final min = g.minVal > selectable ? selectable : g.minVal;
    String hint;
    if (g.isSingle) {
      hint = 'Choose 1';
    } else if (g.mandatory && min > 1) {
      hint = 'Choose $min to $max  \u2022  ${c.extraCount(g)} selected';
    } else {
      hint = 'Choose up to $max  \u2022  ${c.extraCount(g)} selected';
    }
    final full = c.extraGroupFull(g);

    return OptionGroupCard(
      key: _keyFor(g.key),
      title: g.name,
      isRequired: g.mandatory,
      hint: hint,
      error: c.errors[g.key],
      children: [
        for (final ing in g.ingredients)
          Builder(builder: (_) {
            final available = ing.isAvailableFor(c.sizeName);
            final selected = c.isExtraSelected(g, ing);
            final price = ing.priceFor(c.sizeName);
            String? reason;
            if (ing.soldOut) {
              reason = 'Sold out';
            } else if (!available) {
              reason = 'Not available for this size';
            } else if (full && !selected) {
              reason = 'Maximum reached';
            }
            return OptionRow(
              label: ing.name,
              priceText: available && price > 0 ? '+${money(price)}' : null,
              disabledReason: reason,
              selected: selected,
              single: g.isSingle,
              enabled: available && (!full || selected),
              onTap: () {
                HapticFeedback.selectionClick();
                c.toggleExtra(g, ing);
              },
            );
          }),
      ],
    );
  }

  Widget _prefGroup(CustomizationController c, PrefGroup g) {
    final max = g.effectiveMax;
    final hint = g.isSingle
        ? 'Choose 1'
        : 'Choose up to $max  \u2022  ${c.prefCount(g)} selected';
    final full = c.prefGroupFull(g);

    return OptionGroupCard(
      key: _keyFor(g.key),
      title: g.name,
      isRequired: g.mandatory,
      hint: hint,
      error: c.errors[g.key],
      children: [
        for (final o in g.options)
          Builder(builder: (_) {
            final selected = c.isPrefSelected(g, o);
            String? reason;
            if (o.soldOut) {
              reason = 'Sold out';
            } else if (full && !selected) {
              reason = 'Maximum reached';
            }
            return OptionRow(
              label: o.name,
              disabledReason: reason,
              selected: selected,
              single: g.isSingle,
              enabled: !o.soldOut && (!full || selected),
              onTap: () {
                HapticFeedback.selectionClick();
                c.togglePref(g, o);
              },
            );
          }),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile(
      {required this.title, required this.value, required this.subtitle});

  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.body(12, color: AppColors.muted)),
          const SizedBox(height: 4),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.display(19)),
          const SizedBox(height: 2),
          Text(subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(11.5, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _SizeChip extends StatelessWidget {
  const _SizeChip(
      {required this.size, required this.selected, required this.onTap});

  final ItemSize size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ok = size.isAvailable;
    return GestureDetector(
      onTap: ok ? onTap : null,
      child: Opacity(
        opacity: ok ? 1 : 0.45,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          constraints: const BoxConstraints(minWidth: 96, maxWidth: 220),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.lime : AppColors.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                size.name,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(14,
                    weight: FontWeight.w800,
                    color: selected ? AppColors.ink : AppColors.text),
              ),
              const SizedBox(height: 2),
              Text(
                ok
                    ? (size.price != null ? money(size.price!) : '--')
                    : (size.soldOut ? 'Sold out' : 'Unavailable'),
                style: AppText.body(12,
                    weight: FontWeight.w700,
                    color: selected
                        ? AppColors.ink.op(0.75)
                        : (ok ? AppColors.lime : AppColors.danger)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.danger.op(0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded,
              color: AppColors.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: AppText.body(13, color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.controller,
    required this.isEditing,
    required this.onSubmit,
  });

  final CustomizationController controller;
  final bool isEditing;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final needsLoad = c.item.needsExtras && c.state != LoadState.loaded;

    String label;
    VoidCallback? action = onSubmit;
    if (c.item.isSoldOut) {
      label = 'Sold out';
      action = null;
    } else if (!c.hasValidBase) {
      label = 'Price unavailable';
      action = null;
    } else if (c.state == LoadState.loading && c.item.needsExtras) {
      label = 'Loading options...';
      action = null;
    } else if (needsLoad) {
      label = 'Options unavailable';
      action = null;
    } else {
      label = isEditing ? 'Update basket' : 'Add to basket';
    }

    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 14),
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: AppColors.surface)),
      ),
      child: Row(
        children: [
          QtyStepper(
            quantity: c.quantity,
            onIncrement: c.increment,
            onDecrement: c.decrement,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: PillButton(
              label: label,
              onPressed: action,
              trailing: action == null
                  ? null
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        money(c.total),
                        key: ValueKey(c.total),
                        style: AppText.display(20, color: AppColors.ink),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
