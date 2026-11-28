import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers/auth_provider.dart';
import 'screens/login_screen.dart';
import 'screens/task_dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gig Task Manager',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    const primarySage = Color(0xFF4F6D58);
    const ivoryBg = Color(0xFFF8F4EC);

    return authState.when(
      loading: () => const Scaffold(
        backgroundColor: ivoryBg,
        body: Center(
          child: CircularProgressIndicator(color: primarySage),
        ),
      ),
      error: (_, __) => const LoginScreen(),
      data: (user) =>
      user != null ? const TaskDashboardScreen() : const LoginScreen(),
    );
  }
}
ThemeData buildAppTheme() {
  const primarySage = Color(0xFF4F6D58);
  const accentSand = Color(0xFFB87A56);
  const ivoryBg = Color(0xFFF8F4EC);
  const cardCream = Color(0xFFFFFDF9);
  const inkDark = Color(0xFF1E2B26);

  final colorScheme = ColorScheme.fromSeed(
    seedColor: primarySage,
    primary: primarySage,
    onPrimary: Colors.white,
    secondary: accentSand,
    onSecondary: Colors.white,
    surface: cardCream,
    onSurface: inkDark,
    background: ivoryBg,
    onBackground: inkDark,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: ivoryBg,
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: primarySage,
      foregroundColor: Colors.white,
    ),
    cardTheme: CardTheme(
      color: cardCream,
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
  );
}