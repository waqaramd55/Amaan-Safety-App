import 'package:amaan/main.dart';
import 'package:amaan/services/alert_service.dart';
import 'package:amaan/services/trigger_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  testWidgets('alerts every contact after 5 seconds', (tester) async {
    final h = AlertHarness();
    h.service.start();
    await tester.pump(const Duration(seconds: 4));
    expect(h.service.state, AlertState.countdown);
    expect(h.smsTo, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(h.service.state, AlertState.sent);
    expect(h.audio.calls, ['alarm', 'record']);
    expect(h.smsTo, ['1', '2']);
    expect(h.email.sentTo, ['a@example.com']);
    expect(h.protection.alerts, ['Emergency alert starting', 'Emergency alert sent']);
  });

  testWidgets('sends without a screen, after a longer countdown', (tester) async {
    final h = AlertHarness(visible: false);
    h.service.start();
    await tester.pump(const Duration(seconds: 9));
    expect(h.smsTo, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(h.smsTo, ['1', '2']);
  });

  testWidgets('cancelling sends nothing', (tester) async {
    final h = AlertHarness();
    h.service.start();
    await tester.pump(const Duration(seconds: 3));
    await h.service.dismiss();
    await tester.pump(const Duration(seconds: 20));
    expect(h.service.state, AlertState.idle);
    expect(h.smsTo, isEmpty);
    expect(h.audio.calls, isNot(contains('alarm')));
    expect(h.protection.cleared, 1);
  });

  testWidgets('a second shake does not restart or repeat the alert', (tester) async {
    final h = AlertHarness();
    var started = 0;
    h.service.onStarted = () => started++;
    h.service.start();
    await tester.pump(const Duration(seconds: 3));
    h.service.start();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    h.service.start();
    await tester.pump(const Duration(seconds: 20));
    expect(started, 1);
    expect(h.smsTo, ['1', '2']);
  });

  testWidgets('a failed SMS is reported and email is still sent', (tester) async {
    final h = AlertHarness(visible: false, smsWorks: false);
    h.service.start();
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(h.service.smsStatus(h.service.contacts.first), contains('Failed'));
    expect(h.email.sentTo, ['a@example.com']);
  });

  testWidgets('the alert screen opens and closes with the alert', (tester) async {
    final h = AlertHarness();
    final navigator = GlobalKey<NavigatorState>();
    final triggers = TriggerService(protection: h.protection);
    connectServices(h.protection, triggers, h.service, navigator);
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      routes: {
        '/': (_) => const Text('home'),
        '/alert': (_) => const Text('alert'),
      },
    ));

    triggers.onTrigger!();
    await tester.pumpAndSettle();
    expect(find.text('alert'), findsOneWidget);

    h.protection.onAlertAction!(); // "Cancel alert" on the notification
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.text('alert'), findsNothing);
    expect(h.smsTo, isEmpty);
  });
}
