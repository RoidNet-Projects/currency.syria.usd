import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import 'dart:io';
import 'package:in_app_review/in_app_review.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/iap_service.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _shareApp(BuildContext context, AppLocalizations l10n) async {
    final box = context.findRenderObject() as RenderBox?;
    final String storeLink = 'https://play.google.com/store/apps/details?id=${AppConfig.packageName}';
    final String text = '${l10n.shareText} $storeLink';

    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: l10n.shareSubject,
        sharePositionOrigin: box != null ? box.localToGlobal(Offset.zero) & box.size : null,
      ),
    );
  }

  Future<void> _rateApp() async {
    try {
      final inAppReview = InAppReview.instance;
      // Use openStoreListing directly to guarantee the rating page opens
      await inAppReview.openStoreListing(
        appStoreId: '6785046048', // Real iOS App Store ID
      );
    } catch (_) {
      // Fallback
      final String storeLink = Platform.isIOS
          ? 'https://apps.apple.com/us/app/syrian-lira-to-usd-exchange/id6785046048'
          : 'https://play.google.com/store/apps/details?id=${AppConfig.packageName}';
      await _launchUrl(storeLink);
    }
  }

  void _showRatingDialog(BuildContext context, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l10n.rateApp, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(l10n.rateAppQuestion, style: const TextStyle(color: Colors.white70)),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _showFeedbackDialog(context, l10n);
                },
                child: Text(l10n.rateAppNo, style: const TextStyle(color: Colors.white54)),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _rateApp();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(l10n.rateAppYes, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showFeedbackDialog(BuildContext context, AppLocalizations l10n) {
    final textCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l10n.feedbackTitle, style: const TextStyle(color: Colors.white)),
        content: TextField(
          controller: textCtrl,
          maxLines: 5,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: l10n.feedbackHint,
            hintStyle: const TextStyle(color: Colors.white30),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel, style: const TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () async {
              final message = textCtrl.text.trim();
              if (message.isEmpty) return;
              
              Navigator.pop(dialogContext);
              
              try {
                // Submit to Firestore
                await FirebaseFirestore.instance.collection(AppConfig.feedbackCollection).add({
                  'message': message,
                  'timestamp': FieldValue.serverTimestamp(),
                  'platform': Platform.isAndroid ? 'Android' : 'iOS',
                });
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.feedbackSuccess)),
                  );
                }
              } catch (_) {
                // Fallback: Mail Client
                final emailUri = Uri(
                  scheme: 'mailto',
                  path: AppConfig.supportEmail,
                  queryParameters: {'subject': 'App Feedback', 'body': message},
                );
                if (await canLaunchUrl(emailUri)) {
                  await launchUrl(emailUri);
                } else {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.feedbackError)),
                    );
                  }
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text(l10n.submit, style: const TextStyle(color: Colors.black87)),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final notifier = ref.read(localeProvider.notifier);
    final currentLocale = ref.read(localeProvider);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.surfaceHighlight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.language, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            _LanguageOption(
              label: l10n.system,
              isSelected: currentLocale == null,
              onTap: () {
                notifier.setLocale(null);
                Navigator.pop(context);
              },
            ),
            _LanguageOption(
              label: 'English',
              isSelected: currentLocale?.languageCode == 'en',
              onTap: () {
                notifier.setLocale(const Locale('en'));
                Navigator.pop(context);
              },
            ),
            _LanguageOption(
              label: 'العربية',
              isSelected: currentLocale?.languageCode == 'ar',
              onTap: () {
                notifier.setLocale(const Locale('ar'));
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final currentLocale = ref.watch(localeProvider);

    String languageDisplay;
    if (currentLocale == null) {
      languageDisplay = l10n.system;
    } else if (currentLocale.languageCode == 'ar') {
      languageDisplay = 'العربية';
    } else {
      languageDisplay = 'English';
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.settings),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        children: [
          FutureBuilder<bool>(
            future: IapService().isHuaweiDevice(),
            builder: (context, snapshot) {
              if (snapshot.data == true) {
                return const SizedBox.shrink();
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PremiumCard(l10n: l10n),
                  const SizedBox(height: 24),
                ],
              );
            },
          ),
          _SectionHeader(title: l10n.general),
          const _NotificationsSection(),
          _SettingsTile(
            icon: Icons.language_outlined,
            title: l10n.language,
            trailing: Text(
              languageDisplay,
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
            ),
            onTap: () => _showLanguagePicker(context, ref, l10n),
          ),
          _SettingsTile(
            icon: Icons.star_outline,
            title: l10n.rateApp,
            onTap: () => _showRatingDialog(context, l10n),
          ),
          _SettingsTile(
            icon: Icons.feedback_outlined,
            title: l10n.feedback,
            onTap: () => _showFeedbackDialog(context, l10n),
          ),
          _SettingsTile(
            icon: Icons.chat_bubble_outline,
            title: l10n.contactDeveloper,
            onTap: () => _launchUrl(AppConfig.whatsappUrl),
          ),
          _SettingsTile(
            icon: Icons.share_outlined,
            title: l10n.shareApp,
            onTap: () => _shareApp(context, l10n),
          ),
          _SettingsTile(
            icon: Icons.apps_outlined,
            title: l10n.ourApps,
            onTap: () => _launchUrl(AppConfig.appsUrl),
          ),
          
          const SizedBox(height: 24),
          _SectionHeader(title: l10n.about),
          _SettingsTile(
            icon: Icons.privacy_tip_outlined,
            title: l10n.privacyPolicy,
            onTap: () => _launchUrl(AppConfig.privacyPolicyUrl),
          ),
          _SettingsTile(
            icon: Icons.description_outlined,
            title: l10n.termsOfUse,
            onTap: () => _launchUrl(AppConfig.termsOfUseUrl),
          ),
          
          const SizedBox(height: 40),
          Center(
            child: Column(
              children: [
                Text(l10n.developedBy, style: const TextStyle(color: Colors.white54)),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => _launchUrl(AppConfig.roidnetUrl),
                  child: const Text("www.roidnet.com", style: TextStyle(color: AppColors.primary, decoration: TextDecoration.underline)),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => _launchUrl(AppConfig.whatsappUrl),
                  icon: const Icon(Icons.chat, color: Colors.white, size: 16),
                  label: Text(
                    l10n.whatsappContact,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _VersionInfoWidget(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _NotificationsSection extends StatefulWidget {
  const _NotificationsSection();

  @override
  State<_NotificationsSection> createState() => _NotificationsSectionState();
}

class _NotificationsSectionState extends State<_NotificationsSection> {
  bool? _enabled; // null = still loading from prefs
  int _frequency = 1;
  int _time1 = 720; // minutes since midnight (12:00)
  int _time2 = 1140; // minutes since midnight (19:00)

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final svc = NotificationService.instance;
    final results = await Future.wait([
      svc.isEnabled(),
      svc.getFrequency(),
      svc.getTime1(),
      svc.getTime2(),
    ]);
    if (mounted) {
      setState(() {
        _enabled = results[0] as bool;
        _frequency = results[1] as int;
        _time1 = results[2] as int;
        _time2 = results[3] as int;
      });
    }
  }

  Future<void> _onToggle(bool val) async {
    final l = AppLocalizations.of(context)!;
    
    // التحديث البصري الفوري لتجنب ارتداد الزر (Optimistic UI update)
    setState(() => _enabled = val);
    
    if (val) {
      final ok = await NotificationService.instance.enableFromUser(l, _frequency);
      if (!mounted) return;
      if (!ok) {
        // التراجع في حال رفض الصلاحية
        setState(() => _enabled = false);
      }
      _toast(ok ? l.notifGrantedMsg : l.notifDeniedMsg);
    } else {
      await NotificationService.instance.disable();
    }
  }

  Future<void> _setFrequency(int f) async {
    final l = AppLocalizations.of(context)!;
    setState(() => _frequency = f);
    await NotificationService.instance.setFrequency(f, l);
  }

  Future<void> _setTime(int slot, int minutes) async {
    final l = AppLocalizations.of(context)!;
    setState(() {
      if (slot == 1) {
        _time1 = minutes;
      } else {
        _time2 = minutes;
      }
    });
    await NotificationService.instance.setTime(slot, minutes, l);
  }

  Future<void> _sendTest() async {
    final l = AppLocalizations.of(context)!;
    await NotificationService.instance.showTestNotification(l);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final enabled = _enabled ?? false;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            secondary: const Icon(Icons.notifications_active_outlined, color: Colors.white70),
            title: Text(l.notifications, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
            subtitle: Text(l.notificationsDesc, style: const TextStyle(color: Colors.white38, fontSize: 12)),
            value: enabled,
            activeThumbColor: AppColors.primary,
            activeTrackColor: AppColors.primary.withValues(alpha: 0.5),
            onChanged: _onToggle,
          ),
          if (enabled) ...[
            const Divider(height: 1, color: Colors.white10, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: Row(
                children: [
                  Text(l.notifFrequency, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const Spacer(),
                  _SegmentedChoice(
                    label: l.freqOnce,
                    selected: _frequency == 1,
                    onTap: () => _setFrequency(1),
                  ),
                  const SizedBox(width: 8),
                  _SegmentedChoice(
                    label: l.freqTwice,
                    selected: _frequency == 2,
                    onTap: () => _setFrequency(2),
                  ),
                ],
              ),
            ),
            _TimePickerTile(
              label: _frequency == 2 ? l.notifTimeFirst : l.notifTime,
              time: _time1,
              onChanged: (m) => _setTime(1, m),
            ),
            if (_frequency == 2)
              _TimePickerTile(
                label: l.notifTimeSecond,
                time: _time2,
                onChanged: (m) => _setTime(2, m),
              ),
            const Divider(height: 1, color: Colors.white10, indent: 16, endIndent: 16),
            _TestButton(onTap: () => _sendTest()),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

class _TestButton extends StatelessWidget {
  final VoidCallback onTap;
  const _TestButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.bolt_outlined, color: AppColors.primary, size: 20),
            const SizedBox(width: 12),
            Text(l.notifTest,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
            const Spacer(),
            const Icon(Icons.chevron_right, color: Colors.white24, size: 18),
          ],
        ),
      ),
    );
  }
}

class _TimePickerTile extends StatelessWidget {
  final String label;
  final int time; // minutes since midnight
  final ValueChanged<int> onChanged;
  const _TimePickerTile({required this.label, required this.time, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final td = TimeOfDay(hour: time ~/ 60, minute: time % 60);
    final formatted = MaterialLocalizations.of(context).formatTimeOfDay(td);
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: td,
          helpText: label,
        );
        if (picked != null) {
          onChanged(picked.hour * 60 + picked.minute);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.access_time, color: Colors.white70, size: 20),
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const Spacer(),
            Text(formatted,
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: Colors.white24, size: 18),
          ],
        ),
      ),
    );
  }
}

class _SegmentedChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SegmentedChoice({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? AppColors.primary : Colors.white24),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.primary : Colors.white60,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _LanguageOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        label,
        style: TextStyle(
          color: isSelected ? AppColors.primary : Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle, color: AppColors.primary, size: 22)
          : null,
      onTap: onTap,
    );
  }
}

class _PremiumCard extends StatelessWidget {
  final AppLocalizations l10n;
  const _PremiumCard({required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        children: [
          const Icon(Icons.star, color: Colors.black87, size: 40),
          const SizedBox(height: 12),
          Text(l10n.premium, style: const TextStyle(color: Colors.black87, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(l10n.premiumDesc, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w500)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              context.push(AppRoutes.premium);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.black87, foregroundColor: Colors.white),
            child: Text(l10n.upgrade),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12, start: 16),
      child: Text(title.toUpperCase(), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 12)),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({required this.icon, required this.title, this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        leading: Icon(icon, color: Colors.white70),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
        trailing: trailing ?? const Icon(Icons.chevron_right, color: Colors.white24, size: 20),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}

class _VersionInfoWidget extends StatelessWidget {
  const _VersionInfoWidget();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final appVersion = snapshot.data?.version ?? "1.0.0";
        final build = snapshot.data?.buildNumber ?? "1";
        return Center(
          child: Text(
            '${l10n.version} $appVersion ($build)',
            style: const TextStyle(color: Colors.white24, fontSize: 12),
          ),
        );
      },
    );
  }
}
