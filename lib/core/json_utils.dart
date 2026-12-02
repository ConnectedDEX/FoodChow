import 'dart:convert';

int? asInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString().trim());
}

double? asDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().trim());
}

String asString(dynamic v, [String fallback = '']) {
  if (v == null) return fallback;
  final s = v.toString().trim();
  if (s.isEmpty || s.toLowerCase() == 'null') return fallback;
  return s;
}

bool asFlag(dynamic v) {
  if (v == null) return false;
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = v.toString().trim().toLowerCase();
  return s == '1' || s == 'true';
}

List<Map<String, dynamic>> asMapList(dynamic v) {
  if (v is! List) return const [];
  return v
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}

/// The FoodChow APIs wrap the real payload in a JSON *string* inside `data`.
/// This unwraps it (up to 3 levels) and returns null if it is not valid JSON.
dynamic decodeNested(dynamic raw) {
  dynamic value = raw;
  for (var i = 0; i < 3 && value is String; i++) {
    final t = value.trim();
    if (t.isEmpty) return null;
    try {
      value = jsonDecode(t);
    } on FormatException {
      return null;
    }
  }
  return value is String ? null : value;
}
