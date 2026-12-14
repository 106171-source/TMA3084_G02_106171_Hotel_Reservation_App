import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'auth_choice_page.dart';
import 'firebase_options.dart';

final db = FirebaseDatabase.instanceFor(
  app: Firebase.app(),
  databaseURL: 'https://tma3084-lab07-defdb-default-rtdb.asia-southeast1.firebasedatabase.app',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseAppCheck.instance.activate(providerWeb: WebDebugProvider());

  runApp(const HotelApp());
}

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
      home: const AuthChoicePage(),
    );
  }
}
