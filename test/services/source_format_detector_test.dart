import 'package:flutter_test/flutter_test.dart';
import 'package:youhuyan_media/models/source_format.dart';
import 'package:youhuyan_media/services/source_format_detector.dart';

void main() {
  const detector = SourceFormatDetector();

  test('recognizes TVBox aggregate JSON by structural keys', () {
    expect(
      detector.detect(content: '{"sites":[],"parses":[],"lives":[]}'),
      SourceFormat.tvBoxJson,
    );
  });

  test('recognizes common CMS JSON API response', () {
    expect(
      detector.detect(content: '{"code":1,"msg":"ok","list":[]}'),
      SourceFormat.macCmsApi,
    );
    expect(
      detector.detect(input: 'https://example.org/api.php/provide/vod'),
      SourceFormat.macCmsApi,
    );
  });

  test('recognizes Xtream Codes API URL and response shape', () {
    expect(
      detector.detect(input: 'https://example.org/player_api.php?username=u&password=p'),
      SourceFormat.xtreamCodesApi,
    );
    expect(
      detector.detect(content: '{"user_info":{},"server_info":{}}'),
      SourceFormat.xtreamCodesApi,
    );
  });

  test('recognizes M3U playlist by extension or header', () {
    expect(detector.detect(input: 'https://example.org/list.m3u8'), SourceFormat.m3uPlaylist);
    expect(detector.detect(content: '#EXTM3U\n#EXTINF:-1,Example'), SourceFormat.m3uPlaylist);
  });

  test('flags Python and MD5 formats without enabling execution', () {
    final python = detector.detect(input: 'https://example.org/spider.py');
    final md5 = detector.detect(content: 'd41d8cd98f00b204e9800998ecf8427e');

    expect(python, SourceFormat.pythonSpider);
    expect(python.isImportSupported, isFalse);
    expect(md5, SourceFormat.md5Descriptor);
    expect(md5.isImportSupported, isFalse);
  });

  test('unknown content remains unsupported', () {
    final unknown = detector.detect(content: '<html>not a source</html>');
    expect(unknown, SourceFormat.unknown);
    expect(unknown.isImportSupported, isFalse);
  });
}
