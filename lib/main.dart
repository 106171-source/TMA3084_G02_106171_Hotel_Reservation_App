import 'package:flutter/material.dart';

import 'booking_form_page.dart';

void main() => runApp(const HotelApp());

class HotelApp extends StatelessWidget {
  const HotelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hotel Reservation',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 255, 62, 191),
        ),
        useMaterial3: true,
      ),
      home: const BookingFormPage(),
    );
  }
}
