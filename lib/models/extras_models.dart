import '../core/json_utils.dart';

class IngredientSize {
  const IngredientSize(
      {required this.name, required this.price, required this.soldOut});

  final String name;
  final double? price;
  final bool soldOut;

  factory IngredientSize.fromJson(Map<String, dynamic> j) => IngredientSize(
        name: asString(j['SizeName']),
        price: asDouble(j['Price']) ?? asDouble(j['basePrice']),
        soldOut: asFlag(j['sold_out_flag']) ||
            (j['status'] != null && asInt(j['status']) == 0),
      );
}

class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    required this.price,
    required this.soldOut,
    required this.sizePrices,
  });

  final int id;
  final String name;
  final double? price;
  final bool soldOut;

  /// Present when the ingredient price depends on the dish size
  /// (`IsSizeAvalilable` = 1 -> `FoodSubTypeList`).
  final List<IngredientSize> sizePrices;

  IngredientSize? _match(String? sizeName) {
    if (sizePrices.isEmpty) return null;
    if (sizeName == null) {
      return sizePrices.firstWhere((s) => !s.soldOut,
          orElse: () => sizePrices.first);
    }
    final n = sizeName.trim().toLowerCase();
    for (final s in sizePrices) {
      if (s.name.trim().toLowerCase() == n) return s;
    }
    return null;
  }

  bool isAvailableFor(String? sizeName) {
    if (soldOut) return false;
    if (sizePrices.isEmpty) return true;
    final m = _match(sizeName);
    return m != null && !m.soldOut;
  }

  bool get isSizeBased => sizePrices.isNotEmpty;

  double priceFor(String? sizeName) {
    if (sizePrices.isEmpty) return price ?? 0;
    return _match(sizeName)?.price ?? 0;
  }

  factory Ingredient.fromJson(Map<String, dynamic> j) {
    final subs =
        asMapList(j['FoodSubTypeList']).map(IngredientSize.fromJson).toList();
    return Ingredient(
      id: asInt(j['IngredientId']) ?? 0,
      name: asString(j['IngredientName'], 'Option'),
      price: asDouble(j['Price']),
      soldOut: asFlag(j['sold_out_flag']),
      // NB: the API spells it "IsSizeAvalilable".
      sizePrices: asFlag(j['IsSizeAvalilable']) ? subs : const [],
    );
  }
}

class ExtraGroup {
  const ExtraGroup({
    required this.id,
    required this.name,
    required this.minVal,
    required this.maxVal,
    required this.mandatory,
    required this.ingredients,
  });

  final int id;
  final String name;
  final int minVal;
  final int maxVal;
  final bool mandatory;
  final List<Ingredient> ingredients;

  String get key => 'x$id';

  int get effectiveMax =>
      maxVal > 0 ? maxVal : (ingredients.isEmpty ? 1 : ingredients.length);

  bool get isSingle => effectiveMax == 1;

  factory ExtraGroup.fromJson(Map<String, dynamic> j) => ExtraGroup(
        id: asInt(j['CustomItemId']) ?? asInt(j['CustomCatId']) ?? 0,
        name: asString(j['CustomCatName'], 'Extras'),
        minVal: asInt(j['MinVal']) ?? 0,
        maxVal: asInt(j['MaxVal']) ?? 0,
        mandatory: asFlag(j['IsMandatory']),
        ingredients: asMapList(j['ingredientwidgetList'])
            .map(Ingredient.fromJson)
            .where((i) => i.id != 0)
            .toList(),
      );
}

class PrefOption {
  const PrefOption(
      {required this.id, required this.name, required this.soldOut});

  final int id;
  final String name;
  final bool soldOut;

  factory PrefOption.fromJson(Map<String, dynamic> j) => PrefOption(
        id: asInt(j['option_id']) ?? 0,
        name: asString(j['Name'], 'Option'),
        soldOut: asFlag(j['sold_out_flag']) ||
            (j['status'] != null && asInt(j['status']) == 0),
      );
}

class PrefGroup {
  const PrefGroup({
    required this.id,
    required this.name,
    required this.mandatory,
    required this.maxSelection,
    required this.options,
  });

  final String id;
  final String name;
  final bool mandatory;
  final int maxSelection;
  final List<PrefOption> options;

  String get key => 'p$id';
  int get effectiveMax => maxSelection > 0 ? maxSelection : 1;
  bool get isSingle => effectiveMax == 1;

  factory PrefGroup.fromJson(Map<String, dynamic> j) => PrefGroup(
        id: asString(j['Id']),
        name: asString(j['Name'], 'Preference'),
        mandatory: asFlag(j['IsMandatory']),
        maxSelection: asInt(j['max_selection']) ?? 1,
        options: asMapList(j['PrefOptionList'])
            .map(PrefOption.fromJson)
            .where((o) => o.id != 0)
            .toList(),
      );
}

class ItemExtras {
  const ItemExtras({
    required this.itemId,
    required this.extraGroups,
    required this.prefGroups,
  });

  final int itemId;
  final List<ExtraGroup> extraGroups;
  final List<PrefGroup> prefGroups;

  static ItemExtras empty([int itemId = 0]) =>
      ItemExtras(itemId: itemId, extraGroups: const [], prefGroups: const []);

  bool get isEmpty => extraGroups.isEmpty && prefGroups.isEmpty;

  factory ItemExtras.fromJson(int itemId, Map<String, dynamic> j) => ItemExtras(
        itemId: asInt(j['item_id']) ?? itemId,
        extraGroups: asMapList(j['FoodItemCustomizationwidgetList'])
            .map(ExtraGroup.fromJson)
            .where((g) => g.ingredients.isNotEmpty)
            .toList(),
        prefGroups: asMapList(j['FooditemprefrencewidgetList'])
            .map(PrefGroup.fromJson)
            .where((g) => g.options.isNotEmpty)
            .toList(),
      );
}
