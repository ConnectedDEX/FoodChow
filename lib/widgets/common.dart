import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';

import '../core/formatters.dart';
import '../core/theme.dart';

class VegBadge extends StatelessWidget {
  const VegBadge({super.key, required this.isVeg, this.size = 16});

  final bool isVeg;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = isVeg ? AppColors.veg : AppColors.nonVeg;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: c, width: 1.6),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: Container(
          width: size * 0.45,
          height: size * 0.45,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class ShimmerBox extends StatelessWidget {
  const ShimmerBox({super.key, this.height, this.width, this.radius = 20});

  final double? height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surfaceHigh,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.badge = 0,
    this.size = 48,
    this.background,
  });

  final IconData icon;
  final VoidCallback onTap;
  final int badge;
  final double size;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(color: background ?? AppColors.surface, shape: BoxShape.circle),
              child: Icon(icon, size: size * 0.46, color: AppColors.text),
            ),
            if (badge > 0)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  constraints: const BoxConstraints(minWidth: 20),
                  decoration: BoxDecoration(
                    color: AppColors.lime,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.bg, width: 2),
                  ),
                  child: Text(
                    '$badge',
                    textAlign: TextAlign.center,
                    style: AppText.body(11,
                        weight: FontWeight.w800, color: AppColors.ink),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The big white pill button from the reference ("Add to Basket").
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailing,
    this.loading = false,
    this.color,
    this.foreground,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? trailing;
  final bool loading;
  final Color? color;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    // White pill in dark mode, accent green in light mode; dark text on both.
    final color = this.color ?? (AppColors.dark ? Colors.white : AppColors.lime);
    final foreground = this.foreground ?? AppColors.ink;
    return GestureDetector(
      onTap: enabled ? onPressed : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: enabled ? color : color.op(0.25),
          borderRadius: BorderRadius.circular(29),
        ),
        child: Center(
          child: loading
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.6, color: foreground))
              : Row(
                  mainAxisAlignment: trailing == null
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.spaceBetween,
                  children: [
                    Text(label,
                        style: AppText.body(16,
                            weight: FontWeight.w800,
                            color: enabled ? foreground : AppColors.muted)),
                    if (trailing != null) trailing!,
                  ],
                ),
        ),
      ),
    );
  }
}

class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    this.deleteAtOne = false,
    this.compact = false,
  });

  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final bool deleteAtOne;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final h = compact ? 38.0 : 58.0;
    final showDelete = deleteAtOne && quantity <= 1;
    final canDec = showDelete || quantity > 1;
    return Container(
      height: h,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(h / 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepBtn(
            icon: showDelete ? Icons.delete_outline_rounded : Icons.remove_rounded,
            onTap: canDec
                ? () {
                    HapticFeedback.selectionClick();
                    onDecrement();
                  }
                : null,
            size: h,
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, anim) => ScaleTransition(
                scale: anim, child: FadeTransition(opacity: anim, child: child)),
            child: SizedBox(
              key: ValueKey(quantity),
              width: compact ? 26 : 34,
              child: Text('$quantity',
                  textAlign: TextAlign.center,
                  style: AppText.body(compact ? 15 : 18,
                      weight: FontWeight.w800)),
            ),
          ),
          _StepBtn(
            icon: Icons.add_rounded,
            onTap: quantity < 99
                ? () {
                    HapticFeedback.selectionClick();
                    onIncrement();
                  }
                : null,
            size: h,
          ),
        ],
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, required this.onTap, required this.size});

  final IconData icon;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: size * 0.85,
        height: size,
        child: Icon(icon,
            size: size * 0.44,
            color: onTap == null ? AppColors.muted.op(0.4) : AppColors.text),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry, this.title = 'Something went wrong'});

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                  color: AppColors.surface, shape: BoxShape.circle),
              child: const Icon(Icons.cloud_off_rounded,
                  size: 42, color: AppColors.danger),
            ),
            const SizedBox(height: 20),
            Text(title, style: AppText.display(26)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: AppText.body(14, color: AppColors.muted, height: 1.4)),
            const SizedBox(height: 24),
            SizedBox(
              width: 180,
              child: PillButton(
                label: 'Try again',
                onPressed: onRetry,
                color: AppColors.lime,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.emoji,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String emoji;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                    color: AppColors.surface, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 52)),
              ),
            ),
            const SizedBox(height: 22),
            Text(title, style: AppText.display(28)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: AppText.body(14, color: AppColors.muted, height: 1.4)),
            if (actionLabel != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: 200,
                child: PillButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  color: AppColors.lime,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Fades and slides a child up the first time it is built. [index] staggers
/// neighbouring items so grids "cascade" in.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + (index % 6) * 70),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 26 * (1 - v)), child: c),
      ),
      child: child,
    );
  }
}
