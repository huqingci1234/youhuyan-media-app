import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../models/m3u_playlist_entry.dart';
import '../repositories/tvbox_config_repository.dart';
import 'm3u_playlist_parser.dart';

/// Imports a user-selected local M3U/M3U8 file as inert channel metadata.
/// No remote playlist, logo, EPG, header, or stream URL is fetched.
class M3uPlaylistImportService {
  M3uPlaylistImportService({
    required this.repository,
    this.parser = const M3uPlaylistParser(),
    this.readTimeout = const Duration(seconds: 15),
  });

  final TvBoxConfigRepository repository;
  final M3uPlaylistParser parser;
  final Duration readTimeout;

  static const int maxFileBytes = 2 * 1024 * 1024;

  Future<M3uPlaylistEntry> importLocalStream({
    required String fileName,
    required Stream<List<int>> bytes,
    String? name,
  }) async {
    final safeFileName = _safeFileName(fileName);
    if (!RegExp(r'\.m3u8?$', caseSensitive: false)
        .hasMatch(safeFileName)) {
      throw const FormatException('只支持 .m3u 或 .m3u8 文件');
    }

    final contentBytes = await _readLimitedStream(bytes);
    final String content;
    try {
      content = utf8.decode(contentBytes, allowMalformed: false);
    } on FormatException {
      throw const FormatException('M3U 文件不是有效的 UTF-8 文本');
    }

    final playlist = parser.parse(content);
    final requestedName = name?.trim();
    final displayName = requestedName != null && requestedName.isNotEmpty
        ? requestedName
        : playlist.title == '未命名播放列表'
            ? _nameWithoutExtension(safeFileName)
            : playlist.title;

    return repository.addM3uPlaylist(
      playlist: playlist,
      sourceFileName: safeFileName,
      name: displayName,
    );
  }

  Future<Uint8List> _readLimitedStream(Stream<List<int>> source) async {
    final iterator = StreamIterator<List<int>>(source);
    final builder = BytesBuilder(copy: false);
    final deadline = DateTime.now().add(readTimeout);
    var totalBytes = 0;

    try {
      while (true) {
        final remaining = deadline.difference(DateTime.now());
        if (remaining <= Duration.zero) {
          throw TimeoutException('读取本地 M3U 文件超时');
        }
        final hasNext = await iterator.moveNext().timeout(
          remaining,
          onTimeout: () => throw TimeoutException('读取本地 M3U 文件超时'),
        );
        if (!hasNext) break;

        final chunk = iterator.current;
        totalBytes += chunk.length;
        if (totalBytes > maxFileBytes) {
          throw const FormatException('M3U 文件超过 2 MiB 大小限制');
        }
        builder.add(chunk);
      }
      return builder.takeBytes();
    } finally {
      await iterator.cancel();
    }
  }

  String _safeFileName(String input) {
    final value = input.replaceAll('\\', '/').split('/').last.trim();
    if (value.isEmpty || value.length > 255 || value == '.' || value == '..') {
      throw ArgumentError.value(input, 'fileName', 'M3U 文件名无效');
    }
    return value;
  }

  String _nameWithoutExtension(String fileName) {
    return fileName.replaceFirst(RegExp(r'\.m3u8?$', caseSensitive: false), '');
  }
}
