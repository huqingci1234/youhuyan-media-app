import 'package:material_ui/material_ui.dart';

import '../models/tvbox_catalog.dart';
import '../models/m3u_playlist_entry.dart';
import '../widgets/m3u_live_catalog_pane.dart';
import '../repositories/tvbox_config_repository.dart';
import '../services/tvbox_catalog_service.dart';
import '../services/tvbox_site_api_client.dart';
import '../models/tvbox_media.dart';
import 'tvbox_media_detail_dialog.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, this.siteApiClient});

  /// Optional API client seam for deterministic widget tests.
  final TvBoxSiteApiClient? siteApiClient;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _searchController = TextEditingController();
  TvBoxConfigRepository? _repository;
  late final TvBoxSiteApiClient _siteApiClient;
  TvBoxCatalogSnapshot? _catalog;
  M3uPlaylistEntry? _m3uPlaylist;
  bool _loading = true;
  String? _error;
  int _section = 0;

  @override
  void initState() {
    super.initState();
    _siteApiClient = widget.siteApiClient ?? TvBoxSiteApiClient();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final repository = _repository ??
          await TvBoxConfigRepository.openForCurrentPlatform();
      _repository = repository;
      final entry = await repository.getDefaultConfig();
      final playlists = await repository.listM3uPlaylists();
      final M3uPlaylistEntry? m3uPlaylist = playlists.isEmpty
          ? null
          : playlists.firstWhere(
              (playlist) => playlist.isDefault,
              orElse: () => playlists.first,
            );

      if (!mounted) return;
      setState(() {
        _catalog = entry == null
            ? null
            : const TvBoxCatalogService().parseEntry(entry);
        _m3uPlaylist = m3uPlaylist;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = _friendlyError(error);
          _loading = false;
        });
      }
    }
  }

  String _friendlyError(Object error) {
    var message = error.toString();
    for (final prefix in ['FormatException: ', 'StateError: ']) {
      if (message.startsWith(prefix)) {
        message = message.substring(prefix.length);
      }
    }
    return message;
  }

  Future<void> _showSiteDetails(TvBoxSite site) async {
    final apiUrl = site.api;
    if (apiUrl == null || apiUrl.trim().isEmpty) {
      _showMessage('该站点没有声明独立 API 地址');
      return;
    }
    if (!apiUrl.trim().startsWith('https://')) {
      _showMessage('为保护连接安全，仅允许 HTTPS 站点 API');
      return;
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) => _SitePreviewDialog(
        site: site,
        apiUrl: apiUrl,
        apiClient: _siteApiClient,
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _repository?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalog;
    final query = _searchController.text;
    final sites = catalog?.searchSites(query) ?? const <TvBoxSite>[];
    final groups =
        catalog?.searchLiveGroups(query) ?? const <TvBoxLiveGroup>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  '接口资源目录',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: '重新读取默认接口缓存',
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        if (catalog != null || _m3uPlaylist != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (catalog != null)
                  Text(
                    '当前接口：${catalog.configName} · ${catalog.sites.length} 个站点 · ${catalog.liveGroups.length} 个 JSON 直播分组',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (_m3uPlaylist != null)
                  Text(
                    '当前本地直播：${_m3uPlaylist!.name} · ${_m3uPlaylist!.channelCount} 个频道',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
          child: TextField(
            controller: _searchController,
            enabled: !_loading && (catalog != null || _m3uPlaylist != null),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: '搜索站点、JSON 直播分组或 M3U 频道',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: '清除搜索',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    ),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: SegmentedButton<int>(
            segments: [
              ButtonSegment<int>(
                value: 0,
                icon: const Icon(Icons.language),
                label: Text('站点源 ${catalog?.sites.length ?? 0}'),
              ),
              ButtonSegment<int>(
                value: 1,
                icon: const Icon(Icons.live_tv),
                label: Text('JSON 直播 ${catalog?.liveChannelCount ?? 0}'),
              ),
              ButtonSegment<int>(
                value: 2,
                icon: const Icon(Icons.playlist_play),
                label: Text('M3U ${_m3uPlaylist?.channelCount ?? 0}'),
              ),
            ],
            selected: <int>{_section},
            onSelectionChanged: _loading
                ? null
                : (values) => setState(() => _section = values.first),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _messageState(
                      icon: Icons.error_outline,
                      title: '读取资源缓存失败',
                      message: _error!,
                    )
                  : catalog == null && _m3uPlaylist == null
                      ? _messageState(
                          icon: Icons.link_off,
                          title: '还没有默认资源',
                          message: '先到「我的 → 配置管理」导入你拥有或获授权的 JSON 或 M3U 配置。',
                        )
                      : _section == 0
                          ? catalog == null
                              ? _messageState(
                                  icon: Icons.movie_outlined,
                                  title: '还没有影视接口',
                                  message: '导入并设置一个默认 TVBox JSON 配置后，这里会显示站点目录。',
                                )
                              : _buildSites(sites)
                          : _section == 1
                              ? catalog == null
                                  ? _messageState(
                                      icon: Icons.live_tv_outlined,
                                      title: '没有 JSON 直播缓存',
                                      message: '当前没有默认 JSON 接口；你也可以切换到 M3U 标签查看本地直播列表。',
                                    )
                                  : _buildLiveGroups(groups)
                              : _m3uPlaylist == null
                                  ? _messageState(
                                      icon: Icons.playlist_remove,
                                      title: '没有默认 M3U 列表',
                                      message: '先到「我的 → 配置管理」导入本地 M3U/M3U8 文件并设为当前列表。',
                                    )
                                  : M3uLiveCatalogPane(
                                      entry: _m3uPlaylist!,
                                      query: query,
                                    ),
        ),
      ],
    );
  }

  Widget _buildSites(List<TvBoxSite> sites) {
    if (sites.isEmpty) {
      return _messageState(
        icon: Icons.search_off,
        title: '没有匹配的站点',
        message: '检查关键词，或切换到其他接口。',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
      itemCount: sites.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final site = sites[index];
        return Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.public)),
            title: Text(site.name),
            subtitle: Text(
              '${site.key} · ${site.searchable ? '支持搜索' : '未声明搜索'} · ${site.filterable ? '支持筛选' : '未声明筛选'}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.info_outline),
            onTap: () => _showSiteDetails(site),
          ),
        );
      },
    );
  }

  Widget _buildLiveGroups(List<TvBoxLiveGroup> groups) {
    if (groups.isEmpty) {
      return _messageState(
        icon: Icons.live_tv,
        title: '没有匹配的直播分组',
        message: '检查关键词，或确认配置中是否包含 lives 数据。',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
      itemCount: groups.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final group = groups[index];
        return Card(
          child: ExpansionTile(
            leading: const Icon(Icons.live_tv_outlined),
            title: Text(group.name),
            subtitle: Text(
              group.channels.isEmpty
                  ? '配置包含直播源地址；当前版本不自动下载 live.txt 或远程播放列表'
                  : '${group.channels.length} 个频道（仅展示 JSON 内嵌元数据）',
            ),
            children: [
              if (group.channels.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '外部播放列表暂不读取，避免未经验证的远程内容或脚本被自动执行。',
                      style: TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ),
                )
              else
                for (final channel in group.channels)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.tv, size: 18),
                    title: Text(channel.name),
                    trailing: channel.number == null
                        ? null
                        : Text(channel.number.toString()),
                  ),
            ],
          ),
        );
      },
    );
  }

  Widget _messageState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: Colors.white38),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }
}


