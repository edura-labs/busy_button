// ignore_for_file: deprecated_member_use

import 'package:busy_button/busy_button.dart';
import 'package:flutter/material.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, this.home = const SendPage()});

  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'busy_button',
        theme: ThemeData(colorSchemeSeed: Colors.blue),
        darkTheme: ThemeData(colorSchemeSeed: Colors.blue, brightness: Brightness.dark),
        home: home,
      );
}

/// Stands in for a server.
Future<void> work([int milliseconds = 1500]) => Future<void>.delayed(Duration(milliseconds: milliseconds));

/// The first try fails, and the second one works.
class SendPage extends StatefulWidget {
  const SendPage({super.key});

  @override
  State<SendPage> createState() => _SendPageState();
}

class _SendPageState extends State<SendPage> {
  int _tries = 0;
  String _message = 'To Ada Obi, Zenith Bank';

  Future<bool> _send() async {
    await work();
    final worked = ++_tries % 2 == 0;
    if (mounted) setState(() => _message = worked ? 'Sent to Ada Obi' : 'No connection. Nothing was sent.');
    return worked;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Send money'),
          actions: [
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const KindsPage())),
              child: const Text('More'),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text('₦ 48,500.00', textAlign: TextAlign.center, style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: 8),
              Text(_message, textAlign: TextAlign.center),
              const Spacer(),
              BusyButton(
                onPressed: _send,
                doneFor: const Duration(milliseconds: 1200),
                child: Text(_tries.isOdd ? 'Try again' : 'Send'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      );
}

/// Every kind of button, and one that is not from this package.
class KindsPage extends StatelessWidget {
  const KindsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('More buttons')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 20,
            children: [
              const BusyButton(onPressed: work, child: Text('Create account')),
              const BusyButton(kind: BusyButtonKind.tonal, onPressed: work, child: Text('Add to basket')),
              const BusyButton(
                kind: BusyButtonKind.outlined,
                onPressed: work,
                busyChild: Text('Exporting…'),
                child: Text('Export statement'),
              ),
              const BusyButton(
                kind: BusyButtonKind.plain,
                color: Colors.red,
                onPressed: work,
                child: Text('Delete card'),
              ),
              BusyButton(
                onPressed: work,
                doneFor: const Duration(seconds: 1),
                builder: (_, onPressed, child) => FloatingActionButton(onPressed: onPressed, child: child),
                child: const Icon(Icons.cloud_upload),
              ),
            ],
          ),
        ),
      );
}
