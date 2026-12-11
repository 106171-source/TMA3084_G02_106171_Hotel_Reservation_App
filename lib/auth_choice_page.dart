import 'package:flutter/material.dart';

import 'login_page.dart';
import 'register.dart';

class AuthChoicePage extends StatelessWidget {
  const AuthChoicePage({super.key});

  static const _hotelImage =
      'https://images.unsplash.com/photo-1566073771259-6a8506099945?auto=format&fit=crop&w=1800&q=85';

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  Widget _hotelPanel(BuildContext context, {required bool rounded}) {
    final colors = Theme.of(context).colorScheme;
    final panel = Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          _hotelImage,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: colors.primaryContainer,
            child: Icon(Icons.hotel, size: 82, color: colors.primary),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black.withValues(alpha: 0.74)],
            ),
          ),
        ),
        const Positioned(
          left: 28,
          right: 28,
          bottom: 32,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Grand RosiePosie Hotel',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Your comfortable stay starts here',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      ],
    );

    return rounded
        ? ClipRRect(borderRadius: BorderRadius.circular(24), child: panel)
        : panel;
  }

  Widget _choicePanel(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.hotel, size: 42, color: colors.primary),
              const SizedBox(height: 16),
              Text(
                'Welcome',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose an option to continue.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: () => _open(context, const RegisterPage()),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('New user'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _open(context, const LoginPage()),
                icon: const Icon(Icons.login),
                label: const Text('Log in'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  foregroundColor: colors.primary,
                  side: BorderSide(color: colors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 850) {
              return Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: _hotelPanel(context, rounded: false),
                  ),
                  Expanded(
                    flex: 5,
                    child: _choicePanel(context),
                  ),
                ],
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SizedBox(
                    height: 250,
                    child: _hotelPanel(context, rounded: true),
                  ),
                  const SizedBox(height: 16),
                  _choicePanel(context),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
