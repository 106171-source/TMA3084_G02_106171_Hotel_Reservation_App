import 'dart:async';

import 'package:hotel_reservation_app/ai_service.dart';

/// A fake AI service for tests. It never calls Firebase or the network.
class FakeAiService implements AiService {
  FakeAiService({
    this.answer = 'Pack light clothes and a charger.',
    this.error,
    this.failTimes = 1 << 30,
    this.gate,
  });

  /// Returned when the call succeeds.
  final String answer;

  /// Thrown for the first [failTimes] calls. Null means never fail.
  final Object? error;
  final int failTimes;

  /// When set, the call waits until the test completes this.
  final Completer<String>? gate;

  int calls = 0;
  String? lastPrompt;

  @override
  Future<String> ask(String prompt) async {
    calls++;
    lastPrompt = prompt;
    if (gate != null) return gate!.future;
    if (error != null && calls <= failTimes) throw error!;
    return answer;
  }
}
