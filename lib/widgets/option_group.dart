import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Card for one extras / preferences group, with a Required / Optional tag,
/// a selection hint and an inline validation message.
class OptionGroupCard extends StatelessWidget {
  const OptionGroupCard({
    super.key,
    required this.title,
    required this.isRequired,
    required this.hint,
    required this.children,
    this.error,
  });

  final String title;
  final bool isRequired;
  final String hint;
  final String? error;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final hasError = error != null;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: hasError ? AppColors.danger : Colors.transparent,
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: AppText.body(16, weight: FontWeight.w800)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isRequired
                      ? AppColors.yellow.withAlpha(46)
                      : AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isRequired ? 'Required' : 'Optional',
                  style: AppText.body(11,
                      weight: FontWeight.w800,
                      color: isRequired ? AppColors.yellow : AppColors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(hint, style: AppText.body(12, color: AppColors.muted)),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topLeft,
            child: hasError
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            size: 16, color: AppColors.danger),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(error!,
                              style: AppText.body(12.5,
                                  weight: FontWeight.w700,
                                  color: AppColors.danger)),
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

class OptionRow extends StatelessWidget {
  const OptionRow({
    super.key,
    required this.label,
    required this.selected,
    required this.single,
    required this.enabled,
    required this.onTap,
    this.priceText,
    this.disabledReason,
  });

  final String label;
  final String? priceText;
  final String? disabledReason;
  final bool selected;
  final bool single;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dim = !enabled && !selected;
    return InkWell(
      onTap: enabled || selected ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: Opacity(
        opacity: dim ? 0.45 : 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: selected ? AppColors.lime : Colors.transparent,
                  shape: single ? BoxShape.circle : BoxShape.rectangle,
                  borderRadius: single ? null : BorderRadius.circular(7),
                  border: Border.all(
                    color: selected ? AppColors.lime : AppColors.muted,
                    width: 1.6,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check_rounded,
                        size: 16, color: AppColors.ink)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppText.body(15,
                          weight: selected ? FontWeight.w700 : FontWeight.w500),
                    ),
                    if (disabledReason != null)
                      Text(disabledReason!,
                          style: AppText.body(11.5,
                              color: AppColors.danger,
                              weight: FontWeight.w600)),
                  ],
                ),
              ),
              if (priceText != null)
                Text(priceText!,
                    style: AppText.body(14,
                        weight: FontWeight.w700, color: AppColors.lime)),
            ],
          ),
        ),
      ),
    );
  }
}
