import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_item.dart';

class CartStorage {
  static const _key = 'foodchow_cart_v1';

  Future<List<CartItem>> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return list
          .whereType<Map>()
          .map((e) => CartItem.fromJson(Map<String, dynamic>.from(e)))
          .where((c) => c.itemId != 0)
          .toList();
    } catch (_) {
      return []; // corrupted storage should never crash the app
    }
  }

  Future<void> write(List<CartItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _key, jsonEncode(items.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }
}
