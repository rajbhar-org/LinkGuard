import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linkguard/banner_carousel.dart';
import 'package:linkguard/main.dart';

void main() {
  testWidgets('LinkGuard home screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      LinkGuardApp(bannerImageStream: Stream.value(const <String>[])),
    );

    expect(find.text('Check Before You Click.'), findsOneWidget);
    expect(find.byIcon(Icons.image_outlined), findsNothing);
    expect(find.text('SCAN QR CODE'), findsNothing);
    expect(find.text('Check URL'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Scan'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Terms & Conditions'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Social Media'), findsOneWidget);
    expect(find.text('About LinkGuard'), findsOneWidget);

    await tester.tap(find.text('About LinkGuard'));
    await tester.pumpAndSettle();
    expect(find.text('1.0.0'), findsOneWidget);
  });

  testWidgets('banner carousel rotates through 1000 images', (
    WidgetTester tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final imageUrls = List<String>.generate(
      1000,
      (index) => 'https://example.com/banner-$index.jpg',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FirebaseBannerBackground(imageUrls: imageUrls)),
      ),
    );
    await tester.pump();
    await tester.pump();

    final pageView = tester.widget<PageView>(find.byType(PageView));
    final pageDelegate =
        pageView.childrenDelegate as SliverChildBuilderDelegate;
    expect(pageDelegate.childCount, 1000);
    expect(find.bySemanticsLabel('Background image 1 of 1000'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.bySemanticsLabel('Background image 2 of 1000'), findsOneWidget);
    semantics.dispose();
  });

  test('parses the Cloudflare Worker text response', () {
    final result = AnalysisResultParser.parseBackendResponse({
      'text':
          '{"risk_score":12,"verdict":"Low risk","reasons":["No obvious indicators"],'
          '"recommendations":["Check the domain before opening"],'
          '"limitations":"Text-only analysis"}',
    });

    expect(result['risk_score'], 12);
    expect(result['risk_level'], 'Low');
    expect(result['reasons'], ['No obvious indicators']);
  });
}
