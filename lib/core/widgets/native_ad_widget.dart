import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hw;
import '../services/ads_service.dart';
import '../services/iap_service.dart';
import '../theme/app_colors.dart';

class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({super.key});

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget> {
  NativeAd? _nativeAd;
  bool _isLoaded = false;
  bool _adsRemoved = false;
  bool _isHuawei = false;
  final IapService _iapService = IapService();

  @override
  void initState() {
    super.initState();
    _checkAdsAndLoad();
  }

  void _checkAdsAndLoad() async {
    final removed = await _iapService.isAdsRemoved();
    final huawei = await _iapService.isHuaweiDevice();
    if (!mounted) return;
    setState(() {
      _adsRemoved = removed;
      _isHuawei = huawei;
    });
    if (removed || huawei) return; // Huawei path renders in build().
    _loadNativeAd();
  }

  int _retryAttempts = 0;

  void _loadNativeAd() {
    _nativeAd = NativeAd(
      adUnitId: AdsService.nativeAdUnitId,
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        // Theme-aware background instead of a hardcoded color.
        mainBackgroundColor: AppColors.surface,
        cornerRadius: 12.0,
      ),
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() {
              _isLoaded = true;
              _retryAttempts = 0;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('NativeAd failed to load: $error');
          ad.dispose();
          _nativeAd = null;
          if (mounted) {
            setState(() {
              _isLoaded = false;
            });
            _retryAttempts++;
            final delaySeconds = _retryAttempts == 1
                ? 3
                : _retryAttempts == 2
                    ? 6
                    : _retryAttempts == 3
                        ? 12
                        : 15;
            Future.delayed(Duration(seconds: delaySeconds), () {
              if (mounted) {
                _loadNativeAd();
              }
            });
          }
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_adsRemoved) return const SizedBox.shrink();

    if (_isHuawei) {
      // On HMS devices, fall back to a Huawei banner (Petal Ads) in place of
      // native to keep revenue flowing inside the lists.
      return Container(
        height: 100,
        margin: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        child: hw.BannerView(
          adSlotId: AdsService.hwBannerSlotId,
          size: hw.BannerAdSize.s320x100,
          backgroundColor: Colors.transparent,
          refreshDuration: const Duration(seconds: 60),
        ),
      );
    }

    if (_isLoaded && _nativeAd != null) {
      return Container(
        height: 100,
        margin: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        child: AdWidget(ad: _nativeAd!),
      );
    }
    return const SizedBox.shrink();
  }
}
