import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF136C68),
        ),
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
  // Native logging channel
  static const _loggingChannel = MethodChannel(
    'com.example.mobilelogging/logging',
  );

  int _errorCount = 0;
  String _lastMessage = _emptyMessage;

  // Generate synthetic error
  Future<void> _generateTestError() async {
    try {
      throw StateError(_testMessage);
    } on StateError catch (error) {
      // 1. Write local Flutter log
      debugPrint(
        '[ERROR] MobileLoggingPoC: ${error.message}',
      );

      // 2. Update UI
      setState(() {
        _errorCount++;
        _lastMessage = _testMessage;
      });

      // 3. Forward error to native iOS
      await _sendErrorToNative(_testMessage);
    }
  }

  // Send error through Platform Channel
  Future<void> _sendErrorToNative(String message) async {
    try {
      final accepted = await _loggingChannel.invokeMethod<bool>(
        'logError',
        {
          'message': message,
        },
      );

      if (accepted == true) {
        debugPrint(
          '[EDOT] Native log submission accepted',
        );
      } else {
        debugPrint(
          '[EDOT] Native log submission not accepted',
        );
      }
    } on PlatformException catch (error) {
      debugPrint(
        '[EDOT] Platform error: ${error.code} - ${error.message}',
      );
    } on MissingPluginException {
      debugPrint(
        '[EDOT] Native logging channel is unavailable',
      );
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
              constraints: const BoxConstraints(
                maxWidth: 600,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Mobile Logging PoC',
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Flutter · Dart · EDOT iOS',
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'EDOT Flutter PoC',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          const Text('Errors generated'),
                          Text(
                            '$_errorCount',
                            style: textTheme.displaySmall,
                          ),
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
                    child: const Text(
                      'Generate test error',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    key: const Key('reset'),
                    onPressed: _reset,
                    child: const Text('Reset'),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Synthetic data only. Error logs are '
                    'forwarded to EDOT iOS through '
                    'Flutter MethodChannel.',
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