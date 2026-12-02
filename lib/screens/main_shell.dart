import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/cart_provider.dart';
import '../providers/nav_provider.dart';
import '../widgets/nav_bar.dart';
import 'cart_screen.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

/// Hosts the four tabs and the animated bottom navigation bar.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavProvider>();
    final cartCount =
        context.select<CartProvider, int>((c) => c.itemCount);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: _TabFader(
              index: nav.index,
              children: const [
                HomeScreen(),
                CartScreen(),
                FavoritesScreen(),
                SettingsScreen(),
              ],
            ),
          ),
          // Floats above the page content.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedNavBar(
              index: nav.index,
              cartCount: cartCount,
              onTap: (i) {
                HapticFeedback.selectionClick();
                context.read<NavProvider>().go(i);
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps every tab alive (scroll positions survive) and fades / slides the
/// newly selected one in.
class _TabFader extends StatefulWidget {
  const _TabFader({required this.index, required this.children});
  final int index;
  final List<Widget> children;

  @override
  State<_TabFader> createState() => _TabFaderState();
}

class _TabFaderState extends State<_TabFader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant _TabFader old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => Opacity(
        opacity: curved.value,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - curved.value)),
          child: child,
        ),
      ),
      child: IndexedStack(index: widget.index, children: widget.children),
    );
  }
}
