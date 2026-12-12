import 'package:flutter/material.dart';
import 'theme/vuza_theme.dart';
import 'services/storage_service.dart';
import 'screens/onboarding_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  final onboarded = await storage.isOnboarded();
  runApp(VuzaApp(showOnboarding: !onboarded));
}

class VuzaApp extends StatelessWidget {
  final bool showOnboarding;
  const VuzaApp({super.key, required this.showOnboarding});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VUZA AI',
      debugShowCheckedModeBanner: false,
      theme: VuzaTheme.themeData,
      home: showOnboarding ? const OnboardingScreen() : const HomeScreen(),
    );
  }
}
