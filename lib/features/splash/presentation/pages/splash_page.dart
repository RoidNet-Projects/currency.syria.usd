import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/ads_service.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/theme/app_colors.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  double _loadProgress = 0.0;
  String _statusText = 'Loading...';

  @override
  void initState() {
    super.initState();
    _startInitialization();
  }

  Future<void> _startInitialization() async {
    final startTime = DateTime.now();

    try {
      setState(() {
        _loadProgress = 0.15;
        _statusText = 'Initializing services...';
      });

      // Initialize Firebase
      await Firebase.initializeApp();
      
      setState(() {
        _loadProgress = 0.50;
        _statusText = 'Setting up background tasks...';
      });

      // Initialize local notification engine (no push server).
      // Plugin + timezone + channel are set up here; actual permission is
      // requested later via a soft-ask once the user reaches the home screen.
      await NotificationService.instance.init();

      final isAr = mounted && Localizations.localeOf(context).languageCode == 'ar';
      setState(() {
        _loadProgress = 0.75;
        _statusText = isAr ? 'جاري تحديث أسعار العملات...' : 'Updating currency prices...';
      });

      // iOS App Tracking Transparency (ATT) — must be requested BEFORE ad init
      // and AFTER the app is fully active (Apple requirement).
      if (Platform.isIOS) {
        try {
          // Wait for the app to be active before prompting.
          await Future.delayed(const Duration(milliseconds: 1200));
          await AppTrackingTransparency.requestTrackingAuthorization();
        } catch (e) {
          // ATT not available (e.g. iOS < 14).
          debugPrint('ATT request failed: $e');
        }
      }

      // Request UMP consent (GDPR / EEA) BEFORE initializing any ad SDK.
      // No-op on HMS-only devices.
      await AdsService().requestConsent();

      // Initialize Ads Service after consent is gathered.
      // Await so the SDK is ready and the native-ad pool starts pre-warming
      // BEFORE the home screen mounts its ad widgets. This eliminates the
      // race that caused ads to fail their first load and then sit in a long
      // backoff retry.
      await AdsService().init();

      setState(() {
        _loadProgress = 1.0;
        _statusText = isAr ? 'جاهز' : 'Ready';
      });
    } catch (e) {
      debugPrint('Initialization error: $e');
      setState(() {
        _statusText = 'Starting...';
      });
    }

    // Ensure splash screen is visible for at least 1.8 seconds for premium feel
    final elapsed = DateTime.now().difference(startTime);
    final remaining = const Duration(milliseconds: 1800) - elapsed;
    if (remaining > Duration.zero) {
      await Future.delayed(remaining);
    }

    if (mounted) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo container with gold-themed glow and animation
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(70),
                child: Image.asset(
                  'assets/icons/icon.webp',
                  fit: BoxFit.cover,
                ),
              ),
            )
                .animate(onPlay: (controller) => controller.repeat(reverse: true))
                .scale(
                  begin: const Offset(0.95, 0.95),
                  end: const Offset(1.05, 1.05),
                  duration: 1500.ms,
                  curve: Curves.easeInOut,
                ),
            const SizedBox(height: 32),
            // App Name
            Text(
              'الليرة السورية مقابل الدولار',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
            )
                .animate()
                .fadeIn(duration: 800.ms)
                .slideY(begin: 0.2, end: 0, duration: 800.ms, curve: Curves.easeOutQuad),
            const SizedBox(height: 8),
            Text(
              'Syrian Pound Prices',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.5,
                  ),
            )
                .animate()
                .fadeIn(delay: 200.ms, duration: 800.ms),
            const SizedBox(height: 48),
            // Progress loading indicator
            SizedBox(
              width: 180,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _loadProgress,
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                      minHeight: 4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _statusText,
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .fadeIn(delay: 400.ms, duration: 600.ms),
          ],
        ),
      ),
    );
  }
}
