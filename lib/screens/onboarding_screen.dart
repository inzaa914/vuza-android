import 'package:flutter/material.dart';
import '../theme/vuza_theme.dart';
import '../widgets/vuza_orb.dart';
import '../services/storage_service.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: VuzaTheme.bgLight,
      body: Stack(
        children: [
          // Soft periwinkle-lavender radial glow matching reference screen 1
          Positioned(
            top: -size.width * 0.15,
            left: -size.width * 0.2,
            right: -size.width * 0.1,
            child: Container(
              height: size.height * 0.62,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.2, -0.1),
                  radius: 0.9,
                  colors: [
                    VuzaTheme.orbSoftLavender.withOpacity(0.75),
                    VuzaTheme.bgLight.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                children: [
                  const Spacer(flex: 1),
                  Center(
                    child: VuzaOrb(
                      size: size.width * 0.72,
                      isAnimating: true,
                    ),
                  ),
                  const Spacer(flex: 2),
                  const Text(
                    'VUZA AI',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: VuzaTheme.textPrimary,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Create faceless AI videos with free voiceover, Hormozi captions & Pinterest video scraping at \$0 cost.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        color: VuzaTheme.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VuzaTheme.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 6,
                        shadowColor: VuzaTheme.primaryBlue.withOpacity(0.35),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        await StorageService().setOnboarded();
                        if (context.mounted) {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => const HomeScreen()),
                          );
                        }
                      },
                      child: const Text(
                        'Get Started',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
