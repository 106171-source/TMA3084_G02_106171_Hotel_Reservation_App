import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/hotel_service.dart';
import 'package:hotel_reservation_app/service_page.dart';
import 'package:hotel_reservation_app/service_repository.dart';

import 'in_memory_service_repository.dart';

const laundry = HotelService(
  id: 'a',
  title: 'Laundry',
  description: '2 shirts and 1 pair of trousers',
  iconKey: 'laundry',
);

const towels = HotelService(
  id: 'b',
  title: 'Room service',
  description: 'Two extra towels please',
  iconKey: 'room_service',
);

/// A tall test screen, so every tile and dialog is visible and tappable.
Future<void> pumpPage(
  WidgetTester tester,
  InMemoryServiceRepository repository,
) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(home: ServicePage(repository: repository)),
  );
  await tester.pumpAndSettle();
}

/// The tile the guest taps to choose a service.
Finder tile(String key) => find.byKey(ValueKey('tile_$key'));

/// Text inside the summary list only, not the tiles.
Finder inSummary(String text) =>
    find.descendant(of: find.byType(ListTile), matching: find.text(text));

void main() {
  testWidgets('empty: shows every service tile and a hint', (tester) async {
    await pumpPage(tester, InMemoryServiceRepository());

    expect(tile('laundry'), findsOneWidget);
    expect(tile('spa'), findsOneWidget);
    expect(
      find.text('No requests yet. Tap a service above to add one.'),
      findsOneWidget,
    );
    expect(find.text('Summary of your requests (0)'), findsOneWidget);
  });

  testWidgets('read: the summary lists every request', (tester) async {
    await pumpPage(tester, InMemoryServiceRepository([laundry, towels]));

    expect(find.text('Summary of your requests (2)'), findsOneWidget);
    expect(inSummary('Laundry'), findsOneWidget);
    expect(inSummary('2 shirts and 1 pair of trousers'), findsOneWidget);
    expect(inSummary('Room service'), findsOneWidget);
  });

  testWidgets('create: tap a service, describe it, press OK', (tester) async {
    final repository = InMemoryServiceRepository();
    await pumpPage(tester, repository);

    await tester.tap(tile('laundry'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '3 shirts, please');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(inSummary('Laundry'), findsOneWidget);
    expect(inSummary('3 shirts, please'), findsOneWidget);
    expect(find.text('Summary of your requests (1)'), findsOneWidget);
    expect(find.text('Laundry added'), findsOneWidget);
    expect(repository.items.single.iconKey, 'laundry');
  });

  testWidgets('create: OK with an empty description shows an error', (
    tester,
  ) async {
    final repository = InMemoryServiceRepository();
    await pumpPage(tester, repository);

    await tester.tap(tile('spa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Please describe what you need'), findsOneWidget);
    expect(repository.items, isEmpty);
  });

  testWidgets('create: Cancel adds nothing', (tester) async {
    final repository = InMemoryServiceRepository();
    await pumpPage(tester, repository);

    await tester.tap(tile('spa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repository.items, isEmpty);
    expect(find.text('What do you need?'), findsNothing);
  });

  testWidgets('update: editing changes the description', (tester) async {
    final repository = InMemoryServiceRepository([laundry]);
    await pumpPage(tester, repository);

    await tester.tap(find.byTooltip('Edit Laundry'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '5 shirts, please');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(inSummary('5 shirts, please'), findsOneWidget);
    expect(find.text('Request updated'), findsOneWidget);
    expect(repository.items.single.id, 'a');
  });

  testWidgets('delete: confirming removes the request', (tester) async {
    final repository = InMemoryServiceRepository([laundry, towels]);
    await pumpPage(tester, repository);

    await tester.tap(find.byTooltip('Delete Laundry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(inSummary('Laundry'), findsNothing);
    expect(inSummary('Room service'), findsOneWidget);
    expect(find.text('Request deleted'), findsOneWidget);
  });

  testWidgets('delete: cancelling keeps the request', (tester) async {
    final repository = InMemoryServiceRepository([laundry]);
    await pumpPage(tester, repository);

    await tester.tap(find.byTooltip('Delete Laundry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(inSummary('Laundry'), findsOneWidget);
    expect(repository.items, hasLength(1));
  });

  testWidgets('error: a failed save shows a message', (tester) async {
    final repository = InMemoryServiceRepository()
      ..failWith = ServiceException('Could not save the request.');
    await pumpPage(tester, repository);

    await tester.tap(tile('gym'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Open at 6 am');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Could not save the request.'), findsOneWidget);
  });
}
