import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../core/json_utils.dart';
import '../models/extras_models.dart';
import '../models/menu_models.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<int, ItemExtras> _extrasCache = {};

  Uri _uri(String path, Map<String, String> query) =>
      Uri.parse('${ApiConstants.host}$path').replace(queryParameters: query);

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final res = await _client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) {
        throw ApiException(
            'The server responded with an error (${res.statusCode}). Please try again.');
      }
      // Decode bytes explicitly so Gujarati / Hindi names are not garbled.
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw ApiException('Received an unexpected response from the server.');
      }
      return decoded;
    } on SocketException catch (e) {
      throw ApiException(
          'No internet connection. Check your network and retry.\n(${e.message}: ${e.osError?.message ?? ''})');
    } on http.ClientException catch (e) {
      throw ApiException(
          'Could not reach the server. Check your connection.\n(${e.message})');
    } on TimeoutException {
      throw ApiException('The request timed out. Please try again.');
    } on FormatException {
      throw ApiException('The server sent data we could not read.');
    }
  }

  /// API 1 - restaurant menu.
  ///
  /// NOTE: the API's `message` says "No any records found!" even when it
  /// returns a full menu, so success is decided by the parsed data only.
  Future<MenuData> fetchMenu() async {
    final root = await _getJson(_uri(ApiConstants.menuPath, {
      'ShopId': '${ApiConstants.shopId}',
      'locale_id': '',
    }));
    final data = decodeNested(root['data']);
    if (data is! Map) {
      final code = asString(root['response_code']);
      if (code.isEmpty || code == '1') return MenuData.empty;
      throw ApiException(asString(root['message'], 'Could not load the menu.'));
    }
    return MenuData.fromJson(Map<String, dynamic>.from(data));
  }

  /// API 2 - extras, toppings and preferences for one item.
  Future<ItemExtras> fetchExtras(int itemId, {bool force = false}) async {
    if (!force && _extrasCache.containsKey(itemId)) {
      return _extrasCache[itemId]!;
    }
    final root = await _getJson(_uri(ApiConstants.extrasPath, {
      'item_id': '$itemId',
      'locale_id': '',
    }));
    final data = decodeNested(root['data']);
    final extras = data is Map
        ? ItemExtras.fromJson(itemId, Map<String, dynamic>.from(data))
        : ItemExtras.empty(itemId);
    _extrasCache[itemId] = extras;
    return extras;
  }
}
