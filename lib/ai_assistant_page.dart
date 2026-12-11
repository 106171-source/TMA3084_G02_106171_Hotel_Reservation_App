import 'package:flutter/material.dart';

import 'ai_service.dart';
import 'firebase_ai_service.dart';

enum AiStatus { empty, loading, success, error }

class AiAssistantPage extends StatefulWidget {
  const AiAssistantPage({super.key});

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  final _promptController = TextEditingController();
  final _aiService = FirebaseAiService();

  String _answer = '';
  String _error = '';
  AiStatus _status = AiStatus.empty;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _askGemini() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty || _status == AiStatus.loading) return;

    setState(() {
      _status = AiStatus.loading;
      _answer = '';
      _error = '';
    });

    try {
      final answer = await _aiService.ask(prompt);
      if (!mounted) return;
      setState(() {
        _answer = answer;
        _status = AiStatus.success;
      });
    } on AiException catch (error) {
      _fail(error.message);
    } catch (_) {
      _fail('Something went wrong. Please try again.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
      _status = AiStatus.error;
    });
  }

  Widget _statusContent() => switch (_status) {
        AiStatus.empty => const Text('Ask to begin.'),
        AiStatus.loading => const Center(
            child: CircularProgressIndicator(),
          ),
        AiStatus.success => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_answer),
            ),
          ),
        AiStatus.error => Text(
            _error,
            style: const TextStyle(color: Colors.red),
          ),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hotel AI Assistant')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ask a question about planning your hotel stay.',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _promptController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Your question',
                hintText: 'Example: What should I pack for a weekend trip?',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _status == AiStatus.loading ? null : _askGemini,
              icon: _status == AiStatus.loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(
                _status == AiStatus.loading ? 'Thinking…' : 'Ask Gemini',
              ),
            ),
            const SizedBox(height: 20),
            _statusContent(),
          ],
        ),
      ),
    );
  }
}
