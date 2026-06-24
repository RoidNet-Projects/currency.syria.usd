import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../services/ads_service.dart';
import '../services/iap_service.dart';

class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({super.key});

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget> {
  NativeAd? _nativeAd;
  bool _isLoaded = false;
  bool _adsRemoved = false;
  final IapService _iapService = IapService();

  @override
  void initState() {
    super.initState();
    _checkAdsAndLoad();
  }

  void _checkAdsAndLoad() async {
    final removed = await _iapService.isAdsRemoved();
    if (removed) {
      if (mounted) {
        setState(() {
          _adsRemoved = true;
        });
      }
      return;
    }

    final isHuawei = await _iapService.isHuaweiDevice();
    if (isHuawei) {
      // Petal Ads native ads or banner falls back here.
      return;
    }

    _loadNativeAd();
  }

  int _retryAttempts = 0;

  void _loadNativeAd() {
    _nativeAd = NativeAd(
      adUnitId: AdsService.nativeAdUnitId,
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: const Color(0xFF1E1E1E),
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
