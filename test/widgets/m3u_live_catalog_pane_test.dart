import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:youhuyan_media/models/m3u_playlist.dart';
import 'package:youhuyan_media/models/m3u_playlist_entry.dart';
import 'package:youhuyan_media/widgets/m3u_live_catalog_pane.dart';

M3uPlaylistEntry buildEntry() {
  final now = DateTime.utc(2026, 12, 2);
  return M3uPlaylistEntry(
    id: 1,
    name: '授权测试直播',
    sourceFileName: 'licensed-test.m3u',
    playlist: const M3uPlaylist(
      title: '授权测试直播',
      channels: [
        M3uChannel(
          name: '中央一套',
          url: 'https://stream.example/cctv1.m3u8',
          tvgId: 'cctv-1',
          groupTitle: '央视',
        ),
        M3uChannel(
          name: '央视新闻',
          url: 'https://stream.example/cctv-news.m3u8',
          tvgId: 'cctv-news',
          groupTitle: '央视',
        ),
        M3uChannel(
          name: '地方新闻',
          url: 'http://stream.example/local-news.m3u8',
          tvgName: 'Local News',
          groupTitle: '地方',
        ),
      ],
    ),
    groupCount: 2,
    isDefault: true,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('filterM3uGroups', () {
    test('returns all channels when the query is empty', () {
      final result = filterM3uGroups(buildEntry(), '');
      expect(result.keys, ['央视', '地方']);
      expect(result.values.fold<int>(0, (sum, channels) => sum + channels.length), 3);
    });

    test('a group-name match keeps every channel in that group', () {
      final result = filterM3uGroups(buildEntry(), '央视');
      expect(result.keys, ['央视']);
      expect(result['央视'], hasLength(2));
    });

    test('searches channel name and TVG metadata', () {
      final byName = filterM3uGroups(buildEntry(), '地方新闻');
      expect(byName.keys, ['地方']);
      expect(byName['地方']!.single.name, '地方新闻');

      final byId = filterM3uGroups(buildEntry(), 'cctv-news');
      expect(byId.keys, ['央视']);
      expect(byId['央视']!.single.name, '央视新闻');

      final byTvgName = filterM3uGroups(buildEntry(), 'local news');
      expect(byTvgName.keys, ['地方']);
    });
  });

  testWidgets('opens a lazy channel list with protocol safety labels', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: M3uLiveCatalogPane(entry: buildEntry()),
        ),
      ),
    );

    expect(find.text('央视'), findsOneWidget);
    expect(find.text('地方'), findsOneWidget);
    expect(find.text('本地 M3U 元数据目录。频道地址尚未接入播放器，不会自动请求或播放。'),
        findsOneWidget);
    expect(find.text('中央一套'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('m3u-live-group-央视')));
    await tester.pumpAndSettle();

    expect(find.text('中央一套'), findsOneWidget);
    expect(find.text('央视新闻'), findsOneWidget);
    expect(find.text('HTTPS'), findsNWidgets(2));

    // The channel sheet is intentionally lazy; reveal the third channel first.
    // Drag the actual keyed ListView instead of asking scrollUntilVisible
    // to resolve its internal Scrollable. This exercises the lazy viewport
    // while avoiding a brittle finder against Flutter's internal widget tree.
    await tester.drag(
      find.byKey(const ValueKey('m3u-channel-list')),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();

    expect(find.text('地方新闻'), findsOneWidget);
    expect(find.text('非 HTTPS'), findsOneWidget);
    expect(find.text('https://stream.example/cctv1.m3u8'), findsOneWidget);
  });

  testWidgets('shows a clear empty state for unmatched search', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: M3uLiveCatalogPane(entry: buildEntry(), query: '不存在的频道'),
        ),
      ),
    );

    expect(find.text('没有匹配的频道'), findsOneWidget);
  });
}
