import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hw;
import '../services/ads_service.dart';
import '../services/iap_service.dart';
import '../theme/app_colors.dart';

/// A native ad slot.
///
/// This widget loads its own NativeAd and is kept alive by AutomaticKeepAliveClientMixin.
/// This prevents AdMob from rejecting multiple concurrent ad requests (which happens
/// when preloading a large pool at app startup) and fixes the issue where native ads
/// never appear.
class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({super.key});

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  
  NativeAd? _ad;
  bool _isLoaded = false;
  bool _adsRemoved = false;
  bool _isHuawei = false;

  int _retryAttempts = 0;
  final IapService _iapService = IapService();

  @override
  void initState() {
    super.initState();
    _checkStateAndLoad();
  }

  Future<void> _checkStateAndLoad() async {
    final adsService = AdsService();
    if (adsService.isInitialized) {
      if (!mounted) return;
      setState(() {
        _adsRemoved = adsService.adsRemoved;
        _isHuawei = adsService.isHuawei;
      });
      if (_adsRemoved || _isHuawei) return;
      _loadNativeAd();
    } else {
      final removed = await _iapService.isAdsRemoved();
      final huawei = await _iapService.isHuaweiDevice();
      if (!mounted) return;
      setState(() {
        _adsRemoved = removed;
        _isHuawei = huawei;
      });
      if (removed || huawei) return;
      _loadNativeAd();
    }
  }

  void _loadNativeAd() {
    _ad = NativeAd(
      adUnitId: AdsService.nativeAdUnitId,
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: AppColors.surface,
        cornerRadius: 12.0,
      ),
      request: const AdRequest(nonPersonalizedAds: true),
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
          debugPrint('NativeAdWidget failed to load: $error');
          ad.dispose();
          _ad = null;
          if (mounted) {
            setState(() {
              _isLoaded = false;
            });
            _retryAttempts++;
            if (_retryAttempts > 5) return;
            final delaySeconds = [4, 8, 16, 32, 64][_retryAttempts - 1];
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
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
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

    if (_isLoaded && _ad != null) {
      return Container(
        width: double.infinity,
        height: 90,
        margin: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        child: AdWidget(ad: _ad!),
      );
    }
    // No ad available right now — collapse the slot to nothing.
    return const SizedBox.shrink();
  }
}
