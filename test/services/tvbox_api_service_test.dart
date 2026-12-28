import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:youhuyan_media/services/tvbox_api_service.dart';

void main() {
  test('loads category list and maps TVBox video fields', () async {
    final client = MockClient((request) async {
      expect(request.url.queryParameters['ac'], 'videolist');
      return http.Response.bytes(utf8.encode(jsonEncode({
        'page': '1',
        'pagecount': '3',
        'total': '25',
        'list': [{'vod_id': 7, 'vod_name': '示例影片', 'vod_pic': 'https://img.example/a.jpg'}],
      })), 200, headers: {'content-type': 'application/json'});
    });
    final api = TvBoxApiService(client: client);
    final result = await api.videos('https://api.example.test/api.php/provide/vod', page: 1);
    expect(result.items.single.title, '示例影片');
    expect(result.items.single.id, '7');
    expect(result.pageCount, 3);
    api.close();
  });

  test('rejects non-HTTPS endpoints before making a request', () async {
    final api = TvBoxApiService(client: MockClient((_) async => http.Response('{}', 200)));
    expect(() => api.categories('http://example.test/api'), throwsFormatException);
    api.close();
  });
}
