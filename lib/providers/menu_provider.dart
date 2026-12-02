import 'package:flutter/foundation.dart';

import '../models/menu_models.dart';
import '../services/api_service.dart';

enum MenuStatus { loading, loaded, error }

class MenuProvider extends ChangeNotifier {
  MenuProvider(this._api);

  final ApiService _api;

  MenuStatus status = MenuStatus.loading;
  String? error;
  List<MenuCategory> _categories = [];
  List<Deal> deals = [];

  String _query = '';
  bool vegOnly = false;
  bool nonVegOnly = false;

  String get query => _query;
  List<MenuCategory> get categories => _categories;

  /// Returns true on success. With [silent] (pull-to-refresh) the current
  /// menu stays on screen while loading.
  Future<bool> load({bool silent = false}) async {
    if (!silent || _categories.isEmpty) {
      status = MenuStatus.loading;
      error = null;
      notifyListeners();
    }
    try {
      final data = await _api.fetchMenu();
      _categories = data.categories;
      deals = data.deals;
      status = MenuStatus.loaded;
      error = null;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      return _fail(e.message, silent);
    } catch (e) {
      final detail = '$e';
      return _fail(
          'Something went wrong while loading the menu.\n(${e.runtimeType}: ${detail.length > 160 ? detail.substring(0, 160) : detail})',
          silent);
    }
  }

  bool _fail(String message, bool silent) {
    if (silent && _categories.isNotEmpty) return false; // keep old data
    status = MenuStatus.error;
    error = message;
    notifyListeners();
    return false;
  }

  void setQuery(String value) {
    final q = value.trim().toLowerCase();
    if (q == _query) return;
    _query = q;
    notifyListeners();
  }

  void toggleVeg() {
    vegOnly = !vegOnly;
    notifyListeners();
  }

  void toggleNonVeg() {
    nonVegOnly = !nonVegOnly;
    notifyListeners();
  }

  bool get hasActiveFilter => _query.isNotEmpty || vegOnly || nonVegOnly;

  bool _matches(MenuItem i) {
    if (vegOnly && !nonVegOnly && !i.isVeg) return false;
    if (nonVegOnly && !vegOnly && i.isVeg) return false;
    if (_query.isNotEmpty && !i.name.toLowerCase().contains(_query)) {
      return false;
    }
    return true;
  }

  List<MenuCategory> get visibleCategories {
    if (!hasActiveFilter) return _categories;
    return _categories
        .map((c) => c.withItems(c.items.where(_matches).toList()))
        .where((c) => c.items.isNotEmpty)
        .toList();
  }

  int get visibleItemCount =>
      visibleCategories.fold(0, (s, c) => s + c.items.length);

  MenuItem? findItem(int id) {
    for (final c in _categories) {
      for (final i in c.items) {
        if (i.id == id) return i;
      }
    }
    return null;
  }
}
