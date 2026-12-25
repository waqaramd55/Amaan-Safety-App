import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/alert_triggered_screen.dart';
import 'services/alert_service.dart';
import 'services/protection_service.dart';
import 'services/trigger_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  final protection = ProtectionService()..listen();
  final triggers = TriggerService(protection: protection);
  final alerts = AlertService(protection: protection);
  connectServices(protection, triggers, alerts, navigatorKey);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: triggers),
        ChangeNotifierProvider.value(value: alerts),
      ],
      child: const AmaanApp(),
    ),
  );
}

/// Links the triggers, the alert and the notification buttons together.
void connectServices(
  ProtectionService protection,
  TriggerService triggers,
  AlertService alerts,
  GlobalKey<NavigatorState> navigator,
) {
  triggers.onTrigger = alerts.start;
  protection.onAlertAction = alerts.dismiss;
  protection.onTurnedOff = triggers.turnOff;
  alerts.onStarted = () => navigator.currentState?.pushNamed('/alert');
  alerts.onSending = triggers.pauseSpeech;
  alerts.onEnded = () {
    navigator.currentState?.popUntil((route) => route.settings.name != '/alert');
    triggers.resumeSpeech();
  };
}

class AmaanApp extends StatelessWidget {
  const AmaanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Amaan',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AmaanTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/setup': (context) => const SetupScreen(),
        '/home': (context) => const HomeScreen(),
        '/alert': (context) => const AlertTriggeredScreen(),
      },
    );
  }
}
