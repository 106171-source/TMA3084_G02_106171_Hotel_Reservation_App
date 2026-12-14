import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_service.dart';
import 'package:hotel_reservation_app/with_backoff.dart';

void main() {
  test('withBackoff returns a successful result immediately', () async {
    var calls = 0;

    final result = await withBackoff(() async {
      calls++;
      return 'answer';
    });

    expect(result, 'answer');
    expect(calls, 1);
  });

  test('withBackoff retries rate-limit errors', () async {
    var calls = 0;

    final result = await withBackoff(() async {
      calls++;
      if (calls == 1) throw RateLimitException();
      return 'answer after retry';
    });

    expect(result, 'answer after retry');
    expect(calls, 2);
  });
}
