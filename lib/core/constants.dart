class ApiConstants {
  static const String host = 'https://admin.foodchow.com';
  static const int shopId = 3706;

  static const String menuPath =
      '/api/FoodChowWD/GetRestaurantMenuWDWidget_multi_SoldOut';
  static const String extrasPath =
      '/api/FoodChowWD/GetExtraWithSoldOutFlagForCustomerApp';

  /// The APIs only return image FILE NAMES (e.g. "item20261116145744.jpg" or
  /// "3706_2026-07-08_14-23-15....jpg"). They are not all stored in the same
  /// folder, so the app tries these folders in order and remembers which one
  /// worked for each file. Add the real one here if you find it (see README).
  static const List<String> imageBases = [
    'https://admin.foodchow.com/images/',
    'https://admin.foodchow.com/Images/',
    'https://admin.foodchow.com/ItemImages/',
    'https://admin.foodchow.com/images/ItemImages/',
    'https://admin.foodchow.com/images/item/',
    'https://admin.foodchow.com/Content/images/',
    'https://admin.foodchow.com/Content/ItemImages/',
    'https://admin.foodchow.com/UploadImages/',
    'https://admin.foodchow.com/Uploads/',
    'https://admin.foodchow.com/uploads/',
    'https://admin.foodchow.com/',
    'https://www.foodchow.com/images/',
    'https://www.foodchow.com/ItemImages/',
  ];
  static const String imageBaseUrl = 'https://admin.foodchow.com/images/';

  static String? imageUrl(String? file) {
    if (file == null) return null;
    final t = file.trim();
    if (t.isEmpty || t.toLowerCase() == 'null') return null;
    if (t.startsWith('http://') || t.startsWith('https://')) return t;
    return '$imageBaseUrl$t';
  }

  static final Map<String, String> _winningBase = {};
  static final Set<String> _notFound = {};

  /// Every URL worth trying for [url] (best known folder first).
  static List<String> candidatesFor(String url) {
    if (!url.startsWith(imageBaseUrl)) return [url];
    final file = url.substring(imageBaseUrl.length);
    if (_notFound.contains(file)) return const [];
    final win = _winningBase[file];
    return [
      if (win != null) '$win$file',
      for (final b in imageBases)
        if (b != win) '$b$file',
    ];
  }

  static void rememberWinner(String url) {
    for (final b in imageBases) {
      if (url.startsWith(b)) {
        _winningBase[url.substring(b.length)] = b;
        return;
      }
    }
  }

  static void rememberMissing(String url) {
    if (url.startsWith(imageBaseUrl)) {
      final file = url.substring(imageBaseUrl.length);
      if (_notFound.add(file)) {
        // ignore: avoid_print
        print('FoodChow: image "$file" was not found in any known folder.');
      }
    }
  }
}

/// The menu API does not return the restaurant name / logo, so they are
/// configured here.
class RestaurantInfo {
  static const String name = 'FoodChow Kitchen';
  static const String welcome = 'Welcome to';
}
