import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../models/menu_models.dart';

/// Diagnostic: tests every known image folder from this device for a few
/// dishes and shows the real HTTP result on screen (no console needed).
Future<void> showImageCheck(BuildContext context, List<MenuItem> items) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ImageCheckDialog(items: items),
  );
}

class _ImageCheckDialog extends StatefulWidget {
  const _ImageCheckDialog({required this.items});
  final List<MenuItem> items;

  @override
  State<_ImageCheckDialog> createState() => _ImageCheckDialogState();
}

class _ImageCheckDialogState extends State<_ImageCheckDialog> {
  final StringBuffer _log = StringBuffer();
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  String _file(String url) => url.startsWith(ApiConstants.imageBaseUrl)
      ? url.substring(ApiConstants.imageBaseUrl.length)
      : url;

  Future<String> _probe(String url) async {
    try {
      final r = await http.get(Uri.parse(url)).timeout(
            const Duration(seconds: 10),
          );
      final type = r.headers['content-type'] ?? '?';
      final ok = r.statusCode == 200 && type.startsWith('image');
      return '${ok ? 'OK  ' : 'NO  '}${r.statusCode} $type ${r.bodyBytes.length}b';
    } catch (e) {
      return 'ERR $e';
    }
  }

  /// Shows the raw menu JSON around a photo name, and any full web
  /// addresses (http...) found anywhere in it.
  Future<void> _rawContext(List<MenuItem> sample) async {
    try {
      final uri = Uri.parse('${ApiConstants.host}${ApiConstants.menuPath}')
          .replace(queryParameters: {
        'ShopId': '${ApiConstants.shopId}',
        'locale_id': '',
      });
      final r = await http.get(uri).timeout(const Duration(seconds: 20));
      final body = utf8.decode(r.bodyBytes);
      _log.writeln('\nRAW MENU DATA (${body.length} chars)');
      final urls = RegExp(r'https?:[^"\s,}]+')
          .allMatches(body.replaceAll(r'\/', '/'))
          .map((m) => m.group(0)!)
          .toSet()
          .take(12);
      _log.writeln('Web addresses inside: ${urls.isEmpty ? 'none' : ''}');
      for (final u in urls) {
        _log.writeln('  $u');
      }
      if (sample.isNotEmpty) {
        final f = _file(sample.first.imageUrl!);
        final at = body.indexOf(f);
        if (at >= 0) {
          final a = at - 220 < 0 ? 0 : at - 220;
          final b = at + f.length + 220 > body.length
              ? body.length
              : at + f.length + 220;
          _log.writeln('Around "$f":\n${body.substring(a, b)}');
        } else {
          _log.writeln('File name not found in raw data.');
        }
      }
    } catch (e) {
      _log.writeln('Raw data error: $e');
    }
    if (mounted) setState(() {});
  }

  Future<void> _run() async {
    final all = widget.items;
    final withImg = all.where((i) => i.imageUrl != null).toList();
    _log.writeln('Dishes: ${all.length}, with image name: ${withImg.length}');
    final short = withImg.where((i) => !_file(i.imageUrl!).contains('_20'));
    final long = withImg.where((i) => _file(i.imageUrl!).contains('_20'));
    final sample = [...short.take(1), ...long.take(2)];
    if (sample.isEmpty) {
      _log.writeln('\nNo dish has an image file name in the API data.');
    }
    await _rawContext(sample);
    for (final item in sample) {
      final file = _file(item.imageUrl!);
      _log.writeln('\n${item.name}\nfile: $file');
      if (mounted) setState(() {});
      for (final b in ApiConstants.imageBases) {
        final res = await _probe('$b$file');
        _log.writeln('${res.startsWith('OK') ? '>> ' : '   '}$b\n   $res');
        if (mounted) setState(() {});
      }
    }
    _log.writeln('\nStock photo test:');
    _log.writeln(await _probe('https://loremflickr.com/600/450/pizza?lock=1'));
    _done = true;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_done ? 'Image check - done' : 'Image check - running...'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: SelectableText(
            _log.toString(),
            style: const TextStyle(fontSize: 11, height: 1.3),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
