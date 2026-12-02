import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/menu_models.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import 'common.dart';
import 'food_image.dart';
import 'food_tint.dart';

/// Grid card: pastel background tinted from the dish photo, round photo,
/// glass price pill with an add button - modelled on the reference design.
class FoodCard extends StatelessWidget {
  const FoodCard({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onQuickAdd,
    this.heroTag,
  });

  final MenuItem item;
  final VoidCallback onOpen;
  final VoidCallback onQuickAdd;

  /// Shared-element tag for the photo; null disables the hero animation.
  final String? heroTag;

  static const _greyscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final inCart =
        context.select<CartProvider, int>((c) => c.countForItem(item.id));
    final soldOut = item.isSoldOut;

    return FoodTintBuilder(
      imageUrl: item.imageUrl,
      seed: item.id,
      builder: (context, tint) => GestureDetector(
        onTap: onOpen,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 450),
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          decoration: BoxDecoration(
            color: tint.card,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.display(17, color: AppColors.ink),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: VegBadge(isVeg: item.isVeg, size: 15),
                  ),
                ],
              ),
              if (item.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(11.5,
                        color: AppColors.ink.op(0.62), weight: FontWeight.w500),
                  ),
                ),
              Expanded(
                child: LayoutBuilder(builder: (context, box) {
                  final d = math.max(40.0, math.min(box.maxWidth, box.maxHeight) - 6);
                  Widget photo = Container(
                    width: d,
                    height: d,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.op(0.22),
                          blurRadius: 18,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: FoodImage(url: item.imageUrl, name: item.name),
                    ),
                  );
                  if (soldOut) {
                    photo = Stack(
                      alignment: Alignment.center,
                      children: [
                        ColorFiltered(colorFilter: _greyscale, child: photo),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.ink.op(0.85),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text('Sold out',
                              style: AppText.body(12,
                                  weight: FontWeight.w800,
                                  color: Colors.white)),
                        ),
                      ],
                    );
                  }
                  final tag = heroTag;
                  // The heart is pinned to the photo's top-right corner so it
                  // lines up the same way on every card.
                  return Center(
                    child: SizedBox(
                      width: d,
                      height: d,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: tag == null
                                ? photo
                                : Hero(tag: tag, child: photo),
                          ),
                          Positioned(
                            top: -4,
                            right: -4,
                            child: FavoriteButton(itemId: item.id),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              _PricePill(
                item: item,
                inCart: inCart,
                onAdd: () {
                  HapticFeedback.lightImpact();
                  onQuickAdd();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PricePill extends StatelessWidget {
  const _PricePill({
    required this.item,
    required this.inCart,
    required this.onAdd,
  });

  final MenuItem item;
  final int inCart;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final price = item.startingPrice;
    final disabled = item.isSoldOut || price == null;

    return Container(
      height: 44,
      padding: const EdgeInsets.fromLTRB(14, 0, 5, 0),
      decoration: BoxDecoration(
        color: Colors.white.op(0.5),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                if (item.hasMultiplePrices && !disabled)
                  TextSpan(
                      text: 'From ',
                      style: AppText.body(10.5,
                          color: AppColors.ink.op(0.65),
                          weight: FontWeight.w600)),
                TextSpan(
                  text: item.isSoldOut
                      ? 'Unavailable'
                      : (price == null ? 'Price N/A' : money(price)),
                  style: AppText.body(14,
                      weight: FontWeight.w800,
                      color: disabled ? AppColors.ink.op(0.5) : AppColors.ink),
                ),
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!disabled)
            GestureDetector(
              onTap: onAdd,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                        color: AppColors.ink, shape: BoxShape.circle),
                    child: const Icon(Icons.add_rounded,
                        color: Colors.white, size: 20),
                  ),
                  if (inCart > 0)
                    Positioned(
                      right: -4,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.lime,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text('$inCart',
                            style: AppText.body(10,
                                weight: FontWeight.w800,
                                color: AppColors.ink)),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Heart toggle with a springy pop; state lives in [FavoritesProvider].
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.itemId, this.size = 34});

  final int itemId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fav =
        context.select<FavoritesProvider, bool>((f) => f.isFav(itemId));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        context.read<FavoritesProvider>().toggle(itemId);
      },
      child: TweenAnimationBuilder<double>(
        key: ValueKey(fav),
        tween: Tween(begin: fav ? 0.45 : 1.0, end: 1.0),
        duration: const Duration(milliseconds: 600),
        curve: Curves.elasticOut,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white.op(0.65),
            shape: BoxShape.circle,
          ),
          child: Icon(
            fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: size * 0.56,
            color: fav ? const Color(0xFFE5484D) : AppColors.ink.op(0.6),
          ),
        ),
      ),
    );
  }
}
