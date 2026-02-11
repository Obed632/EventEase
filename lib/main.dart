import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'providers/settings_provider.dart';
import 'providers/event_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/user_provider.dart';
import 'models/event.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/add_event_screen.dart';
import 'screens/setting_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/reminders_screen.dart'; // Nouvel écran
import 'screens/calendar_screen.dart'; // Écran Calendrier
import 'screens/profile_screen.dart'; // Écran Profil


import 'services/notification_service.dart';
import 'services/alarm_service.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  await AlarmService().init(); // Initialisation des alarmes style réveil
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => EventProvider()..loadEvents()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
      ],
      child: const EventEaseApp(),
    ),
  );
}

// Configuration GoRouter déplacée hors du build pour éviter les redirections lors du changement de thème
final GoRouter _router = GoRouter(
  initialLocation: '/',
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      builder: (BuildContext context, GoRouterState state) => const LoginScreen(),
      routes: <RouteBase>[
        GoRoute(
          path: 'home',
          builder: (BuildContext context, GoRouterState state) => const HomeScreen(),
        ),
        GoRoute(
          path: 'add_event',
          builder: (BuildContext context, GoRouterState state) {
            final event = state.extra as Event?;
            return AddEventScreen(event: event);
          },
        ),
        GoRoute(
          path: 'settings',
          builder: (BuildContext context, GoRouterState state) => const SettingScreen(),
        ),
        GoRoute(
          path: 'signup',
          builder: (BuildContext context, GoRouterState state) => const SignupScreen(),
        ),
        GoRoute(
          path: 'reminders',
          builder: (BuildContext context, GoRouterState state) => const RemindersScreen(),
        ),
        GoRoute(
          path: 'calendar',
          builder: (BuildContext context, GoRouterState state) => const CalendarScreen(),
        ),
        GoRoute(
          path: 'profile',
          builder: (BuildContext context, GoRouterState state) => const ProfileScreen(),
        ),
      ],
    ),
  ],
);

class EventEaseApp extends StatelessWidget {
  const EventEaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);

    // Configurer le clic sur la notification
    NotificationService().onNotificationTap = (payload) {
      _router.push('/reminders');
    };

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'EventEase',
      locale: settingsProvider.locale,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fr', ''),
        Locale('en', ''),
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF7E57C2),
        brightness: Brightness.light,
        fontFamily: 'sans-serif',
        scaffoldBackgroundColor: const Color(0xFFF8F7FC),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF7E57C2),
        brightness: Brightness.dark,
        fontFamily: 'sans-serif',
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      themeMode: themeProvider.themeMode,
      routerConfig: _router,
    );
  }
}
