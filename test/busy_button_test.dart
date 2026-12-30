// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:busy_button/busy_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<Completer<Object?>> presses;
  setUp(() => presses = []);

  Future<Object?> press() {
    presses.add(Completer());
    return presses.last.future;
  }

  Widget app(Widget child, {bool still = false}) => MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: still),
            child: Scaffold(body: Center(child: child)),
          ),
        ),
      );

  bool spins(WidgetTester tester) =>
      find.byType(CupertinoActivityIndicator).evaluate().isNotEmpty ||
      find.byType(CircularProgressIndicator).evaluate().isNotEmpty;

  Finder tick() => find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_Tick');

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('spins until the action is done, and ignores more taps', (tester) async {
    await tester.pumpWidget(app(BusyButton(onPressed: press, child: const Text('Send'))));
    final size = tester.getSize(find.byType(BusyButton));
    // Before the first frame, and after it.
    await tester.tap(find.text('Send'));
    await tester.tap(find.text('Send'));
    await tester.pump();
    await tester.tap(find.text('Send'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 250));
    expect((presses.length, spins(tester)), (1, true));
    expect(tester.getSize(find.byType(BusyButton)), size);
    presses.single.complete();
    await settle(tester);
    expect(spins(tester), isFalse);
    await tester.tap(find.text('Send'));
    expect(presses.length, 2);
    presses.last.complete();
    await settle(tester);
  }, variant: TargetPlatformVariant.all());

  testWidgets('is the button of the platform, and stays in colour while busy', (tester) async {
    for (final kind in BusyButtonKind.values) {
      await tester.pumpWidget(app(BusyButton(kind: kind, onPressed: press, busy: true, child: const Text('Send'))));
      final apple = [TargetPlatform.iOS, TargetPlatform.macOS].contains(debugDefaultTargetPlatformOverride);
      expect(find.byType(CupertinoButton), apple ? findsOneWidget : findsNothing);
      expect(find.byWidgetPredicate((w) => w is ButtonStyleButton && w.enabled), apple ? findsNothing : findsOneWidget);
      expect(find.byType(CupertinoActivityIndicator), apple ? findsOneWidget : findsNothing);
    }
  }, variant: TargetPlatformVariant.all());

  testWidgets('the keyboard cannot press it twice either', (tester) async {
    await tester.pumpWidget(app(BusyButton(onPressed: press, child: const Text('Send'))));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(presses.length, 1);
  });

  testWidgets('a quick action does not make the spinner flash', (tester) async {
    await tester.pumpWidget(app(BusyButton(onPressed: () async => null, child: const Text('Send'))));
    await tester.tap(find.text('Send'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(spins(tester), isTrue);
    await settle(tester);
    expect(spins(tester), isFalse);
  });

  testWidgets('shows a tick when it worked, only when asked to', (tester) async {
    BusyButton button(Duration doneFor) => BusyButton(onPressed: press, doneFor: doneFor, child: const Text('Send'));
    for (final (doneFor, result, shown) in [
      (const Duration(seconds: 3), null, true),
      (const Duration(seconds: 3), false, false),
      (Duration.zero, null, false),
    ]) {
      await tester.pumpWidget(app(button(doneFor)));
      await tester.tap(find.byType(BusyButton));
      await tester.pump(const Duration(milliseconds: 400));
      presses.last.complete(result);
      await settle(tester);
      expect(tick(), shown ? findsOneWidget : findsNothing, reason: '$doneFor $result');
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(tick(), findsNothing);
    }
  });

  testWidgets('an error goes on its way, and the button can be pressed again', (tester) async {
    Object? caught;
    await runZonedGuarded(() async {
      await tester.pumpWidget(app(BusyButton(onPressed: press, child: const Text('Send'))));
      await tester.tap(find.text('Send'));
      await tester.pump(const Duration(milliseconds: 400));
      presses.single.completeError('offline');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
    }, (error, _) => caught = error);
    caught ??= tester.takeException();
    expect(caught, 'offline');
    final shaken = tester.getCenter(find.text('Send')).dx;
    expect(shaken, isNot(400));
    await settle(tester);
    expect(tester.getCenter(find.text('Send')).dx, 400);
    await tester.tap(find.text('Send'));
    expect(presses.length, 2);
  });

  testWidgets('does not shake for someone who wants less motion', (tester) async {
    await tester.pumpWidget(app(BusyButton(onPressed: press, child: const Text('Send')), still: true));
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(milliseconds: 400));
    presses.single.complete(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(tester.getCenter(find.text('Send')).dx, 400);
  });

  testWidgets('can leave the screen while it is busy', (tester) async {
    await tester.pumpWidget(app(BusyButton(onPressed: press, child: const Text('Send'))));
    await tester.tap(find.text('Send'));
    await tester.pump();
    await tester.pumpWidget(app(const SizedBox()));
    presses.single.complete();
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('is disabled without an action, and busy from outside', (tester) async {
    await tester.pumpWidget(app(const BusyButton(onPressed: null, child: Text('Send'))));
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).enabled, isFalse);
    await tester.pumpWidget(app(BusyButton(onPressed: press, busy: true, child: const Text('Send'))));
    await tester.tap(find.text('Send'), warnIfMissed: false);
    expect((presses.length, spins(tester)), (0, true));
    await tester.pumpWidget(app(BusyButton(onPressed: press, child: const Text('Send'))));
    await tester.tap(find.text('Send'));
    expect(presses.length, 1);
  });

  testWidgets('screen readers hear the label and that it is busy', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(BusyButton(onPressed: press, child: const Text('Send'))));
    await tester.tap(find.text('Send'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final data = tester.getSemantics(find.text('Send')).getSemanticsData();
    expect((data.label, data.value), ('Send', 'In progress'));
    semantics.dispose();
  }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS}));

  testWidgets('works in any other button, and in a CupertinoApp', (tester) async {
    await tester.pumpWidget(CupertinoApp(
      home: Center(
        child: BusyButton(
          onPressed: press,
          busyChild: const Text('Sending a rather long text'),
          builder: (_, onPressed, child) => GestureDetector(onTap: onPressed, child: child),
          child: const Text('Send'),
        ),
      ),
    ));
    final size = tester.getSize(find.text('Send'));
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Sending a rather long text'), findsOneWidget);
    expect(tester.getSize(find.byType(GestureDetector)), size);
    expect(tester.takeException(), isNull);
  });
}
