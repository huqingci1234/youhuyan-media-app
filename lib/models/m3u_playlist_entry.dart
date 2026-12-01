import 'dart:convert';

import 'm3u_playlist.dart';

/// Validated M3U playlist metadata stored locally for offline browsing.
/// Stream URLs remain inert strings and are never fetched by this model.
class M3uPlaylistEntry {
  const M3uPlaylistEntry({
    required this.id,
    required this.name,
    required this.sourceFileName,
    required this.playlist,
    required this.groupCount,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String sourceFileName;
  final M3uPlaylist playlist;
  final int groupCount;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get channelCount => playlist.channelCount;

  factory M3uPlaylistEntry.fromDatabaseRow(Map<String, Object?> row) {
    final decoded = jsonDecode(row['channels_json'] as String);
    if (decoded is! List) {
      throw const FormatException('本地 M3U 频道缓存结构无效');
    }

    final channels = <M3uChannel>[];
    for (final value in decoded) {
      if (value is! Map) {
        throw const FormatException('本地 M3U 频道记录结构无效');
      }
      final channel = Map<String, Object?>.from(value);
      final name = channel['name'];
      final url = channel['url'];
      if (name is! String || url is! String) {
        throw const FormatException('本地 M3U 频道缺少名称或地址');
      }
      final duration = channel['durationSeconds'];
      channels.add(M3uChannel(
        name: name,
        url: url,
        durationSeconds: duration is int ? duration : null,
        tvgId: _optionalString(channel['tvgId']),
        tvgName: _optionalString(channel['tvgName']),
        logoUrl: _optionalString(channel['logoUrl']),
        groupTitle: _optionalString(channel['groupTitle']),
      ));
    }

    return M3uPlaylistEntry(
      id: row['id'] as int,
      name: row['display_name'] as String,
      sourceFileName: row['source_file_name'] as String,
      playlist: M3uPlaylist(
        title: row['playlist_title'] as String,
        channels: List<M3uChannel>.unmodifiable(channels),
      ),
      groupCount: row['group_count'] as int,
      isDefault: (row['is_default'] as int) == 1,
      createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toUtc(),
    );
  }

  static String? _optionalString(Object? value) =>
      value is String && value.isNotEmpty ? value : null;
}
