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
      _HomeContent(),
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
  const _HomeContent();

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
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
              // Auto-scroll the actual page inside the WebView, then loop to top.
              // This injects runtime behavior only; it does not edit the website.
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
    if (!_supportsEmbeddedWebView) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: ListTile(
              leading: const Icon(Icons.open_in_browser),
              title: const Text('在浏览器中打开尤湖沿主网站'),
              subtitle: const Text(_mainSiteUrl),
              trailing: const Icon(Icons.open_in_new),
              onTap: _openSiteExternally,
            ),
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        WebViewWidget(controller: _webViewController!),
        if (_webLoading)
          const Align(
            alignment: Alignment.topCenter,
            child: LinearProgressIndicator(minHeight: 2),
          ),
        Positioned(
          top: 8,
          right: 8,
          child: SafeArea(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton.filledTonal(
                  tooltip: '问题反馈',
                  onPressed: _sendFeedback,
                  icon: const Icon(Icons.mail_outline),
                ),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  tooltip: '刷新主网站',
                  onPressed: _reloadSite,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
        ),
        if (_webError != null)
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0xFF171D2A),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off, size: 36),
                      const SizedBox(height: 10),
                      Text(_webError!, textAlign: TextAlign.center),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: _reloadSite,
                        icon: const Icon(Icons.refresh),
                        label: const Text('重新加载'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
