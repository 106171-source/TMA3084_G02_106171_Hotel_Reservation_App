import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import 'ai_service.dart';

class FirebaseAiService implements AiService {
  final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-3.8-flash',
  );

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
        'Gemini could not answer. Check your connection and try again.',
      );
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Gemini request failed: $error');
      }
      throw AiException(
        'Gemini could not answer. Check your connection and try again.',
      );
    }
  }
}
