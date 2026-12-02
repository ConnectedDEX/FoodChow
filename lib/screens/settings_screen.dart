import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/common.dart';
import '../widgets/nav_bar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppThemeMode? _local;

  void _pick(AppThemeMode m) {
    HapticFeedback.selectionClick();
    final themeProvider = context.read<ThemeProvider>();
    setState(() => _local = m); // slide the selector first...
    Future.delayed(const Duration(milliseconds: 320), () {
      themeProvider.setMode(m); // ...then switch the whole app theme
    });
  }

  Future<bool> _confirm(String title, String message, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(title, style: AppText.display(24)),
        content:
            Text(message, style: AppText.body(14, color: AppColors.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: AppText.body(14, color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action,
                style: AppText.body(14,
                    weight: FontWeight.w800, color: AppColors.danger)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  void _toast(String msg) {
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      duration: const Duration(milliseconds: 1400),
      margin: EdgeInsets.fromLTRB(16, 0, 16, navBarSpace(context)),
      content: Text(msg),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final mode = _local ?? context.watch<ThemeProvider>().mode;
    final favCount = context.select<FavoritesProvider, int>((f) => f.count);
    final cartEmpty = context.select<CartProvider, bool>((c) => c.isEmpty);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 16, 20, navBarSpace(context)),
          children: [
            FadeSlideIn(
              child: Text('Settings', style: AppText.display(32)),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              index: 1,
              child: _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _SunMoon(dark: AppColors.dark),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Appearance',
                                  style: AppText.body(17,
                                      weight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(
                                AppColors.dark
                                    ? 'Dark theme is on'
                                    : 'Light theme is on',
                                style: AppText.body(13,
                                    color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _ModeSelector(value: mode, onChanged: _pick),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FadeSlideIn(
              index: 2,
              child: _Card(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    _Tile(
                      icon: Icons.favorite_border_rounded,
                      title: 'Clear favorites',
                      subtitle: favCount == 0
                          ? 'Nothing saved yet'
                          : '$favCount saved ${favCount == 1 ? 'dish' : 'dishes'}',
                      enabled: favCount > 0,
                      onTap: () async {
                        final fav = context.read<FavoritesProvider>();
                        if (await _confirm(
                            'Clear favorites?',
                            'All your saved dishes will be removed.',
                            'Clear')) {
                          fav.clear();
                          if (mounted) _toast('Favorites cleared');
                        }
                      },
                    ),
                    Divider(
                        height: 1,
                        indent: 70,
                        endIndent: 18,
                        color: AppColors.surfaceHigh),
                    _Tile(
                      icon: Icons.shopping_bag_outlined,
                      title: 'Clear basket',
                      subtitle: cartEmpty ? 'Basket is empty' : 'Remove all items',
                      enabled: !cartEmpty,
                      onTap: () async {
                        final cart = context.read<CartProvider>();
                        if (await _confirm(
                            'Clear basket?',
                            'All items will be removed from your basket.',
                            'Clear')) {
                          await cart.clear();
                          if (mounted) _toast('Basket cleared');
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FadeSlideIn(
              index: 3,
              child: _Card(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    _Tile(
                      icon: Icons.storefront_outlined,
                      title: RestaurantInfo.name,
                      subtitle: 'Shop ID ${ApiConstants.shopId}',
                    ),
                    Divider(
                        height: 1,
                        indent: 70,
                        endIndent: 18,
                        color: AppColors.surfaceHigh),
                    const _Tile(
                      icon: Icons.info_outline_rounded,
                      title: 'Version',
                      subtitle: '1.0.0',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.surfaceHigh),
      ),
      child: child,
    );
  }
}

class _SunMoon extends StatelessWidget {
  const _SunMoon({required this.dark});
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: dark ? const Color(0xFF2B3A5A) : AppColors.yellow,
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        transitionBuilder: (child, anim) => RotationTransition(
          turns: Tween<double>(begin: 0.25, end: 0).animate(anim),
          child: ScaleTransition(scale: anim, child: child),
        ),
        child: Icon(
          dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
          key: ValueKey(dark),
          color: dark ? const Color(0xFFBFD0FF) : AppColors.ink,
          size: 26,
        ),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.value, required this.onChanged});
  final AppThemeMode value;
  final ValueChanged<AppThemeMode> onChanged;

  static const _labels = <AppThemeMode, String>{
    AppThemeMode.system: 'System',
    AppThemeMode.light: 'Light',
    AppThemeMode.dark: 'Dark',
  };
  static const _icons = <AppThemeMode, IconData>{
    AppThemeMode.system: Icons.brightness_auto_rounded,
    AppThemeMode.light: Icons.light_mode_rounded,
    AppThemeMode.dark: Icons.dark_mode_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final modes = AppThemeMode.values;
    final idx = modes.indexOf(value);
    return Container(
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeInOutCubicEmphasized,
              alignment: Alignment(idx - 1.0, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / 3,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.lime,
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                for (final m in modes)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(m),
                      child: Center(
                        child: TweenAnimationBuilder<Color?>(
                          tween: ColorTween(
                              end: m == value ? AppColors.ink : AppColors.muted),
                          duration: const Duration(milliseconds: 300),
                          builder: (_, c, __) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_icons[m], size: 18, color: c),
                              const SizedBox(width: 6),
                              Text(_labels[m]!,
                                  style: AppText.body(13.5,
                                      weight: FontWeight.w800, color: c)),
                            ],
                          ),
                        ),
                      ),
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

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                shape: BoxShape.circle,
              ),
              child: Icon(icon,
                  size: 20,
                  color: enabled ? AppColors.text : AppColors.muted),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: AppText.body(15,
                          weight: FontWeight.w700,
                          color: enabled ? AppColors.text : AppColors.muted)),
                  const SizedBox(height: 1),
                  Text(subtitle,
                      style: AppText.body(12.5, color: AppColors.muted)),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
