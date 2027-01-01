import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/config/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/providers/locale_provider.dart';
import 'features/home/data/cache_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Startup storage must never crash launch (Apple 1.0.1 crash report):
  // a corrupt/unavailable Hive box degrades to no cache, app still opens.
  try {
    await Hive.initFlutter().timeout(const Duration(seconds: 8));
    await CacheRepository().init().timeout(const Duration(seconds: 8));
  } catch (_) {}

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
      locale: ref.watch(localeProvider), 
    );
  }
}
