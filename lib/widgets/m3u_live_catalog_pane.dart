import 'package:material_ui/material_ui.dart';

import '../models/m3u_playlist.dart';
import '../models/m3u_playlist_entry.dart';

/// Filters already-imported M3U metadata without making network requests.
Map<String, List<M3uChannel>> filterM3uGroups(
  M3uPlaylistEntry entry,
  String query,
) {
  final term = query.trim().toLowerCase();
  final result = <String, List<M3uChannel>>{};

  for (final group in entry.playlist.groupedChannels.entries) {
    final groupMatches = term.isEmpty || group.key.toLowerCase().contains(term);
    final matches = groupMatches
        ? group.value
        : group.value.where((channel) {
            final searchable = [
              channel.name,
              channel.tvgName ?? '',
              channel.tvgId ?? '',
            ];
            return searchable.any(
              (value) => value.toLowerCase().contains(term),
            );
          }).toList(growable: false);
    if (matches.isNotEmpty) {
      result[group.key] = List<M3uChannel>.unmodifiable(matches);
    }
  }

  return Map<String, List<M3uChannel>>.unmodifiable(result);
}

/// Offline M3U directory. Channel URLs remain inert metadata; this widget
/// never launches a player, performs a request, or loads a logo/EPG.
class M3uLiveCatalogPane extends StatelessWidget {
  const M3uLiveCatalogPane({
    super.key,
    required this.entry,
    this.query = '',
  });

  final M3uPlaylistEntry entry;
  final String query;

  @override
  Widget build(BuildContext context) {
    final groups = filterM3uGroups(entry, query).entries.toList(growable: false);
    final visibleChannelCount = groups.fold<int>(
      0,
      (total, group) => total + group.value.length,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  entry.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$visibleChannelCount / ${entry.channelCount} 个频道',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 2, 18, 8),
          child: Text(
            '本地 M3U 元数据目录。频道地址尚未接入播放器，不会自动请求或播放。',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ),
        Expanded(
          child: groups.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.search_off, size: 42, color: Colors.white38),
                        const SizedBox(height: 10),
                        Text(
                          query.trim().isEmpty ? '这个列表还没有频道分组' : '没有匹配的频道',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          '检查搜索关键词，或到「我的 → 配置管理」更换默认 M3U 列表。',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
                  itemCount: groups.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final group = groups[index];
                    return Card(
                      child: ListTile(
                        key: ValueKey('m3u-live-group-${group.key}'),
                        leading: const CircleAvatar(
                          child: Icon(Icons.live_tv_outlined),
                        ),
                        title: Text(group.key),
                        subtitle: Text(
                          '${group.value.length} 个频道 · 查看已保存的频道信息',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _showChannels(
                          context,
                          group.key,
                          group.value,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _showChannels(
    BuildContext context,
    String groupName,
    List<M3uChannel> channels,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.35,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$groupName（${channels.length} 个频道）',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭频道列表',
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '以下内容仅供查看。非 HTTPS 地址会特别标记；当前不会启动播放。',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                key: const ValueKey('m3u-channel-list'),
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                itemCount: channels.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final channel = channels[index];
                  final secure = channel.usesHttps;
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.tv_outlined),
                    title: Text(channel.name),
                    subtitle: Text(
                      channel.url,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      secure ? 'HTTPS' : '非 HTTPS',
                      style: TextStyle(
                        color: secure ? Colors.greenAccent : Colors.orangeAccent,
                        fontSize: 11,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
