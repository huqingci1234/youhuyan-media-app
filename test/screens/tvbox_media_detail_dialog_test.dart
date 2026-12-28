import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:youhuyan_media/models/tvbox_media.dart';
import 'package:youhuyan_media/screens/tvbox_media_detail_dialog.dart';
import 'package:youhuyan_media/services/tvbox_site_api_client.dart';

Future<void> _pumpDialog(WidgetTester tester) async {
  // The dialog contains an indeterminate progress indicator while its Future
  // is pending. pumpAndSettle() cannot finish while that animation is active.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

void main() {
  const item = TvBoxMediaItem(
    id: 'movie-42',
    title: '详情页面测试影片',
    year: '2026',
    category: '科幻',
  );

  testWidgets('shows detail metadata and keeps episode URL inert',
      (tester) async {
    var requestCount = 0;
    final api = TvBoxSiteApiClient(
      clientFactory: () => MockClient((request) async {
        requestCount++;
        expect(request.url.scheme, 'https');
        expect(request.url.queryParameters['token'], 'authorized-token');
        expect(request.url.queryParameters['ac'], 'detail');
        expect(request.url.queryParameters['ids'], 'movie-42');
        return http.Response.bytes(
          utf8.encode(jsonEncode({
            'list': [
              {
                'vod_id': 'movie-42',
                'vod_name': '详情页面测试影片',
                'vod_year': '2026',
                'vod_content': '仅用于 Widget 测试的剧情简介',
                'vod_director': '测试导演',
                'vod_actor': '测试演员',
                'vod_play_from': '授权测试线路',
                'vod_play_url':
                    '第1集\$https://media.example.invalid/episode.m3u8',
              }
            ]
          })),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => TvBoxMediaDetailDialog(
                  apiUrl:
                      'https://authorized.example.invalid/api.php?token=authorized-token',
                  item: item,
                  apiClient: api,
                ),
              ),
              child: const Text('打开详情'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开详情'));
    await _pumpDialog(tester);

    expect(find.text('详情页面测试影片'), findsOneWidget);
    expect(find.text('年份：2026'), findsOneWidget);
    expect(find.text('导演：测试导演'), findsOneWidget);
    expect(find.text('演员：测试演员'), findsOneWidget);
    expect(find.text('剧情简介'), findsOneWidget);
    expect(find.text('授权测试线路'), findsOneWidget);
    expect(find.text('第1集'), findsOneWidget);
    expect(find.textContaining('播放地址尚未验证，暂不播放'), findsOneWidget);
    expect(find.textContaining('media.example.invalid'), findsNothing);
    expect(requestCount, 1);
  });

  testWidgets('shows retry action after a failed detail request',
      (tester) async {
    var requestCount = 0;
    final api = TvBoxSiteApiClient(
      clientFactory: () => MockClient((request) async {
        requestCount++;
        if (requestCount == 1) {
          return http.Response('temporarily unavailable', 503);
        }
        return http.Response(
          jsonEncode({
            'list': [
              {'vod_id': 'movie-42', 'vod_name': '重试成功影片'}
            ]
          }),
          200,
        );
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => TvBoxMediaDetailDialog(
                  apiUrl: 'https://authorized.example.invalid/api.php',
                  item: item,
                  apiClient: api,
                ),
              ),
              child: const Text('打开详情'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开详情'));
    await _pumpDialog(tester);
    expect(find.text('影片详情读取失败'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await _pumpDialog(tester);

    expect(find.text('重试成功影片'), findsOneWidget);
    expect(requestCount, 2);
  });
}
