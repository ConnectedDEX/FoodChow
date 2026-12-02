import 'package:flutter/material.dart';

String money(double v) {
  final whole = v == v.roundToDouble();
  return '\u20B9${whole ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';
}

extension ColorOpacityX on Color {
  /// Version-proof replacement for withOpacity / withValues.
  Color op(double opacity) => withAlpha((opacity * 255).round().clamp(0, 255).toInt());
}

/// Picks an emoji for the placeholder / category chip from the dish name.
String foodEmoji(String name) {
  final n = name.toLowerCase();
  const map = <String, String>{
    'pizza': '\u{1F355}',
    'burger': '\u{1F354}',
    '\u0AAC\u0AB0\u0ACD\u0A97\u0AB0': '\u{1F354}',
    'pasta': '\u{1F35D}',
    'cake': '\u{1F370}',
    'paneer': '\u{1F9C0}',
    'noodle': '\u{1F35C}',
    'manchurian': '\u{1F961}',
    'chinese': '\u{1F961}',
    'take away': '\u{1F961}',
    'soup': '\u{1F372}',
    'rice': '\u{1F35A}',
    'biryani': '\u{1F35A}',
    'roll': '\u{1F32F}',
    'tandoor': '\u{1F362}',
    'tikka': '\u{1F362}',
    'naan': '\u{1FAD3}',
    'roti': '\u{1FAD3}',
    'sandwich': '\u{1F96A}',
    'fries': '\u{1F35F}',
    'sabji': '\u{1F35B}',
    'curry': '\u{1F35B}',
    'gravy': '\u{1F35B}',
    'dal': '\u{1F35B}',
    'chilli': '\u{1F336}\uFE0F',
    'coffee': '\u2615',
    'ice cream': '\u{1F368}',
  };
  for (final e in map.entries) {
    if (n.contains(e.key)) return e.value;
  }
  return '\u{1F37D}\uFE0F';
}

/// Bundled illustration for a dish with no photo from the API.
String foodAsset(String name) {
  final n = name.toLowerCase();
  bool has(String k) => n.contains(k);
  String f(String x) => 'assets/food/$x.jpg';
  if (has('noodle')) return f('noodles');
  if (has('rice')) return f('fried_rice');
  if (has('kulcha')) return f('kulcha');
  if (has('paratha')) return f('paratha');
  if (has('nan') || has('naan')) return f('naan');
  if (has('roti')) return f('roti');
  if (has('manchurian dry') || has('dotcom') || has('lollypop')) {
    return f('manchurian_dry');
  }
  if (has('65') || has('crispy') || has('potato')) return f('crispy');
  if (has('palak')) return f('paneer_green');
  if (has('paneer') || has('panner')) {
    return (has('schezwan') || has('tufani') || has('handi') || has('chilli'))
        ? f('paneer_red')
        : f('paneer_orange');
  }
  if (has('schezwan') || has('tufani') || has('manchurian') || has('hybra')) {
    return f('veg_red');
  }
  return f('veg_brown');
}

/// Search keywords for a real stock photo of the dish.
String foodKeyword(String name) {
  final n = name.toLowerCase();
  bool has(String k) => n.contains(k);
  if (has('noodle')) return 'noodles,chinese';
  if (has('rice')) return 'friedrice';
  if (has('kulcha')) return 'kulcha,indianbread';
  if (has('paratha')) return 'paratha,indianbread';
  if (has('nan') || has('naan')) return 'naan,bread';
  if (has('roti')) return 'roti,indianbread';
  if (has('manchurian')) return 'manchurian,indochinese';
  if (has('65') || has('crispy') || has('potato') || has('lollypop')) {
    return 'crispy,indochinese,appetizer';
  }
  if (has('palak')) return 'palakpaneer';
  if (has('paneer') || has('panner')) return 'paneer,curry';
  if (has('schezwan')) return 'schezwan,indochinese';
  return 'indiancurry';
}
