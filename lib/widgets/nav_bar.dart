import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';

class _NavSpec {
  const _NavSpec(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const _specs = <_NavSpec>[
  _NavSpec('Home', Icons.home_outlined, Icons.home_rounded),
  _NavSpec('Cart', Icons.shopping_bag_outlined, Icons.shopping_bag_rounded),
  _NavSpec('Favorites', Icons.favorite_border_rounded, Icons.favorite_rounded),
  _NavSpec('Settings', Icons.settings_outlined, Icons.settings_rounded),
];

/// Vertical space the floating nav bar occupies at the bottom of a tab, so
/// scrollable content can leave room for it.
double navBarSpace(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom + 6 + 70 + 12 + 10;

/// Floating bottom navigation. The selected tab is a pill that slides to the
/// tapped tab while its icon and label morph into the new page's.
class AnimatedNavBar extends StatelessWidget {
  const AnimatedNavBar({
    super.key,
    required this.index,
    required this.onTap,
    this.cartCount = 0,
  });

  final int index;
  final ValueChanged<int> onTap;
  final int cartCount;

  static const _dur = Duration(milliseconds: 460);
  static const _curve = Curves.easeInOutCubicEmphasized;
  static const _pad = 8.0;
  static const _border = 1.0; // Border.all default width, inside the box

  /// Width the selected pill needs for its icon + label (+ cart badge).
  double _pillWidth(int i) {
    final tp = TextPainter(
      text: TextSpan(
        text: _specs[i].label,
        style: AppText.body(14.5, weight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final badge = (i == 1 && cartCount > 0) ? 6 + 22 : 0;
    // 8 left padding + 34 icon + 8 gap + text + badge + 16 right padding
    return 8 + 34 + 8 + tp.width.ceilToDouble() + badge + 16;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final avail = MediaQuery.sizeOf(context).width - 32;
    const n = 4;

    var u = 58.0; // width of an unselected tab
    var s = _pillWidth(index); // width of the selected pill
    const extra = _pad * 2 + _border * 2;
    var barW = s + u * (n - 1) + extra;
    if (barW > avail) {
      u = (avail - s - extra) / (n - 1);
      barW = avail;
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 6, 16, bottom + 12),
      child: Align(
        alignment: Alignment.center,
        heightFactor: 1,
        // The whole bar hugs its content and animates as the label changes.
        child: AnimatedContainer(
          duration: _dur,
          curve: _curve,
          width: barW,
          height: 52 + _pad * 2 + _border * 2,
          padding: const EdgeInsets.all(_pad),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: AppColors.surfaceHigh),
            boxShadow: [
              BoxShadow(
                color: Colors.black.op(AppColors.dark ? 0.4 : 0.12),
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: _dur,
                curve: _curve,
                left: index * u,
                top: 0,
                bottom: 0,
                width: s,
                child: _Pill(
                  spec: _specs[index],
                  badge: index == 1 ? cartCount : 0,
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < n; i++)
                    AnimatedContainer(
                      duration: _dur,
                      curve: _curve,
                      width: i == index ? s : u,
                      height: 52,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(i),
                        child: Center(
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 220),
                            opacity: i == index ? 0 : 1,
                            child: _TabIcon(
                              spec: _specs[i],
                              badge: i == 1 ? cartCount : 0,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabIcon extends StatelessWidget {
  const _TabIcon({required this.spec, required this.badge});
  final _NavSpec spec;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(spec.icon, size: 25, color: AppColors.muted),
        if (badge > 0)
          Positioned(
            right: -8,
            top: -6,
            child: _Badge(count: badge),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      constraints: const BoxConstraints(minWidth: 17),
      decoration: BoxDecoration(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.surface, width: 1.6),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        style: AppText.body(10, weight: FontWeight.w800, color: AppColors.ink),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.spec, required this.badge});
  final _NavSpec spec;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final fg = AppColors.dark ? AppColors.ink : Colors.white;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.text,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: anim,
                  child: RotationTransition(
                    turns: Tween<double>(begin: -0.12, end: 0).animate(anim),
                    child: child,
                  ),
                ),
                child: Container(
                  key: ValueKey(spec.label),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.lime,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(spec.activeIcon, size: 19, color: AppColors.ink),
                ),
              ),
              const SizedBox(width: 8),
              ClipRect(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  transitionBuilder: (child, anim) => SlideTransition(
                    position: Tween<Offset>(
                            begin: const Offset(0, 0.9), end: Offset.zero)
                        .animate(CurvedAnimation(
                            parent: anim, curve: Curves.easeOutCubic)),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Text(
                    spec.label,
                    key: ValueKey(spec.label),
                    style: AppText.body(14.5,
                        weight: FontWeight.w800, color: fg),
                  ),
                ),
              ),
              if (badge > 0) ...[
                const SizedBox(width: 6),
                _Badge(count: badge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
