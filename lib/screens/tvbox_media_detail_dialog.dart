import 'package:material_ui/material_ui.dart';

import '../models/tvbox_media.dart';
import '../services/tvbox_site_api_client.dart';

/// Displays metadata returned by an explicitly selected, authorized TVBox API.
/// Episode URLs remain inert and are never handed to a player here.
class TvBoxMediaDetailDialog extends StatefulWidget {
  const TvBoxMediaDetailDialog({
    super.key,
    required this.apiUrl,
    required this.item,
    required this.apiClient,
  });

  final String apiUrl;
  final TvBoxMediaItem item;
  final TvBoxSiteApiClient apiClient;

  @override
  State<TvBoxMediaDetailDialog> createState() =>
      _TvBoxMediaDetailDialogState();
}

class _TvBoxMediaDetailDialogState extends State<TvBoxMediaDetailDialog> {
  late Future<TvBoxMediaDetail> _request;

  @override
  void initState() {
    super.initState();
    _request = _load();
  }

  Future<TvBoxMediaDetail> _load() => widget.apiClient.fetchDetail(
        apiUrl: widget.apiUrl,
        queryParameters: {'ac': 'detail', 'ids': widget.item.id},
      );

  void _retry() => setState(() => _request = _load());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item.title),
      content: SizedBox(
        width: 560,
        child: FutureBuilder<TvBoxMediaDetail>(
          future: _request,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return SizedBox(
                height: 180,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('影片详情读取失败'),
                      const SizedBox(height: 8),
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _retry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('重试'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final detail = snapshot.data!;
            final item = detail.item;
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (item.coverUrl != null && item.coverUrl!.isNotEmpty)
                    Text('海报地址：${item.coverUrl}'),
                  if (item.year != null) Text('年份：${item.year}'),
                  if (item.category != null) Text('分类：${item.category}'),
                  if (item.remarks != null) Text('备注：${item.remarks}'),
                  if (item.score != null) Text('评分：${item.score}'),
                  if (detail.director != null)
                    Text('导演：${detail.director}'),
                  if (detail.actors != null) Text('演员：${detail.actors}'),
                  if (detail.area != null) Text('地区：${detail.area}'),
                  if (detail.language != null)
                    Text('语言：${detail.language}'),
                  if (item.description != null &&
                      item.description!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      '剧情简介',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(item.description!),
                  ],
                  const SizedBox(height: 16),
                  const Text(
                    '播放线路与剧集（仅展示元数据）',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (detail.playbackSources.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('接口未返回可展示的播放线路。'),
                    )
                  else
                    for (final source in detail.playbackSources) ...[
                      const SizedBox(height: 8),
                      Text(
                        source.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      for (final episode in source.episodes)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.movie_outlined),
                          title: Text(episode.name),
                          subtitle: const Text('播放地址尚未验证，暂不播放'),
                        ),
                    ],
                  const SizedBox(height: 8),
                  const Text(
                    '安全提示：远程播放地址仅作为数据读取；完成独立来源、协议及重定向验证前，不会启动播放器。',
                    style: TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}
