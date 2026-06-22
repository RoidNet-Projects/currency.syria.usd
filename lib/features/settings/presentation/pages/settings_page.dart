import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  String _version = '';
  bool _backgroundAlerts = false;

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  Future<void> _loadInfo() async {
    final info = await PackageInfo.fromPlatform();
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _version = 'Version ${info.version} (Build ${info.buildNumber})';
      _backgroundAlerts = prefs.getBool('background_alerts_enabled') ?? false;
    });
  }

  Future<void> _toggleBackgroundAlerts(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('background_alerts_enabled', value);
    setState(() {
      _backgroundAlerts = value;
    });
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _rateApp() async {
    final InAppReview inAppReview = InAppReview.instance;
    if (await inAppReview.isAvailable()) {
      inAppReview.requestReview();
    } else {
      inAppReview.openStoreListing(appStoreId: 'YOUR_APP_STORE_ID');
    }
  }

  void _shareApp(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    final loc = AppLocalizations.of(context)!;
    SharePlus.instance.share(
      ShareParams(
        text: loc.shareText,
        subject: loc.shareSubject,
        sharePositionOrigin: box!.paintBounds,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.settings),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: Text(loc.backgroundAlerts),
            subtitle: Text(loc.backgroundAlertsDesc),
            value: _backgroundAlerts,
            onChanged: _toggleBackgroundAlerts,
            activeThumbColor: AppColors.primary,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(loc.language),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // TODO: Implement language switch dialog
            },
          ),
          ListTile(
            leading: const Icon(Icons.star),
            title: Text(loc.rateApp),
            trailing: const Icon(Icons.chevron_right),
            onTap: _rateApp,
          ),
          ListTile(
            leading: const Icon(Icons.feedback),
            title: Text(loc.feedback),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // TODO: Implement feedback dialog to Firestore
            },
          ),
          Builder(
            builder: (context) {
              return ListTile(
                leading: const Icon(Icons.share),
                title: Text(loc.shareApp),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _shareApp(context),
              );
            }
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.privacy_tip),
            title: Text(loc.privacyPolicy),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _launchUrl(AppConfig.privacyPolicyUrl),
          ),
          ListTile(
            leading: const Icon(Icons.description),
            title: Text(loc.termsOfUse),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _launchUrl(AppConfig.termsOfUseUrl),
          ),
          const SizedBox(height: 32),
          Center(
            child: Text(
              loc.developedBy,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: InkWell(
              onTap: () => _launchUrl(AppConfig.roidnetUrl),
              child: Text(
                'www.roidnet.com',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              _version,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
