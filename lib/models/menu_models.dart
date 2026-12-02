import 'dart:math' as math;

import '../core/constants.dart';
import '../core/json_utils.dart';

class ItemSize {
  const ItemSize({
    required this.id,
    required this.name,
    required this.price,
    required this.soldOut,
  });

  final String id;
  final String name;
  final double? price;
  final bool soldOut;

  bool get isAvailable => !soldOut && price != null;

  factory ItemSize.fromJson(Map<String, dynamic> j) => ItemSize(
        id: asString(j['SizeId']),
        name: asString(j['SizeName'], 'Regular'),
        price: asDouble(j['Price']) ?? asDouble(j['basePrice']),
        soldOut: asFlag(j['sold_out_flag']) ||
            (j['status'] != null && asInt(j['status']) == 0),
      );
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.hasSizes,
    required this.basePrice,
    required this.defaultSizeId,
    required this.sizes,
    required this.isVeg,
    required this.isCustom,
    required this.isPreference,
    required this.soldOutFlag,
  });

  final int id;
  final String name;
  final String description;
  final String? imageUrl;
  final bool hasSizes;
  final double? basePrice;
  final String? defaultSizeId;
  final List<ItemSize> sizes;
  final bool isVeg;
  final bool isCustom;
  final bool isPreference;
  final bool soldOutFlag;

  bool get usesSizes => hasSizes && sizes.isNotEmpty;

  /// Item has extras / preferences that must be loaded from API 2.
  bool get needsExtras => isCustom || isPreference;

  /// Items that need choices open the detail screen instead of quick-add.
  bool get needsDetailScreen => usesSizes || needsExtras;

  List<ItemSize> get availableSizes =>
      sizes.where((s) => s.isAvailable).toList();

  bool get isSoldOut => soldOutFlag || (usesSizes && availableSizes.isEmpty);

  /// Lowest purchasable price (size price when sizes exist, else base price).
  double? get startingPrice {
    if (usesSizes) {
      final pool = availableSizes.isNotEmpty ? availableSizes : sizes;
      final prices = pool.map((s) => s.price).whereType<double>().toList();
      if (prices.isEmpty) return basePrice;
      return prices.reduce(math.min);
    }
    return basePrice;
  }

  bool get hasMultiplePrices =>
      usesSizes &&
      availableSizes.map((s) => s.price).whereType<double>().toSet().length >
          1;

  factory MenuItem.fromJson(Map<String, dynamic> j) {
    final sizes = asMapList(j['SizeListWidget']).map(ItemSize.fromJson).toList();
    return MenuItem(
      id: asInt(j['ItemId']) ?? 0,
      name: asString(j['ItemName'], 'Unnamed dish'),
      description: asString(j['Description']),
      imageUrl: ApiConstants.imageUrl(asString(j['ItemImage'])),
      hasSizes: asFlag(j['IsSizeAvailable']),
      basePrice: asDouble(j['Price']) ?? asDouble(j['basePrice']),
      defaultSizeId: asString(j['SizeId']).isEmpty ? null : asString(j['SizeId']),
      sizes: sizes,
      isVeg: asFlag(j['IsVeg']),
      isCustom: asFlag(j['IsCustom']),
      isPreference: asFlag(j['IsPreference']),
      soldOutFlag: asFlag(j['sold_out_flag']) || asFlag(j['mark_sold_out']),
    );
  }
}

class MenuCategory {
  const MenuCategory({
    required this.id,
    required this.name,
    required this.items,
  });

  final int id;
  final String name;
  final List<MenuItem> items;

  MenuCategory withItems(List<MenuItem> items) =>
      MenuCategory(id: id, name: name, items: items);

  factory MenuCategory.fromJson(Map<String, dynamic> j) {
    // Real items live in `ItemListWidget`; `ItemList` is null in the sample.
    var raw = asMapList(j['ItemListWidget']);
    if (raw.isEmpty) raw = asMapList(j['ItemList']);
    final items = raw
        .map(MenuItem.fromJson)
        .where((i) => i.id != 0)
        .toList();
    return MenuCategory(
      id: asInt(j['CategryId']) ?? 0,
      name: asString(j['CategryName'], 'Menu'),
      items: items,
    );
  }
}

class Deal {
  const Deal({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.price,
  });

  final int id;
  final String name;
  final String description;
  final String? imageUrl;
  final double? price;

  factory Deal.fromJson(Map<String, dynamic> j) => Deal(
        id: asInt(j['DealId']) ?? 0,
        name: asString(j['DealName'], 'Special offer'),
        description: asString(j['DealDesc']),
        imageUrl: ApiConstants.imageUrl(asString(j['DealImage'])),
        price: asDouble(j['DealPrice']),
      );
}

class MenuData {
  const MenuData({required this.categories, required this.deals});

  final List<MenuCategory> categories;
  final List<Deal> deals;

  static const empty = MenuData(categories: [], deals: []);

  factory MenuData.fromJson(Map<String, dynamic> j) {
    final cats = asMapList(j['CategoryList'])
        .map(MenuCategory.fromJson)
        .where((c) => c.items.isNotEmpty)
        .toList();
    final deals = asMapList(j['DealList'])
        .map(Deal.fromJson)
        .where((d) => d.id != 0)
        .toList();
    return MenuData(categories: cats, deals: deals);
  }
}
