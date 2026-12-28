import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/tvbox_media.dart';

/// Read-only adapter for the common TVBox / MacCMS JSON video API shape.
/// It never executes spider scripts or remote binaries.
class TvBoxApiService {
  TvBoxApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, dynamic>> _get(Uri uri) async {
    if (uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FormatException('仅允许 HTTPS 接口地址');
    }
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw FormatException('接口返回 HTTP ${response.statusCode}');
    }
    if (response.bodyBytes.length > 5 * 1024 * 1024) {
      throw const FormatException('接口响应超过 5 MB 安全限制');
    }
    final value = jsonDecode(utf8.decode(response.bodyBytes));
    if (value is! Map<String, dynamic>) {
      throw const FormatException('接口响应不是有效 JSON 对象');
    }
    return value;
  }

  Uri _withParams(String endpoint, Map<String, String> params) {
    final base = Uri.tryParse(endpoint.trim());
    if (base == null || base.scheme != 'https' || base.host.isEmpty) {
      throw const FormatException('请输入有效的 HTTPS API 地址');
    }
    return base.replace(queryParameters: {...base.queryParameters, ...params});
  }

  Future<List<Map<String, dynamic>>> categories(String endpoint) async {
    final json = await _get(_withParams(endpoint, {'ac': 'list'}));
    final data = json['class'] ?? json['classes'] ?? json['data'];
    if (data is! List) return const [];
    return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<TvBoxMediaPage> videos(
    String endpoint, {
    int? typeId,
    int page = 1,
    String? keyword,
  }) async {
    final params = <String, String>{'ac': 'videolist', 'pg': '$page'};
    if (typeId != null) params['t'] = '$typeId';
    if (keyword != null && keyword.trim().isNotEmpty) {
      params['wd'] = keyword.trim();
    }
    final json = await _get(_withParams(endpoint, params));
    final data = json['list'] ?? json['data'];
    final items = data is List
        ? data.whereType<Map>().map((e) => _item(Map<String, dynamic>.from(e))).toList()
        : <TvBoxMediaItem>[];
    return TvBoxMediaPage(
      items: items,
      currentPage: _int(json['page']) ?? page,
      pageCount: _int(json['pagecount']),
      pageSize: _int(json['limit']),
      totalCount: _int(json['total']),
    );
  }

  Future<TvBoxMediaDetail> detail(String endpoint, String videoId) async {
    final json = await _get(_withParams(endpoint, {'ac': 'detail', 'ids': videoId}));
    final data = json['list'] ?? json['data'];
    if (data is! List || data.isEmpty || data.first is! Map) {
      throw const FormatException('没有找到该影视详情');
    }
    final raw = Map<String, dynamic>.from(data.first as Map);
    final item = _item(raw);
    final sources = <TvBoxPlaybackSource>[];
    final playFrom = (raw['vod_play_from'] ?? '').toString().split(r'$$$');
    final playUrl = (raw['vod_play_url'] ?? '').toString().split(r'$$$');
    for (var i = 0; i < playUrl.length; i++) {
      final episodes = <TvBoxPlaybackEpisode>[];
      for (final entry in playUrl[i].split('#')) {
        final pair = entry.split(r'$');
        if (pair.length >= 2 && pair[1].trim().isNotEmpty) {
          episodes.add(TvBoxPlaybackEpisode(name: pair[0].trim(), url: pair.sublist(1).join(r'$').trim()));
        }
      }
      if (episodes.isNotEmpty) {
        sources.add(TvBoxPlaybackSource(
          name: i < playFrom.length ? playFrom[i] : '线路 ${i + 1}',
          episodes: episodes,
        ));
      }
    }
    return TvBoxMediaDetail(
      item: item,
      playbackSources: sources,
      director: _string(raw['vod_director']),
      actors: _string(raw['vod_actor']),
      area: _string(raw['vod_area']),
      language: _string(raw['vod_lang']),
    );
  }

  TvBoxMediaItem _item(Map<String, dynamic> raw) => TvBoxMediaItem(
    id: (raw['vod_id'] ?? raw['id'] ?? '').toString(),
    title: (raw['vod_name'] ?? raw['name'] ?? '未命名').toString(),
    coverUrl: _string(raw['vod_pic'] ?? raw['pic']),
    remarks: _string(raw['vod_remarks']),
    year: _string(raw['vod_year']),
    category: _string(raw['type_name']),
    description: _string(raw['vod_content']),
    score: _string(raw['vod_score']),
    typeId: _int(raw['type_id']),
  );

  String? _string(dynamic value) =>
      value == null || value.toString().trim().isEmpty ? null : value.toString();

  int? _int(dynamic value) => value is int ? value : int.tryParse('$value');

  void close() => _client.close();
}
);
    final playUrl = (raw['vod_play_url'] ?? '').toString().split(r'$$$');
    for (var i = 0; i < playUrl.length; i++) {
      final episodes = <TvBoxPlaybackEpisode>[];
      for (final entry in playUrl[i].split('#')) {
        final pair = entry.split(r'$');
        if (pair.length >= 2 && pair[1].trim().isNotEmpty) {
          episodes.add(TvBoxPlaybackEpisode(name: pair[0].trim(), url: pair.sublist(1).join(r'$').trim()));
        }
      }
      if (episodes.isNotEmpty) {
        sources.add(TvBoxPlaybackSource(
          name: i < playFrom.length ? playFrom[i] : '线路 ${i + 1}',
          episodes: episodes,
        ));
      }
    }
    return TvBoxMediaDetail(
      item: item,
      playbackSources: sources,
      director: _string(raw['vod_director']),
      actors: _string(raw['vod_actor']),
      area: _string(raw['vod_area']),
      language: _string(raw['vod_lang']),
    );
  }

  TvBoxMediaItem _item(Map<String, dynamic> raw) => TvBoxMediaItem(
    id: (raw['vod_id'] ?? raw['id'] ?? '').toString(),
    title: (raw['vod_name'] ?? raw['name'] ?? '未命名').toString(),
    coverUrl: _string(raw['vod_pic'] ?? raw['pic']),
    remarks: _string(raw['vod_remarks']),
    year: _string(raw['vod_year']),
    category: _string(raw['type_name']),
    description: _string(raw['vod_content']),
    score: _string(raw['vod_score']),
    typeId: _int(raw['type_id']),
  );

  String? _string(dynamic value) =>
      value == null || value.toString().trim().isEmpty ? null : value.toString();

  int? _int(dynamic value) => value is int ? value : int.tryParse('$value');

  void close() => _client.close();
}
