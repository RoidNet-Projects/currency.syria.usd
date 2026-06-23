import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/config/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/services/background_service.dart';
import 'l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/providers/locale_provider.dart';
import 'features/home/data/cache_repository.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/services/ads_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  await Hive.initFlutter();
  
  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize CacheRepository
  await CacheRepository().init();
  
  // Initialize Background Tasks
  await BackgroundService.init();

  // Initialize Ads
  await AdsService().init();

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Syrian Pound',
      theme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark, // Enforce dark theme
      routerConfig: AppRoutes.router,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('ar'),
      ],
      locale: ref.watch(localeProvider) ?? const Locale('en'), 
    );
  }
}
