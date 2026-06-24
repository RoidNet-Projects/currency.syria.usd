import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/iap_service.dart';
import '../../../../l10n/app_localizations.dart';

class PremiumPage extends StatefulWidget {
  const PremiumPage({super.key});

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  final IapService _iapService = IapService();
  bool _isHuawei = false;

  @override
  void initState() {
    super.initState();
    _iapService.init();
    _checkHuawei();
  }

  void _checkHuawei() async {
    final res = await _iapService.isHuaweiDevice();
    if (mounted) {
      setState(() {
        _isHuawei = res;
      });
    }
  }

  void _showSubscriptionPicker(BuildContext context, AppLocalizations loc) {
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
            Text(loc.chooseSubscription, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.calendar_month, color: AppColors.primary),
              title: Text(loc.monthly, style: const TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _iapService.buyProduct(IapService.removeAdsMonthly);
              },
            ),
            ListTile(
              leading: const Icon(Icons.calendar_today, color: AppColors.primary),
              title: Text(loc.yearly, style: const TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _iapService.buyProduct(IapService.removeAdsYearly);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _iapService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.premium),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.star, size: 80, color: Colors.amber),
            const SizedBox(height: 24),
            Text(
              loc.premium,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _isHuawei ? 'This feature is not supported on Huawei devices.' : loc.premiumDesc,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 48),
            if (!_isHuawei) ...[
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => _showSubscriptionPicker(context, loc),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black87,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    loc.removeAds,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  _iapService.restorePurchases();
                },
                child: Text(loc.restorePurchases),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
