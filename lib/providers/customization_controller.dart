import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';
import '../models/extras_models.dart';
import '../models/menu_models.dart';
import '../services/api_service.dart';

enum LoadState { loading, loaded, error }

/// All business logic of the item detail screen: size selection, extras,
/// preferences, validation, live pricing.
class CustomizationController extends ChangeNotifier {
  CustomizationController({
    required this.item,
    required this.api,
    this.editing,
  }) {
    quantity = editing?.quantity ?? 1;
    note = editing?.note ?? '';
    if (item.usesSizes) selectedSize = _initialSize();
  }

  final MenuItem item;
  final ApiService api;
  final CartItem? editing;

  LoadState state = LoadState.loading;
  String? errorMessage;
  ItemExtras extras = ItemExtras.empty();

  ItemSize? selectedSize;
  int quantity = 1;
  String note = '';

  final Map<String, Set<int>> _extraSel = {};
  final Map<String, Set<int>> _prefSel = {};

  /// Validation messages by group key.
  final Map<String, String> errors = {};

  ItemSize? _initialSize() {
    final wanted = editing?.sizeId;
    if (wanted != null) {
      for (final s in item.sizes) {
        if (s.id == wanted && s.isAvailable) return s;
      }
    }
    final avail = item.availableSizes;
    return avail.isEmpty ? null : avail.first;
  }

  Future<void> load() async {
    if (!item.needsExtras) {
      state = LoadState.loaded;
      notifyListeners();
      return;
    }
    state = LoadState.loading;
    errorMessage = null;
    notifyListeners();
    try {
      extras = await api.fetchExtras(item.id);
      _applyEditing();
      state = LoadState.loaded;
    } on ApiException catch (e) {
      state = LoadState.error;
      errorMessage = e.message;
    } catch (_) {
      state = LoadState.error;
      errorMessage = 'Could not load the customisation options.';
    }
    notifyListeners();
  }

  void _applyEditing() {
    final e = editing;
    if (e == null) return;
    for (final g in extras.extraGroups) {
      for (final ing in g.ingredients) {
        final was = e.extras
            .any((x) => x.groupKey == g.key && x.ingredientId == ing.id);
        if (was && ing.isAvailableFor(sizeName)) {
          _extraSel.putIfAbsent(g.key, () => <int>{}).add(ing.id);
        }
      }
    }
    for (final g in extras.prefGroups) {
      for (final o in g.options) {
        final was =
            e.prefs.any((x) => x.groupKey == g.key && x.optionId == o.id);
        if (was && !o.soldOut) {
          _prefSel.putIfAbsent(g.key, () => <int>{}).add(o.id);
        }
      }
    }
  }

  // ---------------------------------------------------------------- size
  String? get sizeName => selectedSize?.name;

  void selectSize(ItemSize size) {
    if (!size.isAvailable || size.id == selectedSize?.id) return;
    selectedSize = size;
    // Drop extras that are not offered for the new size.
    for (final g in extras.extraGroups) {
      final sel = _extraSel[g.key];
      if (sel == null) continue;
      sel.removeWhere((id) {
        final ing = g.ingredients.firstWhere((i) => i.id == id,
            orElse: () => g.ingredients.first);
        return !ing.isAvailableFor(sizeName);
      });
    }
    errors.clear();
    notifyListeners();
  }

  // -------------------------------------------------------------- extras
  List<Ingredient> selectableIngredients(ExtraGroup g) =>
      g.ingredients.where((i) => i.isAvailableFor(sizeName)).toList();

  int extraCount(ExtraGroup g) => _extraSel[g.key]?.length ?? 0;

  bool isExtraSelected(ExtraGroup g, Ingredient i) =>
      _extraSel[g.key]?.contains(i.id) ?? false;

  bool extraGroupFull(ExtraGroup g) =>
      !g.isSingle && extraCount(g) >= g.effectiveMax;

  void toggleExtra(ExtraGroup g, Ingredient ing) {
    if (!ing.isAvailableFor(sizeName)) return;
    final set = _extraSel.putIfAbsent(g.key, () => <int>{});
    if (set.contains(ing.id)) {
      set.remove(ing.id);
    } else if (g.isSingle) {
      set
        ..clear()
        ..add(ing.id);
    } else if (set.length < g.effectiveMax) {
      set.add(ing.id);
    } else {
      return;
    }
    errors.remove(g.key);
    notifyListeners();
  }

  // --------------------------------------------------------- preferences
  int prefCount(PrefGroup g) => _prefSel[g.key]?.length ?? 0;

