import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/formatters.dart';
import 'common.dart';

class FoodPlaceholder extends StatelessWidget {
  const FoodPlaceholder({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white.op(0.35),
      alignment: Alignment.center,
      child: FittedBox(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(foodEmoji(name), style: const TextStyle(fontSize: 64)),
        ),
      ),
    );
  }
}

/// Network image that never shows a broken state: shows the emoji while
/// loading, tries each known image folder, then falls back to a stock photo.
class FoodImage extends StatelessWidget {
  const FoodImage({
    super.key,
    required this.url,
    required this.name,
    this.fit = BoxFit.cover,
  });

  final String? url;
  final String name;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    // Chain: API photo (trying each folder) -> real stock photo by dish name
    // -> bundled drawing -> emoji.
    final stock = _StockPhoto(name: name, fit: fit);
    final u = url;
    if (u == null) return stock;
    final urls = ApiConstants.candidatesFor(u);
    if (urls.isEmpty) return stock;
    return _TryUrls(
      urls: urls,
      index: 0,
      original: u,
      name: name,
      fit: fit,
      fallback: stock,
    );
  }
}

class _TryUrls extends StatelessWidget {
  const _TryUrls({
    required this.urls,
    required this.index,
    required this.original,
    required this.name,
    required this.fit,
    required this.fallback,
  });

  final List<String> urls;
  final int index;
  final String original;
  final String name;
  final BoxFit fit;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final current = urls[index];
    return CachedNetworkImage(
      imageUrl: current,
      fit: fit,
      memCacheWidth: 700,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (_, __) => FoodPlaceholder(name: name),
      imageBuilder: (context, provider) {
        ApiConstants.rememberWinner(current);
        return Image(image: provider, fit: fit);
      },
      errorWidget: (_, __, ___) {
        if (index + 1 < urls.length) {
          return _TryUrls(
            urls: urls,
            index: index + 1,
            original: original,
            name: name,
            fit: fit,
            fallback: fallback,
          );
        }
        ApiConstants.rememberMissing(original);
        return fallback;
      },
    );
  }
}

/// Real stock photo of the dish (fetched by keyword). While it loads, or if
/// it fails / offline, the bundled illustration is shown, then the emoji.
class _StockPhoto extends StatelessWidget {
  const _StockPhoto({required this.name, required this.fit});

  final String name;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final fallback = Image.asset(
      foodAsset(name),
      fit: fit,
      errorBuilder: (_, __, ___) => FoodPlaceholder(name: name),
    );
    // `lock` keeps the same photo for the same dish name.
    final lock = name.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0xFFFF);
    return CachedNetworkImage(
      imageUrl:
          'https://loremflickr.com/600/450/${foodKeyword(name)}?lock=$lock',
      fit: fit,
      memCacheWidth: 700,
      fadeInDuration: const Duration(milliseconds: 300),
      placeholder: (_, __) => fallback,
      errorWidget: (_, __, ___) => fallback,
    );
  }
}
