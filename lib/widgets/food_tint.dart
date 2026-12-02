import 'package:flutter/material.dart';

import '../core/image_colors.dart';
import '../core/theme.dart';

/// Gives its builder a [FoodTint] that matches the dish photo. Starts with a
/// pastel from the palette and cross-fades to the photo's real colour as
/// soon as it has been read.
class FoodTintBuilder extends StatefulWidget {
  const FoodTintBuilder({
    super.key,
    required this.imageUrl,
    required this.seed,
    required this.builder,
  });

  final String? imageUrl;
  final int seed;
  final Widget Function(BuildContext context, FoodTint tint) builder;

  @override
  State<FoodTintBuilder> createState() => _FoodTintBuilderState();
}

class _FoodTintBuilderState extends State<FoodTintBuilder> {
  late FoodTint _tint;

  @override
  void initState() {
    super.initState();
    _tint = FoodTint.fallback(widget.seed);
    _resolve();
  }

  @override
  void didUpdateWidget(FoodTintBuilder old) {
    super.didUpdateWidget(old);
    if (old.imageUrl != widget.imageUrl) {
      _tint = FoodTint.fallback(widget.seed);
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final url = widget.imageUrl;
    if (url == null) return;
    final c = await ImageColors.dominant(url);
    if (!mounted || c == null || url != widget.imageUrl) return;
    setState(() => _tint = FoodTint.fromBase(c));
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _tint);
}
