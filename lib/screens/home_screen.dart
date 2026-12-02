import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/menu_models.dart';
import '../providers/cart_provider.dart';
import '../providers/menu_provider.dart';
import '../providers/nav_provider.dart';
import '../widgets/common.dart';
import '../widgets/food_card.dart';
import '../widgets/food_image.dart';
import '../widgets/nav_bar.dart';
import 'item_detail_screen.dart';

const double _chipBarHeight = 64;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  final _searchCtl = TextEditingController();
  final Map<int, GlobalKey> _sectionKeys = {};
  final ValueNotifier<int?> _active = ValueNotifier<int?>(null);
  bool _programmatic = false;
  Timer? _debounce;

  GlobalKey _keyFor(int id) => _sectionKeys.putIfAbsent(id, () => GlobalKey());

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _searchCtl.dispose();
    _active.dispose();
    super.dispose();
  }

  double get _pinnedExtent => MediaQuery.paddingOf(context).top + _chipBarHeight;

  void _onScroll() {
    if (_programmatic || !mounted) return;
    final cats = context.read<MenuProvider>().visibleCategories;
    int? current;
    final threshold = _pinnedExtent + 28;
    for (final c in cats) {
      final ctx = _keyFor(c.id).currentContext;
      final box = ctx?.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      final dy = box.localToGlobal(Offset.zero).dy;
      if (dy <= threshold) {
        current = c.id;
      } else {
        break;
      }
    }
    current ??= cats.isEmpty ? null : cats.first.id;
    if (current != _active.value) _active.value = current;
  }

  Future<void> _scrollToCategory(int id) async {
    final ctx = _keyFor(id).currentContext;
    final box = ctx?.findRenderObject();
    if (box is! RenderBox || !_scroll.hasClients) return;
    final dy = box.localToGlobal(Offset.zero).dy;
    final target = (_scroll.offset + dy - _pinnedExtent)
        .clamp(0.0, _scroll.position.maxScrollExtent)
        .toDouble();
    _active.value = id;
    _programmatic = true;
    await _scroll.animateTo(target,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic);
    _programmatic = false;
  }

  void _openItem(MenuItem item) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) =>
          ItemDetailScreen(item: item, heroTag: 'food-${item.id}'),
    ));
  }

  void _quickAdd(MenuItem item) {
    if (item.needsDetailScreen) {
      _openItem(item);
      return;
    }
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
    final menu = context.watch<MenuProvider>();
    return Scaffold(body: _body(menu));
  }

  Widget _body(MenuProvider menu) {
    switch (menu.status) {
      case MenuStatus.loading:
        return const _HomeSkeleton();
      case MenuStatus.error:
        return SafeArea(
          child: ErrorView(
            title: "Couldn't load the menu",
            message: menu.error ?? 'Please try again.',
            onRetry: () => menu.load(),
          ),
        );
      case MenuStatus.loaded:
        if (menu.categories.isEmpty) {
          return SafeArea(
            child: EmptyView(
              emoji: '\u{1F37D}\uFE0F',
              title: 'Menu is empty',
              message: 'The restaurant has not published any dishes yet.',
              actionLabel: 'Refresh',
              onAction: () => menu.load(),
            ),
          );
        }
        return _loaded(menu);
    }
  }

  Widget _loaded(MenuProvider menu) {
    final top = MediaQuery.paddingOf(context).top;
    final cats = menu.visibleCategories;
    final w = MediaQuery.sizeOf(context).width;
    final cols = w >= 900 ? 4 : (w >= 600 ? 3 : 2);
    final cardW = (w - 40 - (cols - 1) * 14) / cols;

    return RefreshIndicator(
      color: AppColors.ink,
      backgroundColor: AppColors.lime,
      edgeOffset: top + 20,
      onRefresh: () => menu.load(silent: true),
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: FadeSlideIn(child: _Header(top: top))),
          SliverToBoxAdapter(
            child: _SearchArea(controller: _searchCtl, onChanged: (v) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 250), () {
                if (mounted) context.read<MenuProvider>().setQuery(v);
              });
            }),
          ),
          if (menu.deals.isNotEmpty && !menu.hasActiveFilter)
            SliverToBoxAdapter(
              child: _OfferBanner(
                deals: menu.deals,
                onOrder: () {
                  if (cats.isNotEmpty) _scrollToCategory(cats.first.id);
                },
              ),
            ),
          if (cats.isNotEmpty)
            SliverPersistentHeader(
              pinned: true,
              delegate: _CategoryBarDelegate(
                extent: top + _chipBarHeight,
                topPadding: top,
                child: _CategoryChips(
                  categories: cats,
                  active: _active,
                  onTap: _scrollToCategory,
                ),
              ),
            ),
          if (cats.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 40),
                child: EmptyView(
                  emoji: '\u{1F50D}',
                  title: 'No dishes found',
                  message: 'Try a different name or clear the filters.',
                  actionLabel: 'Clear filters',
                  onAction: () {
                    _searchCtl.clear();
                    final m = context.read<MenuProvider>();
                    m.setQuery('');
                    if (m.vegOnly) m.toggleVeg();
                    if (m.nonVegOnly) m.toggleNonVeg();
                  },
                ),
              ),
            ),
          for (final c in cats)
            SliverToBoxAdapter(
              child: Padding(
                key: _keyFor(c.id),
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(c.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.display(24)),
                        ),
                        Text('${c.items.length} ${c.items.length == 1 ? 'dish' : 'dishes'}',
                            style: AppText.body(12.5, color: AppColors.muted)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: c.items.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        mainAxisExtent: cardW * 1.55,
                      ),
                      itemBuilder: (_, i) {
                        final item = c.items[i];
                        return FadeSlideIn(
                          index: i,
                          child: FoodCard(
                            item: item,
                            heroTag: 'food-${item.id}',
                            onOpen: () => _openItem(item),
                            onQuickAdd: () => _quickAdd(item),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          SliverToBoxAdapter(child: SizedBox(height: navBarSpace(context))),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ header
class _Header extends StatelessWidget {
  const _Header({required this.top});
  final double top;

  @override
  Widget build(BuildContext context) {
    final count = context.select<CartProvider, int>((c) => c.itemCount);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 4),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.lime, Color(0xFFC6E36B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            alignment: Alignment.center,
            child: Text(RestaurantInfo.name.substring(0, 1),
                style: AppText.display(26, color: AppColors.ink)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(RestaurantInfo.welcome,
                    style: AppText.body(13, color: AppColors.muted)),
                Text(RestaurantInfo.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.display(21)),
              ],
            ),
          ),
          CircleIconButton(
            icon: Icons.shopping_bag_outlined,
            badge: count,
            size: 52,
            onTap: () => context.read<NavProvider>().go(1),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------- search + diet
class _SearchArea extends StatelessWidget {
  const _SearchArea({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final menu = context.watch<MenuProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 58,
            padding: const EdgeInsets.only(left: 18, right: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(29),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: AppColors.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onChanged,
                    textInputAction: TextInputAction.search,
                    style: AppText.body(15),
                    cursorColor: AppColors.lime,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      hintText: 'Search dishes by name',
                      hintStyle: AppText.body(15, color: AppColors.muted),
                    ),
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (_, v, __) => v.text.isEmpty
                      ? const SizedBox(width: 10)
                      : IconButton(
                          icon: Icon(Icons.close_rounded,
                              color: AppColors.muted, size: 20),
                          onPressed: () {
                            controller.clear();
                            context.read<MenuProvider>().setQuery('');
                          },
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _DietPill(
                label: 'Veg',
                color: AppColors.veg,
                selected: menu.vegOnly,
                onTap: () => context.read<MenuProvider>().toggleVeg(),
              ),
              const SizedBox(width: 10),
              _DietPill(
                label: 'Non-veg',
                color: AppColors.nonVeg,
                selected: menu.nonVegOnly,
                onTap: () => context.read<MenuProvider>().toggleNonVeg(),
              ),
              const Spacer(),
              Text('${menu.visibleItemCount} dishes',
                  style: AppText.body(12.5, color: AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DietPill extends StatelessWidget {
  const _DietPill({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.lime : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(3.5),
                border: Border.all(color: color, width: 1.5),
              ),
              child: Center(
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(label,
                style: AppText.body(13,
                    weight: FontWeight.w700,
                    color: selected ? AppColors.ink : AppColors.text)),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ offer banner
class _OfferBanner extends StatefulWidget {
  const _OfferBanner({required this.deals, required this.onOrder});

  final List<Deal> deals;
  final VoidCallback onOrder;

  @override
  State<_OfferBanner> createState() => _OfferBannerState();
}

class _OfferBannerState extends State<_OfferBanner> {
  final _page = PageController(viewportFraction: 1);
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deals = widget.deals;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Special offers', style: AppText.display(22)),
          const SizedBox(height: 12),
          SizedBox(
            height: 150,
            child: PageView.builder(
              controller: _page,
              itemCount: deals.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => _DealCard(
                deal: deals[i],
                onOrder: widget.onOrder,
              ),
            ),
          ),
          if (deals.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < deals.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _index ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? AppColors.lime : AppColors.surfaceHigh,
                        borderRadius: BorderRadius.circular(4),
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

class _DealCard extends StatelessWidget {
  const _DealCard({required this.deal, required this.onOrder});

  final Deal deal;
  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final showDesc = deal.description.length > 4;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(30),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -26,
            bottom: -26,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.op(0.25),
              ),
              child: ClipOval(
                child: FoodImage(url: deal.imageUrl, name: 'deal'),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 130, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(deal.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.display(24, color: AppColors.ink)),
                    if (showDesc)
                      Text(deal.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(12.5,
                              color: AppColors.ink.op(0.7))),
                  ],
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: onOrder,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 11),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text('Order now',
                            style: AppText.body(13,
                                weight: FontWeight.w800,
                                color: AppColors.ink)),
                      ),
                    ),
                    if (deal.price != null && deal.price! > 0) ...[
                      const SizedBox(width: 10),
                      Text(money(deal.price!),
                          style: AppText.display(20, color: AppColors.ink)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------- category chips
class _CategoryBarDelegate extends SliverPersistentHeaderDelegate {
  _CategoryBarDelegate({
    required this.extent,
    required this.topPadding,
    required this.child,
  });

  final double extent;
  final double topPadding;
  final Widget child;

  @override
  double get minExtent => extent;
  @override
  double get maxExtent => extent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppColors.bg,
      padding: EdgeInsets.only(top: topPadding),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _CategoryBarDelegate old) => true;
}

class _CategoryChips extends StatefulWidget {
  const _CategoryChips({
    required this.categories,
    required this.active,
    required this.onTap,
  });

  final List<MenuCategory> categories;
  final ValueNotifier<int?> active;
  final ValueChanged<int> onTap;

  @override
  State<_CategoryChips> createState() => _CategoryChipsState();
}

class _CategoryChipsState extends State<_CategoryChips> {
  final Map<int, GlobalKey> _keys = {};
  final ScrollController _ctl = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.active.addListener(_follow);
  }

  @override
  void dispose() {
    widget.active.removeListener(_follow);
    _ctl.dispose();
    super.dispose();
  }

  void _follow() {
    final id = widget.active.value;
    final chipCtx = id == null ? null : _keys[id]?.currentContext;
    final chipBox = chipCtx?.findRenderObject();
    final listBox = context.findRenderObject();
    if (chipBox is! RenderBox ||
        listBox is! RenderBox ||
        !chipBox.attached ||
        !_ctl.hasClients) {
      return;
    }
    // Scroll only the chip row (never the page) so the active chip is centred.
    final chipLeft = chipBox.localToGlobal(Offset.zero).dx;
    final listLeft = listBox.localToGlobal(Offset.zero).dx;
    final target = _ctl.offset +
        (chipLeft - listLeft) -
        (listBox.size.width / 2 - chipBox.size.width / 2);
    _ctl.animateTo(
      target.clamp(0.0, _ctl.position.maxScrollExtent).toDouble(),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int?>(
      valueListenable: widget.active,
      builder: (context, activeId, _) {
        final current = activeId ?? widget.categories.first.id;
        return ListView.separated(
          controller: _ctl,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          itemCount: widget.categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final c = widget.categories[i];
            final selected = c.id == current;
            return GestureDetector(
              key: _keys.putIfAbsent(c.id, () => GlobalKey()),
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onTap(c.id);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
                decoration: BoxDecoration(
                  color: selected ? AppColors.lime : AppColors.surface,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? Colors.white.op(0.55)
                            : AppColors.fallbackBases[i % AppColors.fallbackBases.length]
                                .op(0.85),
                      ),
                      alignment: Alignment.center,
                      child: Text(foodEmoji(c.name),
                          style: const TextStyle(fontSize: 18)),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 150),
                      child: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(13.5,
                            weight: FontWeight.w700,
                            color: selected ? AppColors.ink : AppColors.text),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ---------------------------------------------------------------- skeleton
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final w = MediaQuery.sizeOf(context).width;
    final cardW = (w - 54) / 2;
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const ShimmerBox(width: 52, height: 52, radius: 26),
            const SizedBox(width: 12),
            const Expanded(child: ShimmerBox(height: 40, radius: 14)),
            const SizedBox(width: 12),
            const ShimmerBox(width: 52, height: 52, radius: 26),
          ]),
          const SizedBox(height: 18),
          const ShimmerBox(height: 58, radius: 29),
          const SizedBox(height: 22),
          const ShimmerBox(height: 150, radius: 30),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              children: const [
                ShimmerBox(width: 120, radius: 24),
                SizedBox(width: 10),
                ShimmerBox(width: 120, radius: 24),
                SizedBox(width: 10),
                ShimmerBox(width: 120, radius: 24),
                SizedBox(width: 10),
                ShimmerBox(width: 120, radius: 24),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: List.generate(
              4,
              (_) => ShimmerBox(width: cardW, height: cardW * 1.55, radius: 28),
            ),
          ),
        ],
      ),
    );
  }
}
