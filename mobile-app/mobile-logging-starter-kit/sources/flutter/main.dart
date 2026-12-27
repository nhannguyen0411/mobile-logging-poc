import 'package:flutter/material.dart';

const _testMessage = 'Mobile Logging PoC - Test Error';
const _emptyMessage = 'No error generated yet.';

void main() => runApp(const LoggingPocApp());

class LoggingPocApp extends StatelessWidget {
  const LoggingPocApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mobile Logging PoC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF136C68)),
        useMaterial3: true,
      ),
      home: const LoggingScreen(),
    );
  }
}

class LoggingScreen extends StatefulWidget {
  const LoggingScreen({super.key});

  @override
  State<LoggingScreen> createState() => _LoggingScreenState();
}

class _LoggingScreenState extends State<LoggingScreen> {
  int _errorCount = 0;
  String _lastMessage = _emptyMessage;

  void _generateTestError() {
    try {
      throw StateError(_testMessage);
    } on StateError catch (error) {
      // Baseline hook: replace/augment with the native SDK plugin later.
      debugPrint('[ERROR] MobileLoggingPoC: ${error.message}');
      setState(() {
        _errorCount++;
        _lastMessage = _testMessage;
      });
    }
  }

  void _reset() {
    setState(() {
      _errorCount = 0;
      _lastMessage = _emptyMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Mobile Logging PoC', style: textTheme.headlineMedium),
                  const SizedBox(height: 12),
                  const Text('Flutter · Dart'),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Local baseline', style: textTheme.titleMedium),
                          const SizedBox(height: 12),
                          const Text('Errors generated'),
                          Text('$_errorCount', style: textTheme.displaySmall),
                          const Divider(),
                          const Text('Last event'),
                          const SizedBox(height: 8),
                          Text(_lastMessage),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const Key('generate_test_error'),
                    onPressed: _generateTestError,
                    child: const Text('Generate test error'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    key: const Key('reset'),
                    onPressed: _reset,
                    child: const Text('Reset'),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Synthetic data only. Local console output; no SDK or network connection.',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
