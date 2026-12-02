import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/menu_models.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/menu_provider.dart';
import '../providers/nav_provider.dart';
import '../widgets/common.dart';
import '../widgets/food_card.dart';
import '../widgets/nav_bar.dart';
import 'item_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  void _open(BuildContext context, MenuItem item) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ItemDetailScreen(item: item),
    ));
  }

  void _quickAdd(BuildContext context, MenuItem item) {
    if (item.needsDetailScreen) {
      _open(context, item);
      return;
    }
    HapticFeedback.lightImpact();
    context.read<CartProvider>().addSimple(item);
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      duration: const Duration(milliseconds: 1400),
      margin: EdgeInsets.fromLTRB(16, 0, 16, navBarSpace(context)),
      content: Text('${item.name} added to basket'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final fav = context.watch<FavoritesProvider>();
    final menu = context.watch<MenuProvider>();

    final byId = <int, MenuItem>{
      for (final c in menu.categories)
        for (final i in c.items) i.id: i,
    };
    final items = <MenuItem>[
      for (final id in fav.ids.reversed)
        if (byId[id] != null) byId[id]!,
    ];

    final w = MediaQuery.sizeOf(context).width;
    final cols = w >= 900 ? 4 : (w >= 600 ? 3 : 2);
    final cardW = (w - 40 - (cols - 1) * 14) / cols;

    Widget body;
    if (items.isEmpty && menu.status == MenuStatus.loading) {
      body = Center(child: CircularProgressIndicator(color: AppColors.lime));
    } else if (items.isEmpty) {
      body = EmptyView(
        emoji: '❤️',
        title: 'No favorites yet',
        message: 'Tap the heart on any dish and it will be saved here.',
        actionLabel: 'Browse menu',
        onAction: () => context.read<NavProvider>().go(0),
      );
    } else {
      body = GridView.builder(
        padding: EdgeInsets.fromLTRB(20, 8, 20, navBarSpace(context)),
        itemCount: items.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          mainAxisExtent: cardW * 1.55,
        ),
        itemBuilder: (_, i) {
          final item = items[i];
          return FadeSlideIn(
            key: ValueKey(item.id),
            index: i,
            child: FoodCard(
              item: item,
              onOpen: () => _open(context, item),
              onQuickAdd: () => _quickAdd(context, item),
            ),
          );
        },
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text('Favorites', style: AppText.display(32)),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      '${items.length} ${items.length == 1 ? 'dish' : 'dishes'}',
                      key: ValueKey(items.length),
                      style: AppText.body(13, color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
