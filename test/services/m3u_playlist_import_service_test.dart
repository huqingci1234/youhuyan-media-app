import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:youhuyan_media/repositories/tvbox_config_repository.dart';
import 'package:youhuyan_media/services/m3u_playlist_import_service.dart';

const sampleM3u = '''
#EXTM3U
#PLAYLIST:本地授权直播
#EXTINF:-1 tvg-id="cctv1" group-title="央视",CCTV-1
https://stream.example/cctv1.m3u8
#EXTINF:-1 group-title="地方",地方新闻
http://stream.example/local.m3u8
''';

void main() {
  late Directory directory;
  late TvBoxConfigRepository repository;
  late M3uPlaylistImportService service;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('youhuyan-m3u-import-');
    repository = TvBoxConfigRepository(
      databaseFactory: databaseFactoryFfi,
      databasePath: path.join(directory.path, 'import-test.db'),
    );
    service = M3uPlaylistImportService(repository: repository);
  });

  tearDown(() async {
    await repository.close();
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test('imports a bounded UTF-8 local M3U stream into SQLite', () async {
    final entry = await service.importLocalStream(
      fileName: 'my-live.m3u',
      bytes: Stream<List<int>>.value(utf8.encode(sampleM3u)),
    );

    expect(entry.name, '本地授权直播');
    expect(entry.sourceFileName, 'my-live.m3u');
    expect(entry.channelCount, 2);
    expect(entry.groupCount, 2);
    expect((await repository.listM3uPlaylists()).single.id, entry.id);
  });

  test('uses the file name when the M3U has no PLAYLIST title', () async {
    final entry = await service.importLocalStream(
      fileName: 'home-tv.m3u8',
      bytes: Stream<List<int>>.value(
        utf8.encode('#EXTM3U\n#EXTINF:-1,测试频道\nhttps://stream.example/a.m3u8\n'),
      ),
    );

    expect(entry.name, 'home-tv');
    expect(entry.playlist.title, '未命名播放列表');
  });

  test('rejects invalid UTF-8, unsupported extension and empty content', () async {
    await expectLater(
      service.importLocalStream(
        fileName: 'bad.m3u',
        bytes: Stream<List<int>>.value([0xff, 0xfe, 0xfd]),
      ),
      throwsA(isA<FormatException>()),
    );
    await expectLater(
      service.importLocalStream(
        fileName: 'bad.txt',
        bytes: Stream<List<int>>.value(utf8.encode(sampleM3u)),
      ),
      throwsA(isA<FormatException>()),
    );
    await expectLater(
      service.importLocalStream(
        fileName: 'empty.m3u',
        bytes: Stream<List<int>>.value(utf8.encode('#EXTM3U\n')),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(await repository.listM3uPlaylists(), isEmpty);
  });

  test('rejects streams above the 2 MiB limit before parsing', () async {
    final oversized = Uint8List(M3uPlaylistImportService.maxFileBytes + 1);
    await expectLater(
      service.importLocalStream(
        fileName: 'large.m3u',
        bytes: Stream<List<int>>.value(oversized),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(await repository.listM3uPlaylists(), isEmpty);
  });
}
