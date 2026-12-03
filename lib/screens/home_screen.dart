import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'catalog_screen.dart';
import 'media_library_screen.dart';
import 'settings_screen.dart';

const _mainSiteUrl = 'https://huqingci1234.github.io/hmh-share/';
const _feedbackEmail = '89181207@aliyun.com';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeContent(
        onOpenSettings: () => setState(() => _tab = 4),
        onOpenHistory: () => setState(() => _tab = 3),
      ),
      _tab == 1 ? const CatalogScreen() : const SizedBox.shrink(),
      _tab == 2
          ? const MediaLibraryScreen(mode: MediaLibraryMode.favorites)
          : const SizedBox.shrink(),
      _tab == 3
          ? const MediaLibraryScreen(mode: MediaLibraryMode.history)
          : const SizedBox.shrink(),
      _tab == 4 ? const SettingsScreen() : const SizedBox.shrink(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '尤湖沿影视',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: '设置',
            onPressed: () => setState(() => _tab = 4),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: '资源',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: '收藏',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history),
            label: '历史',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '我的',
          ),
        ],
      ),
    );
  }
}

class _HomeContent extends StatefulWidget {
  const _HomeContent({
    required this.onOpenSettings,
    required this.onOpenHistory,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onOpenHistory;

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;
  WebViewController? _webViewController;
  String? _webError;
  bool _webLoading = true;

  bool get _supportsEmbeddedWebView =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    if (_supportsEmbeddedWebView) {
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (_) {
              if (mounted) {
                setState(() {
                  _webLoading = true;
                  _webError = null;
                });
              }
            },
            onPageFinished: (_) {
              if (mounted) {
                setState(() => _webLoading = false);
              }
              // Scroll the actual website document inside the WebView.
              // No page content or source files on the website are modified.
              _webViewController?.runJavaScript(r"""
                (() => {
                  if (window.__youhuyanScrollTimer) {
                    clearInterval(window.__youhuyanScrollTimer);
                  }
                  window.__youhuyanScrollTimer = setInterval(() => {
                    const page = document.scrollingElement ||
                      document.documentElement;
                    const maxScroll = page.scrollHeight - window.innerHeight;
                    if (maxScroll <= 4) return;
                    if (page.scrollTop >= maxScroll - 2) {
                      page.scrollTo({top: 0, behavior: 'instant'});
                    } else {
                      page.scrollTop += 1;
                    }
                  }, 40);
                })();
              """);
            },
            onWebResourceError: (error) {
              if (error.isForMainFrame == true && mounted) {
                setState(() {
                  _webLoading = false;
                  _webError = '主网站暂时无法加载，请检查网络后重试。';
                });
              }
            },
          ),
        )
        ..loadRequest(Uri.parse(_mainSiteUrl));
      _webViewController = controller;
    }
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  Future<void> _openSiteExternally() async {
    final ok = await launchUrl(
      Uri.parse(_mainSiteUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('暂时无法打开主网站')),
      );
    }
  }

  Future<void> _sendFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: _feedbackEmail,
      queryParameters: {'subject': '尤湖沿影视 APP 问题反馈'},
    );
    final ok = await launchUrl(uri);
    if (!ok && mounted) {
      await Clipboard.setData(const ClipboardData(text: _feedbackEmail));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('未能打开邮件应用，反馈邮箱已复制')),
      );
    }
  }

  Future<void> _reloadSite() async {
    setState(() {
      _webError = null;
      _webLoading = true;
    });
    await _webViewController?.reload();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [Color(0xFF243C79), Color(0xFF126B78), Color(0xFF432D75)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'YOUHUYAN GLOBAL GROUP',
                style: TextStyle(
                  color: Colors.white70,
                  letterSpacing: 1.5,
                  fontSize: 11,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '尤湖沿环球集团',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 5),
              Text('官方网站 · 内容与服务入口',
                  style: TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AnimatedBuilder(
          animation: _floatController,
          builder: (context, child) {
            final dx = (_floatController.value - 0.5) * 18;
            return Transform.translate(
              offset: Offset(dx, 0),
              child: child,
            );
          },
          child: Material(
            color: const Color(0xFF202B45),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _supportsEmbeddedWebView ? null : _openSiteExternally,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.language, color: Color(0xFF75D6E8)),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        _mainSiteUrl,
                        style: TextStyle(
                          color: Color(0xFF8FDFFF),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (!_supportsEmbeddedWebView)
                      const Icon(Icons.open_in_new, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _sendFeedback,
                icon: const Icon(Icons.mail_outline),
                label: const Text('问题反馈 / 联系我们'),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filledTonal(
              tooltip: '刷新主网站',
              onPressed: _supportsEmbeddedWebView ? _reloadSite : _openSiteExternally,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_supportsEmbeddedWebView)
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 480,
              child: Stack(
                children: [
                  WebViewWidget(controller: _webViewController!),
                  if (_webLoading)
                    const Align(
                      alignment: Alignment.topCenter,
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  if (_webError != null)
                    Positioned.fill(
                      child: ColoredBox(
                        color: Color(0xFF171D2A),
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.cloud_off, size: 36),
                                SizedBox(height: 10),
                                Text(_webError!, textAlign: TextAlign.center),
                                SizedBox(height: 10),
                                FilledButton.icon(
                                  onPressed: _reloadSite,
                                  icon: Icon(Icons.refresh),
                                  label: Text('重新加载'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          )
        else
          Card(
            child: ListTile(
              leading: const Icon(Icons.open_in_browser),
              title: const Text('在浏览器中打开主网站'),
              subtitle: const Text('当前桌面平台使用系统浏览器访问网站。'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openSiteExternally,
            ),
          ),
        const SizedBox(height: 18),
        const Text(
          '快捷入口',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.history)),
            title: const Text('继续观看'),
            subtitle: const Text('查看本地保存的观看记录和播放进度'),
            trailing: const Icon(Icons.chevron_right),
            onTap: widget.onOpenHistory,
          ),
        ),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.link)),
            title: const Text('接口管理'),
            subtitle: const Text('导入和管理 JSON / M3U 资源配置'),
            trailing: const Icon(Icons.chevron_right),
            onTap: widget.onOpenSettings,
          ),
        ),
        const Text(
          '主网站仅在 APP 内展示，不会修改网站仓库或网站内容。已有 JSON 接口、M3U 列表、收藏和观看历史均保留在原有本地存储中。',
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ],
    );
  }
}
