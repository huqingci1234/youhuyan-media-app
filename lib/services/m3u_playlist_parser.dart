import 'dart:convert';

import '../models/m3u_playlist.dart';

/// Parses M3U text as inert metadata only.
///
/// This parser never fetches stream URLs, logos, EPGs, headers, scripts, or
/// remote playlist bodies. It accepts a bounded playlist and keeps supported
/// stream URIs as strings for a later, separately validated playback layer.
class M3uPlaylistParser {
  const M3uPlaylistParser({
    this.maxBytes = 2 * 1024 * 1024,
    this.maxChannels = 5000,
  });

  final int maxBytes;
  final int maxChannels;

  M3uPlaylist parse(String content) {
    if (maxBytes <= 0 || maxChannels <= 0) {
      throw ArgumentError('M3U 限制值必须大于 0');
    }
    if (utf8.encode(content).length > maxBytes) {
      throw FormatException('M3U 文件超过大小限制（$maxBytes 字节）');
    }

    final lines = content.replaceFirst('\uFEFF', '').split(RegExp(r'\r\n?|\n'));
    final firstContentLine = lines.indexWhere((line) => line.trim().isNotEmpty);
    if (firstContentLine < 0) {
      throw const FormatException('M3U 文件为空');
    }

    final header = lines[firstContentLine].trim();
    if (header != '#EXTM3U' &&
        !header.startsWith('#EXTM3U ') &&
        !header.startsWith('#EXTM3U\t')) {
      throw const FormatException('M3U 文件缺少有效的 #EXTM3U 文件头');
    }

    var title = '未命名播放列表';
    String? currentGroup;
    _ExtInfMetadata? pendingMetadata;
    String? pendingGroup;
    final channels = <M3uChannel>[];

    for (var index = firstContentLine + 1; index < lines.length; index++) {
      final line = lines[index].trim();
      if (line.isEmpty) continue;

      if (line.startsWith('#PLAYLIST:')) {
        final value = line.substring('#PLAYLIST:'.length).trim();
        if (value.isNotEmpty) title = value;
        continue;
      }

      if (line.startsWith('#EXTINF:')) {
        if (pendingMetadata != null) {
          throw FormatException('第 \${index + 1} 行之前的频道缺少播放地址');
        }
        pendingMetadata = _parseExtInf(line);
        pendingGroup = null;
        continue;
      }

      if (line.startsWith('#EXTGRP:')) {
        final value = line.substring('#EXTGRP:'.length).trim();
        if (pendingMetadata != null) {
          pendingGroup = value.isEmpty ? null : value;
        } else {
          currentGroup = value.isEmpty ? null : value;
        }
        continue;
      }

      // All other directives (including EXTVLCOPT/EXTHTTP) are ignored.
      // They are never interpreted as request headers or executable commands.
      if (line.startsWith('#')) continue;

      final uri = _parseMediaUri(line, index + 1);
      final metadata = pendingMetadata;
      final group = metadata?.groupTitle ?? pendingGroup ?? currentGroup;
      final name = metadata?.name ??
          (uri.host.isNotEmpty ? uri.host : '频道 \${channels.length + 1}');

      if (channels.length >= maxChannels) {
        throw FormatException('M3U 频道数量超过限制（$maxChannels）');
      }

      channels.add(M3uChannel(
        name: name,
        url: uri.toString(),
        durationSeconds: metadata?.durationSeconds,
        tvgId: metadata?.tvgId,
        tvgName: metadata?.tvgName,
        logoUrl: metadata?.logoUrl,
        groupTitle: group,
      ));

      pendingMetadata = null;
      pendingGroup = null;
      currentGroup = null;
    }

    if (pendingMetadata != null) {
      throw const FormatException('最后一个频道缺少播放地址');
    }
    if (channels.isEmpty) {
      throw const FormatException('M3U 播放列表没有可用频道，不能导入空列表');
    }

    return M3uPlaylist(
      title: title,
      channels: List<M3uChannel>.unmodifiable(channels),
    );
  }

  _ExtInfMetadata _parseExtInf(String line) {
    final value = line.substring('#EXTINF:'.length);
    final commaIndex = _findUnquotedComma(value);
    if (commaIndex < 0) {
      throw const FormatException('#EXTINF 缺少频道名称分隔逗号');
    }

    final metadataText = value.substring(0, commaIndex).trim();
    final displayName = value.substring(commaIndex + 1).trim();
    if (displayName.isEmpty) {
      throw const FormatException('#EXTINF 频道名称不能为空');
    }

    final firstWhitespace = metadataText.indexOf(RegExp(r'\s'));
    final durationText = firstWhitespace < 0
        ? metadataText
        : metadataText.substring(0, firstWhitespace);
    final attributesText = firstWhitespace < 0
        ? ''
        : metadataText.substring(firstWhitespace + 1);

    final attributes = <String, String>{};
    final attributePattern = RegExp(
      r'''([A-Za-z0-9_-]+)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s,]+))''',
    );
    for (final match in attributePattern.allMatches(attributesText)) {
      final key = match.group(1)?.toLowerCase();
      if (key == null) continue;
      attributes[key] =
          match.group(2) ?? match.group(3) ?? match.group(4) ?? '';
    }

    String? attribute(String key) {
      final value = attributes[key]?.trim();
      return value == null || value.isEmpty ? null : value;
    }

    return _ExtInfMetadata(
      name: displayName,
      durationSeconds: int.tryParse(durationText),
      tvgId: attribute('tvg-id'),
      tvgName: attribute('tvg-name'),
      logoUrl: attribute('tvg-logo'),
      groupTitle: attribute('group-title'),
    );
  }

  int _findUnquotedComma(String value) {
    String? quote;
    for (var index = 0; index < value.length; index++) {
      final character = value[index];
      if (quote != null) {
        if (character == quote) quote = null;
      } else if (character == '"' || character == "'") {
        quote = character;
      } else if (character == ',') {
        return index;
      }
    }
    return -1;
  }

  Uri _parseMediaUri(String value, int lineNumber) {
    final uri = Uri.tryParse(value);
    const allowedSchemes = {
      'https',
      'http',
      'rtsp',
      'rtmp',
      'udp',
      'rtp',
    };

    if (uri == null ||
        !uri.hasScheme ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !allowedSchemes.contains(uri.scheme.toLowerCase())) {
      throw FormatException('第 $lineNumber 行不是支持的媒体地址');
    }
    if (uri.userInfo.isNotEmpty) {
      throw FormatException('第 $lineNumber 行的地址不能包含用户名或密码');
    }
    return uri;
  }
}

class _ExtInfMetadata {
  const _ExtInfMetadata({
    required this.name,
    required this.durationSeconds,
    required this.tvgId,
    required this.tvgName,
    required this.logoUrl,
    required this.groupTitle,
  });

  final String name;
  final int? durationSeconds;
  final String? tvgId;
  final String? tvgName;
  final String? logoUrl;
  final String? groupTitle;
}
