import 'package:flutter_test/flutter_test.dart';
import 'package:youhuyan_media/models/m3u_playlist.dart';
import 'package:youhuyan_media/services/m3u_playlist_parser.dart';

void main() {
  const parser = M3uPlaylistParser();

  test('parses UTF-8 channels, quoted metadata and comma in group title', () {
    const input = '''
#EXTM3U
#PLAYLIST:授权测试频道
#EXTINF:-1 tvg-id="cctv1" tvg-name="CCTV 1" tvg-logo="https://img.example/logo.png" group-title="央视,综合",CCTV-1 综合
https://stream.example/cctv1.m3u8
#EXTINF:3600 tvg-id='news' group-title="新闻",中文新闻
https://stream.example/news.m3u8
''';

    final playlist = parser.parse(input);

    expect(playlist.title, '授权测试频道');
    expect(playlist.channelCount, 2);
    expect(playlist.channels.first.name, 'CCTV-1 综合');
    expect(playlist.channels.first.durationSeconds, -1);
    expect(playlist.channels.first.tvgId, 'cctv1');
    expect(playlist.channels.first.tvgName, 'CCTV 1');
    expect(playlist.channels.first.logoUrl, 'https://img.example/logo.png');
    expect(playlist.channels.first.groupTitle, '央视,综合');
    expect(playlist.channels.first.usesHttps, isTrue);
    expect(playlist.groupedChannels.keys, containsAll(['央视,综合', '新闻']));
  });

  test('supports UTF-8 BOM, CRLF and EXTGRP metadata', () {
    const input =
        '\uFEFF#EXTM3U\r\n#EXTGRP:地方频道\r\nhttps://stream.example/local.m3u8\r\n';
    final playlist = parser.parse(input);

    expect(playlist.channels.single.name, 'stream.example');
    expect(playlist.channels.single.groupTitle, '地方频道');
  });

  test('keeps HTTP links as inert data and marks them non-HTTPS', () {
    final playlist = parser.parse(
      '#EXTM3U\n#EXTINF:-1,测试频道\nhttp://stream.example/live.m3u8\n',
    );

    expect(playlist.channels.single.url, 'http://stream.example/live.m3u8');
    expect(playlist.channels.single.usesHttps, isFalse);
  });

  test('ignores unknown directives without interpreting their values', () {
    final playlist = parser.parse('''
#EXTM3U
#EXTVLCOPT:http-user-agent=InjectedAgent
#EXTHTTP:{"Authorization":"do-not-use"}
#EXTINF:-1,安全测试
https://stream.example/live.m3u8
''');

    expect(playlist.channels, hasLength(1));
    expect(playlist.channels.single.name, '安全测试');
  });

  test('rejects missing header, empty playlist and empty resource list', () {
    expect(
      () => parser.parse('https://stream.example/live.m3u8'),
      throwsA(isA<FormatException>()),
    );
    expect(() => parser.parse(''), throwsA(isA<FormatException>()));
    expect(
      () => parser.parse('#EXTM3U\n#EXTVLCOPT:ignored\n'),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects malformed EXTINF entries and missing media URLs', () {
    expect(
      () => parser.parse('#EXTM3U\n#EXTINF:-1 missing comma\nhttps://a.example/x'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => parser.parse('#EXTM3U\n#EXTINF:-1,频道一\n#EXTINF:-1,频道二\nhttps://a.example/x'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => parser.parse('#EXTM3U\n#EXTINF:-1,最后一个频道\n'),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects unsupported schemes, relative paths and credential URLs', () {
    for (final url in [
      'javascript:alert(1)',
      'file:///etc/passwd',
      '../relative/live.m3u8',
      'https://user:pass@stream.example/live.m3u8',
    ]) {
      expect(
        () => parser.parse('#EXTM3U\n#EXTINF:-1,不安全地址\n$url\n'),
        throwsA(isA<FormatException>()),
        reason: 'should reject $url',
      );
    }
  });

  test('enforces byte and channel limits', () {
    const tinyParser = M3uPlaylistParser(maxBytes: 16);
    expect(
      () => tinyParser.parse('#EXTM3U\nhttps://a.example/x'),
      throwsA(isA<FormatException>()),
    );

    const oneChannelParser = M3uPlaylistParser(maxChannels: 1);
    expect(
      () => oneChannelParser.parse('''
#EXTM3U
#EXTINF:-1,一
https://a.example/1
#EXTINF:-1,二
https://a.example/2
'''),
      throwsA(isA<FormatException>()),
    );
  });
}
