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

  void _loadNativeAd() {
    _nativeAd = NativeAd(
      adUnitId: AdsService.nativeAdUnitId,
      factoryId: 'listTile',
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() {
              _isLoaded = true;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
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
        height: 72,
        margin: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        child: AdWidget(ad: _nativeAd!),
      );
    }
    return const SizedBox.shrink();
  }
}
