import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youhuyan_media/main.dart';

void main() {
  testWidgets('renders the home shell and desktop website fallback',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(const YouhuyanApp());
    await tester.pumpAndSettle();

    expect(find.text('尤湖沿影视'), findsOneWidget);
    expect(find.text('在浏览器中打开尤湖沿主网站'), findsOneWidget);
    expect(find.text('首页'), findsOneWidget);
  });
}