  bool isPrefSelected(PrefGroup g, PrefOption o) =>
      _prefSel[g.key]?.contains(o.id) ?? false;

  bool prefGroupFull(PrefGroup g) =>
      !g.isSingle && prefCount(g) >= g.effectiveMax;

  void togglePref(PrefGroup g, PrefOption o) {
    if (o.soldOut) return;
    final set = _prefSel.putIfAbsent(g.key, () => <int>{});
    if (set.contains(o.id)) {
      set.remove(o.id);
    } else if (g.isSingle) {
      set
        ..clear()
        ..add(o.id);
    } else if (set.length < g.effectiveMax) {
      set.add(o.id);
    } else {
      return;
    }
    errors.remove(g.key);
    notifyListeners();
  }

  // ------------------------------------------------------ quantity, note
  void increment() {
    if (quantity < 99) {
      quantity++;
      notifyListeners();
    }
  }

  void decrement() {
    if (quantity > 1) {
      quantity--;
      notifyListeners();
    }
  }

  void setNote(String value) => note = value; // no rebuild needed

  // ------------------------------------------------------------- pricing
  double get basePrice =>
      item.usesSizes ? (selectedSize?.price ?? 0) : (item.basePrice ?? 0);

  double get extrasTotal {
    var sum = 0.0;
    for (final g in extras.extraGroups) {
      for (final ing in g.ingredients) {
        if (isExtraSelected(g, ing)) sum += ing.priceFor(sizeName);
      }
    }
    return sum;
  }

  /// (selected item price + selected extra prices)
  double get unitPrice => basePrice + extrasTotal;

  /// (selected item price + selected extra prices) x quantity
  double get total => unitPrice * quantity;

  int get selectedExtraCount =>
      _extraSel.values.fold(0, (s, e) => s + e.length) +
      _prefSel.values.fold(0, (s, e) => s + e.length);

  bool get hasValidBase =>
      item.usesSizes ? selectedSize != null : item.basePrice != null;

  bool get canOrder => !item.isSoldOut && hasValidBase;

  // ---------------------------------------------------------- validation
  /// Returns the key of the first invalid group, or null when all is valid.
  String? validate() {
    errors.clear();
    String? first;

    for (final g in extras.extraGroups) {
      final selectable = selectableIngredients(g).length;
      final count = extraCount(g);
      final min = math.min(g.minVal, selectable);
      String? err;
      if (g.mandatory) {
        final need = math.max(1, min);
        if (selectable == 0) {
          err = 'No options are available right now';
        } else if (count < need) {
          err = need == 1
              ? 'Please choose an option'
              : 'Please choose at least $need options';
        }
      } else if (count > 0 && count < min) {
        err = 'Choose at least $min options, or none';
      }
      if (err != null) {
        errors[g.key] = err;
        first ??= g.key;
      }
    }

    for (final g in extras.prefGroups) {
      if (!g.mandatory) continue;
      final selectable = g.options.where((o) => !o.soldOut).length;
      String? err;
      if (selectable == 0) {
        err = 'No options are available right now';
      } else if (prefCount(g) < 1) {
        err = 'Please choose an option';
      }
      if (err != null) {
        errors[g.key] = err;
        first ??= g.key;
      }
    }

    notifyListeners();
    return first;
  }

  CartItem buildCartItem() {
    final selExtras = <SelectedExtra>[];
    for (final g in extras.extraGroups) {
      for (final ing in g.ingredients) {
        if (isExtraSelected(g, ing)) {
          selExtras.add(SelectedExtra(
            groupKey: g.key,
            groupName: g.name,
            ingredientId: ing.id,
            name: ing.name,
            price: ing.priceFor(sizeName),
          ));
        }
      }
    }
    final selPrefs = <SelectedPref>[];
    for (final g in extras.prefGroups) {
      for (final o in g.options) {
        if (isPrefSelected(g, o)) {
          selPrefs.add(SelectedPref(
            groupKey: g.key,
            groupName: g.name,
            optionId: o.id,
            name: o.name,
          ));
        }
      }
    }
    return CartItem(
      itemId: item.id,
      name: item.name,
      imageUrl: item.imageUrl,
      isVeg: item.isVeg,
      sizeId: selectedSize?.id ?? item.defaultSizeId,
      sizeName: selectedSize?.name,
      basePrice: basePrice,
      extras: selExtras,
      prefs: selPrefs,
      note: note.trim(),
      quantity: quantity,
    );
  }
}