class _SitePreviewDialog extends StatefulWidget {
  const _SitePreviewDialog({
    required this.site,
    required this.apiUrl,
    required this.apiClient,
  });
  final TvBoxSite site;
  final String apiUrl;
  final TvBoxSiteApiClient apiClient;
  @override
  State<_SitePreviewDialog> createState() => _SitePreviewDialogState();
}
class _SitePreviewDialogState extends State<_SitePreviewDialog> {
  final _searchController = TextEditingController();
  late Future<TvBoxMediaPage> _request;
  int _pageNumber = 1;
  int? _categoryId;
  @override
  void initState() { super.initState(); _request = _loadPage(1); }
  Future<TvBoxMediaPage> _loadPage(int pageNumber) {
    final parameters = <String, String>{'ac': 'list', 'pg': pageNumber.toString()};
    final keyword = _searchController.text.trim();
    if (keyword.isNotEmpty) parameters['wd'] = keyword;
    if (_categoryId != null) parameters['t'] = _categoryId.toString();
    return widget.apiClient.fetchPage(apiUrl: widget.apiUrl, queryParameters: parameters);
  }
  void _search() => setState(() { _pageNumber = 1; _request = _loadPage(1); });
  void _selectCategory(int? value) => setState(() { _categoryId = value; _pageNumber = 1; _request = _loadPage(1); });
  void _changePage(int value) => setState(() { _pageNumber = value; _request = _loadPage(value); });
  void _retry() => setState(() => _request = _loadPage(_pageNumber));
  @override
  void dispose() { _searchController.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.site.name),
      content: SizedBox(
        width: 560, height: 560,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: TextField(
              key: const ValueKey('site-preview-search'),
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: widget.site.searchable ? '搜索影视名称' : '此站点未声明搜索能力，仍可尝试查询',
                prefixIcon: const Icon(Icons.search), isDense: true,
              ),
            )),
            IconButton(tooltip: '搜索', onPressed: _search, icon: const Icon(Icons.arrow_forward)),
          ]),
          const SizedBox(height: 8),
          Expanded(child: FutureBuilder<TvBoxMediaPage>(
            future: _request,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError) {
                return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('站点目录读取失败'),
                  const SizedBox(height: 8),
                  Text(snapshot.error.toString(), style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(onPressed: _retry, icon: const Icon(Icons.refresh), label: const Text('重试')),
                ]));
              }
              final page = snapshot.data!;
              final categories = page.categories;
              final selectedExists = _categoryId == null || categories.any((category) => category.id == _categoryId);
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (categories.isNotEmpty)
                  DropdownButtonFormField<int?>(
                    key: ValueKey('site-preview-category-${selectedExists ? _categoryId ?? 'all' : 'all'}'),
                    initialValue: selectedExists ? _categoryId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: '影视分类', isDense: true),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('全部分类')),
                      for (final category in categories)
                        DropdownMenuItem<int?>(value: category.id, child: Text(category.name)),
                    ],
                    onChanged: _selectCategory,
                  ),
                const SizedBox(height: 6),
                Text('本页 ${page.items.length} 条 · 第 ${page.currentPage ?? _pageNumber} 页'
                  '${page.pageCount == null ? '' : ' / ${page.pageCount}'}'
                  '${page.totalCount == null ? '' : ' · 共 ${page.totalCount} 条'}',
                  style: const TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 4),
                Expanded(child: page.items.isEmpty
                  ? const Center(child: Text('没有找到影视条目，请调整分类或关键词。'))
                  : ListView.separated(
                      key: const ValueKey('site-preview-results'),
                      itemCount: page.items.length > 30 ? 30 : page.items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = page.items[index];
                        return ListTile(
                          dense: true,
                          title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text([
                            if (item.year != null) item.year!,
                            if (item.category != null) item.category!,
                            if (item.remarks != null) item.remarks!,
                          ].join(' · ')),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => TvBoxMediaDetailDialog(
                              apiUrl: widget.site.api!,
                              item: item,
                              apiClient: widget.apiClient,
                            ),
                          ),
                        );
                      },
                    )),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  TextButton.icon(
                    onPressed: _pageNumber > 1 ? () => _changePage(_pageNumber - 1) : null,
                    icon: const Icon(Icons.chevron_left), label: const Text('上一页')),
                  TextButton.icon(
                    onPressed: page.hasNextPage ? () => _changePage(_pageNumber + 1) : null,
                    icon: const Icon(Icons.chevron_right), label: const Text('下一页')),
                ]),
              ]);
            },
          )),
          const SizedBox(height: 4),
          const Text('当前仅读取并展示授权 API 的目录元数据；尚未请求详情或打开播放地址。',
            style: TextStyle(color: Colors.white60, fontSize: 11)),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭'))],
    );
  }
}
