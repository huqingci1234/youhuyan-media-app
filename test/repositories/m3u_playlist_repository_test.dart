import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:youhuyan_media/models/m3u_playlist.dart';
import 'package:youhuyan_media/repositories/tvbox_config_repository.dart';

const playlistA = M3uPlaylist(
  title: '授权测试直播',
  channels: [
    M3uChannel(
      name: '央视综合',
      url: 'https://stream.example/cctv.m3u8',
      tvgId: 'cctv',
      groupTitle: '央视',
    ),
    M3uChannel(
      name: '地方新闻',
      url: 'http://stream.example/news.m3u8',
      groupTitle: '地方',
    ),
  ],
);

const playlistB = M3uPlaylist(
  title: '第二份直播列表',
  channels: [
    M3uChannel(
      name: '测试频道',
      url: 'https://stream.example/test.m3u8',
      groupTitle: '测试',
    ),
  ],
);

const validTvBoxJson = '''
{
  "name": "测试影视接口",
  "sites": [{"key": "site-a", "name": "测试站点"}],
  "lives": [],
  "parses": []
}
''';

void main() {
  late Directory directory;
  late String databasePath;
  late TvBoxConfigRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('youhuyan-m3u-test-');
    databasePath = path.join(directory.path, 'youhuyan-test.db');
    repository = TvBoxConfigRepository(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
  });

  tearDown(() async {
    await repository.close();
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test('stores M3U channels and metadata across repository reopen', () async {
    final saved = await repository.addM3uPlaylist(
      playlist: playlistA,
      sourceFileName: 'live-list.m3u',
    );

    expect(saved.name, '授权测试直播');
    expect(saved.sourceFileName, 'live-list.m3u');
    expect(saved.channelCount, 2);
    expect(saved.groupCount, 2);
    expect(saved.isDefault, isTrue);
    expect(saved.playlist.channels.first.tvgId, 'cctv');
    expect(saved.playlist.channels.last.usesHttps, isFalse);

    await repository.close();
    repository = TvBoxConfigRepository(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    final loaded = await repository.listM3uPlaylists();

    expect(loaded, hasLength(1));
    expect(loaded.single.id, saved.id);
    expect(loaded.single.playlist.channels.map((channel) => channel.name),
        ['央视综合', '地方新闻']);
    expect(loaded.single.playlist.groupedChannels.keys, ['央视', '地方']);
  });

  test('keeps exactly one default and promotes the remaining list on delete',
      () async {
    final first = await repository.addM3uPlaylist(
      playlist: playlistA,
      sourceFileName: 'first.m3u',
    );
    final second = await repository.addM3uPlaylist(
      playlist: playlistB,
      sourceFileName: 'second.m3u8',
    );

    expect(first.isDefault, isTrue);
    expect(second.isDefault, isFalse);

    await repository.setDefaultM3uPlaylist(second.id);
    var lists = await repository.listM3uPlaylists();
    expect(lists.where((entry) => entry.isDefault).map((entry) => entry.id),
        [second.id]);

    await repository.deleteM3uPlaylist(second.id);
    lists = await repository.listM3uPlaylists();
    expect(lists, hasLength(1));
    expect(lists.single.id, first.id);
    expect(lists.single.isDefault, isTrue);
  });

  test('rejects empty or unsafe playlists without creating a row', () async {
    await expectLater(
      repository.addM3uPlaylist(
        playlist: const M3uPlaylist(title: '空列表', channels: []),
        sourceFileName: 'empty.m3u',
      ),
      throwsA(isA<FormatException>()),
    );

    await expectLater(
      repository.addM3uPlaylist(
        playlist: const M3uPlaylist(
          title: '不安全列表',
          channels: [
            M3uChannel(name: '危险频道', url: 'javascript:alert(1)'),
          ],
        ),
        sourceFileName: 'unsafe.m3u',
      ),
      throwsA(isA<FormatException>()),
    );
    expect(await repository.listM3uPlaylists(), isEmpty);
  });

  test('M3U selection and deletion do not touch TVBox data, favorites or history',
      () async {
    final configA = await repository.addConfig(rawJson: validTvBoxJson);
    final configB = await repository.addConfig(
      rawJson: validTvBoxJson.replaceFirst('测试影视接口', '第二个影视接口'),
    );
    await repository.saveFavorite(
      mediaKey: 'site-a:movie-1',
      title: '收藏影片',
      itemJson: '{"id":"movie-1"}',
    );
    await repository.saveWatchProgress(
      mediaKey: 'site-a:movie-1',
      title: '历史影片',
      itemJson: '{"id":"movie-1"}',
      positionMs: 12000,
      durationMs: 90000,
    );

    final m3uA = await repository.addM3uPlaylist(
      playlist: playlistA,
      sourceFileName: 'a.m3u',
    );
    final m3uB = await repository.addM3uPlaylist(
      playlist: playlistB,
      sourceFileName: 'b.m3u',
    );

    await repository.setDefaultConfig(configB.id);
    await repository.setDefaultM3uPlaylist(m3uB.id);
    await repository.deleteM3uPlaylist(m3uA.id);

    expect((await repository.getDefaultConfig())?.id, configB.id);
    expect((await repository.listConfigs()).map((entry) => entry.id),
        contains(configA.id));
    expect(await repository.isFavorite('site-a:movie-1'), isTrue);
    expect((await repository.getWatchHistoryEntry('site-a:movie-1'))?.positionMs,
        12000);
    expect((await repository.listM3uPlaylists()).single.id, m3uB.id);
  });

  test('upgrades a version-1 database with the M3U tables', () async {
    final legacy = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (database, version) async {},
      ),
    );
    await legacy.close();

    expect(await repository.listM3uPlaylists(), isEmpty);
    final saved = await repository.addM3uPlaylist(
      playlist: playlistB,
      sourceFileName: 'after-upgrade.m3u',
    );
    expect(saved.channelCount, 1);
  });
}
