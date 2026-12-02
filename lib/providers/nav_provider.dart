import 'package:flutter/foundation.dart';

/// Which bottom-navigation tab is showing. Kept outside the widget tree so
/// it survives a theme switch (which rebuilds the whole UI).
class NavProvider extends ChangeNotifier {
  int _index = 0;
  int get index => _index;

  void go(int i) {
    if (i == _index) return;
    _index = i;
    notifyListeners();
  }
}
