import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:health/providers/auth_provider.dart';
import 'package:health/providers/health_provider.dart';
import 'package:health/providers/user_provider.dart';
import 'package:health/providers/reports_provider.dart';
import 'package:health/providers/emergency_provider.dart';
import 'package:health/providers/notifications_provider.dart';
import 'package:health/providers/ai_insights_provider.dart';
import 'package:health/providers/settings_provider.dart';

import 'package:health/screens/auth/login_screen.dart';
import 'package:health/screens/dashboard_screen.dart';
import 'package:health/screens/profile_setup_screen.dart';
import 'firebase_options.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => HealthProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => ReportsProvider()),
        ChangeNotifierProvider(create: (_) => EmergencyProvider()),
        ChangeNotifierProvider(create: (_) => NotificationsProvider()),
        ChangeNotifierProxyProvider3<HealthProvider, UserProvider, NotificationsProvider, AIInsightsProvider>(
          create: (context) => AIInsightsProvider(
            context.read<HealthProvider>(),
            context.read<UserProvider>(),
            context.read<NotificationsProvider>(),
          ),
          update: (context, health, user, notifications, previous) => previous ?? AIInsightsProvider(health, user, notifications),
        ),
        ChangeNotifierProxyProvider4<AuthProvider, HealthProvider, UserProvider, NotificationsProvider, SettingsProvider>(
          create: (context) => SettingsProvider(
            context.read<AuthProvider>(),
            context.read<HealthProvider>(),
            context.read<UserProvider>(),
            context.read<NotificationsProvider>(),
          ),
          update: (context, auth, health, user, notifications, previous) => previous ?? SettingsProvider(auth, health, user, notifications),
        ),
      ],
      child: MaterialApp(
        title: 'Health App',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          fontFamily: 'Roboto',
        ),
        debugShowCheckedModeBanner: false,
        home: const AuthWrapper(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/dashboard': (context) => const DashboardScreen(),
        },
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _checkingProfile = true;

  @override
  void initState() {
    super.initState();
    _checkUserProfile();
  }

  Future<void> _checkUserProfile() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    if (authProvider.user != null) {
      // Load user profile
      await userProvider.loadUserProfile(authProvider.user!.uid);

      // Check if profile is complete
      if (!userProvider.isProfileComplete) {
        // Profile incomplete, redirect to onboarding
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
          );
          return;
        }
      }
    }

    if (mounted) {
      setState(() {
        _checkingProfile = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (authProvider.isLoading || _checkingProfile) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (authProvider.user != null) {
      return const DashboardScreen();
    } else {
      return const LoginScreen();
    }
  }
}
