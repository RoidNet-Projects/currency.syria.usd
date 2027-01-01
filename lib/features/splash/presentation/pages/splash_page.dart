import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/ads_service.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/config/app_config.dart';
import '../../../../l10n/app_localizations.dart';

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
      if (!mounted) return;
      setState(() {
        _loadProgress = 0.15;
        _statusText = 'Initializing services...';
      });

      // Initialize Firebase
      await Firebase.initializeApp().timeout(const Duration(seconds: 8));
      
      if (!mounted) return;
      setState(() {
        _loadProgress = 0.50;
        _statusText = 'Setting up background tasks...';
      });

      // Initialize local notification engine (no push server).
      // Plugin + timezone + channel are set up here; actual permission is
      // requested later via a soft-ask once the user reaches the home screen.
      await NotificationService.instance.init().timeout(const Duration(seconds: 8));

      final isAr = mounted && Localizations.localeOf(context).languageCode == 'ar';
      if (!mounted) return;
      setState(() {
        _loadProgress = 0.75;
        _statusText = isAr ? 'جاري تحديث أسعار العملات...' : 'Updating currency prices...';
      });

      // iOS App Tracking Transparency (ATT) — must be requested BEFORE ad init
      // and AFTER the app is fully active (Apple requirement).
      // No App Tracking Transparency prompt: this app requests
      // non-personalised ads only, so there is nothing to ask to track.

      // Request UMP consent (GDPR / EEA) BEFORE initializing any ad SDK.
      // No-op on HMS-only devices.
      await AdsService().requestConsent().timeout(const Duration(seconds: 12), onTimeout: () {});

      // Initialize Ads Service after consent is gathered.
      // Await so the SDK is ready and the native-ad pool starts pre-warming
      // BEFORE the home screen mounts its ad widgets. This eliminates the
      // race that caused ads to fail their first load and then sit in a long
      // backoff retry.
      await AdsService().init().timeout(const Duration(seconds: 10), onTimeout: () {});

      if (!mounted) return;
      setState(() {
        _loadProgress = 1.0;
        _statusText = isAr ? 'جاهز' : 'Ready';
      });
    } catch (e) {
      debugPrint('Initialization error: $e');
      if (!mounted) return;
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
      await _checkPrivacyAndNavigate();
    }
  }

  Future<void> _checkPrivacyAndNavigate() async {
    if (!mounted) return;
    
    final prefs = await SharedPreferences.getInstance();
    final accepted = prefs.getBool('privacy_accepted') ?? false;
    
    if (accepted) {
      if (mounted) {
        context.go(AppRoutes.home);
      }
    } else {
      if (mounted) {
        _showPrivacyDialog(prefs);
      }
    }
  }

  void _showPrivacyDialog(SharedPreferences prefs) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            title: Row(
              children: [
                const Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.privacyDialogTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.privacyDialogMessage,
                    style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  TextButton.icon(
                    onPressed: () async {
                      final url = Uri.parse(AppConfig.privacyPolicyUrl);
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url, mode: LaunchMode.externalApplication);
                      }
                    },
                    icon: const Icon(Icons.open_in_new, color: AppColors.primary, size: 16),
                    label: Text(
                      l10n.viewPrivacyPolicy,
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  // Never exit(0): iOS review reads a process exit after
                  // launch as a crash. Keep the dialog; user can read the
                  // policy or accept.
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text(l10n.privacyDialogMessage)),
                  );
                },
                child: Text(
                  l10n.privacyDialogDecline,
                  style: const TextStyle(color: Colors.white38),
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  await prefs.setBool('privacy_accepted', true);
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  if (mounted) {
                    context.go(AppRoutes.home);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black87,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                child: Text(
                  l10n.privacyDialogAccept,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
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
