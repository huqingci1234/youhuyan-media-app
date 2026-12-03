import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:youhuyan_media/models/media_library_entry.dart';
import 'package:youhuyan_media/repositories/media_library_store.dart';
import 'package:youhuyan_media/screens/media_library_screen.dart';

class _MemoryMediaLibraryStore implements MediaLibraryStore {
  _MemoryMediaLibraryStore({
    List<FavoriteEntry> favorites = const [],
    List<WatchHistoryEntry> history = const [],
  })  : _favorites = List<FavoriteEntry>.of(favorites),
        _history = List<WatchHistoryEntry>.of(history);

  final List<FavoriteEntry> _favorites;
  final List<WatchHistoryEntry> _history;

  @override
  Future<List<FavoriteEntry>> listFavorites() async {
    return List<FavoriteEntry>.unmodifiable(_favorites);
  }

  @override
  Future<void> removeFavorite(String mediaKey) async {
    _favorites.removeWhere((entry) => entry.mediaKey == mediaKey);
  }

  @override
  Future<List<WatchHistoryEntry>> listWatchHistory({int limit = 100}) async {
    return _history.take(limit).toList(growable: false);
  }

  @override
  Future<void> removeWatchHistory(String mediaKey) async {
    _history.removeWhere((entry) => entry.mediaKey == mediaKey);
  }

  @override
  Future<void> clearWatchHistory() async {
    _history.clear();
  }
}

Future<void> _pumpUntilText(
  WidgetTester tester,
  String text, {
  int maxAttempts = 12,
}) async {
  final finder = find.text(text);
  for (var attempt = 0; attempt < maxAttempts; attempt++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('在有限帧数内未出现文本：$text');
}

void main() {
  testWidgets('shows injected favorites and removes a selected item',
      (tester) async {
    final store = _MemoryMediaLibraryStore(
      favorites: [
        FavoriteEntry(
          mediaKey: 'site-a:movie-01',
          title: '珍藏电影',
          itemJson: '{"id":"movie-01","type":"movie"}',
          createdAt: DateTime.utc(2026, 11, 30, 2),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaLibraryScreen(
            mode: MediaLibraryMode.favorites,
            repositoryLoader: () async => store,
          ),
        ),
      ),
    );
    await _pumpUntilText(tester, '珍藏电影');

    expect(find.text('珍藏电影'), findsOneWidget);

    await tester.tap(find.byTooltip('取消收藏'));
    await tester.pumpAndSettle();
    expect(find.text('确定从收藏列表移除「珍藏电影」吗？'), findsOneWidget);

    await tester.tap(find.text('移除'));
    await _pumpUntilText(tester, '还没有收藏内容');

    expect(find.text('珍藏电影'), findsNothing);
    expect(find.text('还没有收藏内容'), findsOneWidget);
    expect(await store.listFavorites(), isEmpty);
  });

  testWidgets('shows injected watch progress and clears history separately',
      (tester) async {
    final store = _MemoryMediaLibraryStore(
      favorites: [
        FavoriteEntry(
          mediaKey: 'site-a:movie-02',
          title: '保留的收藏',
          itemJson: '{"id":"movie-02"}',
          createdAt: DateTime.utc(2026, 11, 30, 2),
        ),
      ],
      history: [
        WatchHistoryEntry(
          mediaKey: 'site-a:episode-01',
          title: '正在追的剧集',
          itemJson: '{"id":"episode-01"}',
          positionMs: 90000,
          durationMs: 600000,
          updatedAt: DateTime.utc(2026, 11, 30, 2),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaLibraryScreen(
            mode: MediaLibraryMode.history,
            repositoryLoader: () async => store,
          ),
        ),
      ),
    );
    await _pumpUntilText(tester, '正在追的剧集');

    expect(find.text('正在追的剧集'), findsOneWidget);
    expect(find.text('01:30 / 10:00 · 15%'), findsOneWidget);

    await tester.tap(find.byTooltip('清空观看历史'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('清空历史'));
    await _pumpUntilText(tester, '还没有观看记录');

    expect(find.text('还没有观看记录'), findsOneWidget);
    expect(await store.listFavorites(), hasLength(1));
    expect(await store.listWatchHistory(), isEmpty);
  });
}
