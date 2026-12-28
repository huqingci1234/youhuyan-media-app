import 'dart:convert';

import '../models/source_format.dart';

/// Conservative format detection for user-supplied source URLs and text.
///
/// This class only inspects strings and JSON keys. It never fetches URLs,
/// evaluates scripts, loads JARs, or treats a checksum as a signature.
class SourceFormatDetector {
  const SourceFormatDetector();

  SourceFormat detect({
    String? input,
    String? content,
  }) {
    final value = (input ?? '').trim().toLowerCase();
    final body = (content ?? '').trim();

    if (_looksLikePython(value, body)) return SourceFormat.pythonSpider;
    if (_looksLikeMd5(value, body)) return SourceFormat.md5Descriptor;
    if (_looksLikeM3u(value, body)) return SourceFormat.m3uPlaylist;

    final json = _tryDecodeObject(body);
    if (json != null) {
      final keys = json.keys.map((key) => key.toLowerCase()).toSet();
      if (keys.contains('sites') || keys.contains('parses') ||
          keys.contains('lives') || keys.contains('spider')) {
        return SourceFormat.tvBoxJson;
      }
      if (keys.contains('code') && (keys.contains('msg') || keys.contains('list'))) {
        return SourceFormat.macCmsApi;
      }
      if (keys.contains('user_info') || keys.contains('server_info')) {
        return SourceFormat.xtreamCodesApi;
      }
    }

    if (_looksLikeXtreamUrl(value)) return SourceFormat.xtreamCodesApi;
    if (_looksLikeMacCmsUrl(value)) return SourceFormat.macCmsApi;
    if (value.endsWith('.json')) return SourceFormat.tvBoxJson;
    return SourceFormat.unknown;
  }

  bool _looksLikePython(String url, String body) =>
      url.endsWith('.py') ||
      body.startsWith('#!') && (body.contains('python') || body.contains('import '));

  bool _looksLikeMd5(String url, String body) =>
      url.endsWith('.md5') ||
      RegExp(r'^[a-f0-9]{32}(?:\s+[^\s]+)?$', caseSensitive: false)
          .hasMatch(body);

  bool _looksLikeM3u(String url, String body) =>
      url.endsWith('.m3u') ||
      url.endsWith('.m3u8') ||
      body.toLowerCase().startsWith('#extm3u');

  bool _looksLikeXtreamUrl(String url) =>
      url.contains('/player_api.php') ||
      url.contains('/get.php') && url.contains('username=') && url.contains('password=');

  bool _looksLikeMacCmsUrl(String url) =>
      url.contains('/api.php/provide/vod') ||
      url.contains('/provide/vod/');

  Map<String, dynamic>? _tryDecodeObject(String body) {
    if (body.isEmpty) return null;
    try {
      final value = jsonDecode(body);
      if (value is Map<String, dynamic>) return value;
    } on FormatException {
      return null;
    }
    return null;
  }
}
