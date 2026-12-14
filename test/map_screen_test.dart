import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hotel_reservation_app/map_page.dart';

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'MAPTILER_KEY=');
  });

  testWidgets(
    'denied location permission displays a clear message',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MapPage(
            loadHotels: false,
            isLocationServiceEnabled: () async => true,
            checkLocationPermission: () async =>
                LocationPermission.deniedForever,
          ),
        ),
      );

      await tester.tap(find.byTooltip('Locate me'));
      await tester.pump();

      expect(
        find.text(
          'Location permission denied. Allow it in Settings to find '
          'the nearest hotel.',
        ),
        findsOneWidget,
      );
    },
  );
}
