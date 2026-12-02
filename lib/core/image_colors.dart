import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'constants.dart';

/// Reads the dominant *colourful* hue of a network image (ignores white
/// plates, black shadows and greys) so the UI can be tinted to match the
/// food. Results are cached per URL.
class ImageColors {
  static final Map<String, Future<Color?>> _cache = {};

  static Future<Color?> dominant(String url) =>
      _cache.putIfAbsent(url, () async {
        // The photo may live in any of several folders: try each in turn.
        for (final candidate in ApiConstants.candidatesFor(url)) {
          final c = await _compute(candidate);
          if (c != null) return c;
        }
        return null;
      });

  static Future<Color?> _compute(String url) async {
    try {
      final provider = ResizeImage(CachedNetworkImageProvider(url), width: 48);
      final stream = provider.resolve(ImageConfiguration.empty);
      final completer = Completer<ui.Image>();
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          if (!completer.isCompleted) completer.complete(info.image.clone());
          stream.removeListener(listener);
        },
        onError: (Object e, StackTrace? st) {
          if (!completer.isCompleted) completer.completeError(e);
          stream.removeListener(listener);
        },
      );
      stream.addListener(listener);

      final image = await completer.future.timeout(const Duration(seconds: 12));
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      if (data == null) return null;
      return _pickColor(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static Color? _pickColor(List<int> bytes) {
    const bins = 12;
    final weight = List<double>.filled(bins, 0);
    final sx = List<double>.filled(bins, 0);
    final sy = List<double>.filled(bins, 0);
    final sat = List<double>.filled(bins, 0);

    for (var i = 0; i + 3 < bytes.length; i += 4) {
      if (bytes[i + 3] < 200) continue;
      final r = bytes[i] / 255.0;
      final g = bytes[i + 1] / 255.0;
      final b = bytes[i + 2] / 255.0;
      final maxC = math.max(r, math.max(g, b));
      final minC = math.min(r, math.min(g, b));
      final d = maxC - minC;
      if (d == 0 || maxC < 0.28 || maxC > 0.97) continue;
      final s = d / maxC;
      if (s < 0.28) continue;

      double h;
      if (maxC == r) {
        h = 60 * (((g - b) / d) % 6);
      } else if (maxC == g) {
        h = 60 * (((b - r) / d) + 2);
      } else {
        h = 60 * (((r - g) / d) + 4);
      }
      if (h < 0) h += 360;

      final bin = (h / 30).floor() % bins;
      final w = s * maxC;
      final rad = h * math.pi / 180;
      weight[bin] += w;
      sx[bin] += math.cos(rad) * w;
      sy[bin] += math.sin(rad) * w;
      sat[bin] += s * w;
    }

    var best = 0;
    for (var i = 1; i < bins; i++) {
      if (weight[i] > weight[best]) best = i;
    }
    if (weight[best] <= 0) return null;

    var hue = math.atan2(sy[best], sx[best]) * 180 / math.pi;
    if (hue < 0) hue += 360;
    final s = (sat[best] / weight[best]).clamp(0.0, 1.0).toDouble();
    return HSVColor.fromAHSV(1, hue, s, 0.85).toColor();
  }
}
