import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';
import '../models/menu_models.dart';
import '../services/cart_storage.dart';

class CartProvider extends ChangeNotifier {
  CartProvider(this._storage);

  final CartStorage _storage;
  final List<CartItem> _items = [];

  /// Increments on every add - used to trigger the cart-bar pulse animation.
  int addPulse = 0;

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get itemCount => _items.fold(0, (s, e) => s + e.quantity);

  /// Cart total = sum of all item totals.
  double get subtotal => _items.fold(0.0, (s, e) => s + e.total);
  double get total => subtotal;

  int countForItem(int itemId) => _items
      .where((e) => e.itemId == itemId)
      .fold(0, (s, e) => s + e.quantity);

  Future<void> load() async {
    final saved = await _storage.read();
    _items
      ..clear()
      ..addAll(saved);
    notifyListeners();
  }

  void _commit() {
    notifyListeners();
    _storage.write(_items); // fire and forget
  }

  /// Adds an item, merging with an identical line if one exists.
  void add(CartItem item) {
    final i = _items.indexWhere((e) => e.key == item.key);
    if (i >= 0) {
      _items[i] =
          _items[i].copyWith(quantity: math.min(99, _items[i].quantity + item.quantity));
    } else {
      _items.add(item);
    }
    addPulse++;
    _commit();
  }

  /// Quick-add for dishes with no sizes / extras.
  void addSimple(MenuItem item) {
    final price = item.startingPrice;
    if (price == null || item.isSoldOut) return;
    add(CartItem(
      itemId: item.id,
      name: item.name,
      imageUrl: item.imageUrl,
      isVeg: item.isVeg,
      sizeId: item.defaultSizeId,
      sizeName: null,
      basePrice: price,
      extras: const [],
      prefs: const [],
      note: '',
      quantity: 1,
    ));
  }

  void changeQuantity(String key, int delta) {
    final i = _items.indexWhere((e) => e.key == key);
    if (i < 0) return;
    final q = _items[i].quantity + delta;
    if (q <= 0) {
      _items.removeAt(i);
    } else {
      _items[i] = _items[i].copyWith(quantity: math.min(99, q));
    }
    _commit();
  }

  /// Replaces a line after the customer edits its customisations.
  void replace(String oldKey, CartItem updated) {
    final idx = _items.indexWhere((e) => e.key == oldKey);
    if (idx < 0) {
      add(updated);
      return;
    }
    _items.removeAt(idx);
    final existing = _items.indexWhere((e) => e.key == updated.key);
    if (existing >= 0) {
      _items[existing] = _items[existing].copyWith(
          quantity: math.min(99, _items[existing].quantity + updated.quantity));
    } else {
      _items.insert(math.min(idx, _items.length), updated);
    }
    _commit();
  }

  int indexOfKey(String key) => _items.indexWhere((e) => e.key == key);

  void remove(String key) {
    _items.removeWhere((e) => e.key == key);
    _commit();
  }

  void restore(CartItem item, int index) {
    _items.insert(math.min(index, _items.length), item);
    _commit();
  }

  Future<void> clear() async {
    _items.clear();
    notifyListeners();
    await _storage.write(_items);
  }
}
