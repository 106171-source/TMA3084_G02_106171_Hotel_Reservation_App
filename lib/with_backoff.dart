import 'ai_service.dart';

/// Runs [task]. When the service says "too many requests", waits and tries
/// again. The wait doubles each time: 1 s, 2 s, 4 s.
Future<T> withBackoff<T>(Future<T> Function() task, {int retries = 3}) async {
  var delay = const Duration(seconds: 1);
  for (var attempt = 0; ; attempt++) {
    try {
      return await task();
    } on RateLimitException {
      if (attempt >= retries) rethrow;
      await Future<void>.delayed(delay);
      delay *= 2;
    }
  }
}
