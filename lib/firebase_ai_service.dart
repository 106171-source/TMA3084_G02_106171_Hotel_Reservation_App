import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import 'ai_service.dart';

class FirebaseAiService implements AiService {
  final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-2.5-flash',
  );

  static const _generic =
      'Gemini could not answer. Check your connection and try again.';

  @override
  Future<String> ask(String prompt) async {
    try {
      final response = await _model
          .generateContent([Content.text(prompt)])
          .timeout(const Duration(seconds: 20));

      final answer = response.text?.trim();
      if (answer == null || answer.isEmpty) {
        throw AiException(
          'Gemini did not return an answer. Try another question.',
        );
      }

      return answer;
    } on AiException {
      rethrow;
    } on QuotaExceeded catch (error) {
      if (kDebugMode) {
        debugPrint('Firebase AI quota exceeded: $error');
      }
      throw RateLimitException();
    } on TimeoutException {
      if (kDebugMode) {
        debugPrint('Firebase AI request timed out.');
      }
      throw AiException(
        kDebugMode
            ? 'Gemini error: the request took longer than 20 seconds.'
            : _generic,
      );
    } on FirebaseAIException catch (error) {
      if (kDebugMode) {
        debugPrint('Gemini request failed: $error');
      }
      // In debug mode the real reason is shown so it can be fixed.
      throw AiException(
        kDebugMode ? 'Gemini error: ${error.message}' : _generic,
      );
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Gemini request failed: $error');
      }
      throw AiException(kDebugMode ? 'Gemini error: $error' : _generic);
    }
  }
}
