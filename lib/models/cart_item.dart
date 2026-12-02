import '../core/json_utils.dart';

class SelectedExtra {
  const SelectedExtra({
    required this.groupKey,
    required this.groupName,
    required this.ingredientId,
    required this.name,
    required this.price,
  });

  final String groupKey;
  final String groupName;
  final int ingredientId;
  final String name;
  final double price;

  Map<String, dynamic> toJson() => {
        'groupKey': groupKey,
        'groupName': groupName,
        'ingredientId': ingredientId,
        'name': name,
        'price': price,
      };

  factory SelectedExtra.fromJson(Map<String, dynamic> j) => SelectedExtra(
        groupKey: asString(j['groupKey']),
        groupName: asString(j['groupName']),
        ingredientId: asInt(j['ingredientId']) ?? 0,
        name: asString(j['name']),
        price: asDouble(j['price']) ?? 0,
      );
}

class SelectedPref {
  const SelectedPref({
    required this.groupKey,
    required this.groupName,
    required this.optionId,
    required this.name,
  });

  final String groupKey;
  final String groupName;
  final int optionId;
  final String name;

  Map<String, dynamic> toJson() => {
        'groupKey': groupKey,
        'groupName': groupName,
        'optionId': optionId,
        'name': name,
      };

  factory SelectedPref.fromJson(Map<String, dynamic> j) => SelectedPref(
        groupKey: asString(j['groupKey']),
        groupName: asString(j['groupName']),
        optionId: asInt(j['optionId']) ?? 0,
        name: asString(j['name']),
      );
}

class CartItem {
  const CartItem({
    required this.itemId,
    required this.name,
    required this.imageUrl,
    required this.isVeg,
    required this.sizeId,
    required this.sizeName,
    required this.basePrice,
    required this.extras,
    required this.prefs,
    required this.note,
    required this.quantity,
  });

  final int itemId;
  final String name;
  final String? imageUrl;
  final bool isVeg;
  final String? sizeId;
  final String? sizeName;
  final double basePrice; // item price or size-specific price
  final List<SelectedExtra> extras;
  final List<SelectedPref> prefs;
  final String note;
  final int quantity;

  /// Identical dish + size + extras + preferences + note => same cart line.
  /// Anything different becomes a separate line.
  String get key {
    final e = extras.map((x) => '${x.groupKey}:${x.ingredientId}').toList()
      ..sort();
    final p = prefs.map((x) => '${x.groupKey}:${x.optionId}').toList()..sort();
    return [
      itemId,
      sizeId ?? '-',
      e.join(','),
      p.join(','),
      note.trim().toLowerCase(),
    ].join('|');
  }

  double get extrasTotal => extras.fold(0.0, (s, e) => s + e.price);

  /// (selected item price + selected extra prices)
  double get unitPrice => basePrice + extrasTotal;

  /// (selected item price + selected extra prices) x quantity
  double get total => unitPrice * quantity;

  bool get isCustomised =>
      sizeName != null || extras.isNotEmpty || prefs.isNotEmpty;

  CartItem copyWith({int? quantity}) => CartItem(
        itemId: itemId,
        name: name,
        imageUrl: imageUrl,
        isVeg: isVeg,
        sizeId: sizeId,
        sizeName: sizeName,
        basePrice: basePrice,
        extras: extras,
        prefs: prefs,
        note: note,
        quantity: quantity ?? this.quantity,
      );

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'name': name,
        'imageUrl': imageUrl,
        'isVeg': isVeg,
        'sizeId': sizeId,
        'sizeName': sizeName,
        'basePrice': basePrice,
        'extras': extras.map((e) => e.toJson()).toList(),
        'prefs': prefs.map((e) => e.toJson()).toList(),
        'note': note,
        'quantity': quantity,
      };

  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
        itemId: asInt(j['itemId']) ?? 0,
        name: asString(j['name'], 'Item'),
        imageUrl: asString(j['imageUrl']).isEmpty ? null : asString(j['imageUrl']),
        isVeg: asFlag(j['isVeg']),
        sizeId: asString(j['sizeId']).isEmpty ? null : asString(j['sizeId']),
        sizeName:
            asString(j['sizeName']).isEmpty ? null : asString(j['sizeName']),
        basePrice: asDouble(j['basePrice']) ?? 0,
        extras: asMapList(j['extras']).map(SelectedExtra.fromJson).toList(),
        prefs: asMapList(j['prefs']).map(SelectedPref.fromJson).toList(),
        note: asString(j['note']),
        quantity: (asInt(j['quantity']) ?? 1).clamp(1, 99).toInt(),
      );
}

enum OrderType { delivery, takeaway }

enum PaymentMethod { cash, upi, card }

class PlacedOrder {
  const PlacedOrder({
    required this.number,
    required this.items,
    required this.total,
    required this.type,
    required this.payment,
    required this.customerName,
    required this.phone,
    required this.email,
    required this.address,
    required this.instructions,
    required this.placedAt,
  });

  final String number;
  final List<CartItem> items;
  final double total;
  final OrderType type;
  final PaymentMethod payment;
  final String customerName;
  final String phone;
  final String email;
  final String address;
  final String instructions;
  final DateTime placedAt;
}
