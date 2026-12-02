import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dishes the customer has hearted. Stored locally as a list of item ids.
class FavoritesProvider extends ChangeNotifier {
  static const _key = 'foodchow_favorites_v1';

  final Set<int> _ids = <int>{};

  bool isFav(int id) => _ids.contains(id);
  int get count => _ids.length;
  List<int> get ids => List.unmodifiable(_ids);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_key) ?? const <String>[];
      _ids
        ..clear()
        ..addAll(saved.map(int.tryParse).whereType<int>());
      notifyListeners();
    } catch (_) {}
  }

  void toggle(int id) {
    if (!_ids.remove(id)) _ids.add(id);
    notifyListeners();
    _save();
  }

  void clear() {
    _ids.clear();
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, _ids.map((e) => '$e').toList());
    } catch (_) {}
  }
}
