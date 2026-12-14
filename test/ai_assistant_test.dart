import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_assistant_page.dart';
import 'package:hotel_reservation_app/ai_service.dart';

import 'fake_ai_service.dart';

Future<void> pumpPage(WidgetTester tester, AiService service) {
  return tester.pumpWidget(
    MaterialApp(home: AiAssistantPage(service: service)),
  );
}

Future<void> ask(WidgetTester tester, String question) async {
  await tester.enterText(find.byType(TextField), question);
  await tester.tap(find.text('Ask Gemini'));
}

void main() {
  testWidgets('empty: shows a hint before anything is asked', (tester) async {
    await pumpPage(tester, FakeAiService());

    expect(find.text('Ask to begin.'), findsOneWidget);
  });

  testWidgets('success: shows the answer', (tester) async {
    final fake = FakeAiService(answer: 'Bring a light jacket.');
    await pumpPage(tester, fake);

    await ask(tester, 'What should I pack?');
    await tester.pumpAndSettle();

    expect(find.text('Bring a light jacket.'), findsOneWidget);
    expect(fake.lastPrompt, 'What should I pack?');
  });

  testWidgets('loading: shows Thinking while the AI works', (tester) async {
    final gate = Completer<String>();
    await pumpPage(tester, FakeAiService(gate: gate));

    await ask(tester, 'Hello');
    await tester.pump();

    expect(find.text('Thinking…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    gate.complete('Done');
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('error: shows the message and a Try again button', (
    tester,
  ) async {
    final fake = FakeAiService(error: AiException('Something broke.'));
    await pumpPage(tester, fake);

    await ask(tester, 'Hello');
    await tester.pumpAndSettle();

    expect(find.text('Something broke.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('timeout: shows the timed out message', (tester) async {
    final fake = FakeAiService(error: AiException('Timed out.'));
    await pumpPage(tester, fake);

    await ask(tester, 'Hello');
    await tester.pumpAndSettle();

    expect(find.text('Timed out.'), findsOneWidget);
  });

  testWidgets('unknown error: shows a safe message, no red screen', (
    tester,
  ) async {
    final fake = FakeAiService(error: StateError('boom'));
    await pumpPage(tester, fake);

    await ask(tester, 'Hello');
    await tester.pumpAndSettle();

    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('empty question: the AI is not called', (tester) async {
    final fake = FakeAiService();
    await pumpPage(tester, fake);

    await tester.tap(find.text('Ask Gemini'));
    await tester.pump();

    expect(fake.calls, 0);
    expect(find.text('Ask to begin.'), findsOneWidget);
  });

  testWidgets('rate limit: waits, retries, then shows the answer', (
    tester,
  ) async {
    final fake = FakeAiService(
      error: RateLimitException(),
      failTimes: 1,
      answer: 'Second try worked.',
    );
    await pumpPage(tester, fake);

    await ask(tester, 'Hello');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(fake.calls, 2);
    expect(find.text('Second try worked.'), findsOneWidget);
  });

  testWidgets('Try again asks the AI a second time', (tester) async {
    final fake = FakeAiService(
      error: AiException('Failed once.'),
      failTimes: 1,
      answer: 'Now it works.',
    );
    await pumpPage(tester, fake);

    await ask(tester, 'Hello');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Now it works.'), findsOneWidget);
    expect(fake.calls, 2);
  });
}
