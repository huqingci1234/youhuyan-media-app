import '../models/media_library_entry.dart';

/// Small data boundary used by the favorites and watch-history UI.
///
/// Production screens use the SQLite configuration repository, while widget tests can
/// inject a deterministic in-memory store without opening SQLite/FFI inside
/// Flutter's fake-async widget-test zone.
abstract interface class MediaLibraryStore {
  Future<List<FavoriteEntry>> listFavorites();

  Future<void> removeFavorite(String mediaKey);

  Future<List<WatchHistoryEntry>> listWatchHistory({int limit = 100});

  Future<void> removeWatchHistory(String mediaKey);

  Future<void> clearWatchHistory();
}
