import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hw;
import '../services/ads_service.dart';
import '../services/iap_service.dart';

/// Adaptive anchored banner above the bottom area. Collapses to nothing
/// while loading / no-fill / Pro. One load, at most one spaced retry —
/// the old widget retried 5x and reset the counter on every resume
/// (AdMob banner: 22,405 requests / 748 impressions in 7 days).
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});
  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  AdSize? _adSize;
  bool _loaded = false;
  bool _loading = false;
  bool _attempted = false;
  bool _retried = false;
  bool? _isHuawei;
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    IapService().adsRemovedNotifier.addListener(_onRemovedChanged);
    AdsService().isHuaweiPath().then((v) {
      if (mounted) setState(() => _isHuawei = v);
    });
  }

  void _onRemovedChanged() {
    if (IapService().adsRemovedCached) {
      _retryTimer?.cancel();
      _bannerAd?.dispose();
      _bannerAd = null;
      if (mounted) setState(() => _loaded = false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_attempted) {
      _attempted = true;
      _load();
    }
  }

  @override
  void dispose() {
    IapService().adsRemovedNotifier.removeListener(_onRemovedChanged);
    _retryTimer?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading || _loaded || IapService().adsRemovedCached) return;
    final width = MediaQuery.of(context).size.width.truncate();
    final size =
        await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
    if (!mounted || size == null) return;
    _loading = true;
    _adSize = size;
    debugPrint('ADS_LOAD_START format=banner size=${size.width}x${size.height}');
    _bannerAd = BannerAd(
      adUnitId: AdsService.bannerAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      size: size,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _loading = false;
          debugPrint('ADS_LOADED format=banner');
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          _loading = false;
          ad.dispose();
          _bannerAd = null;
          debugPrint('ADS_FAILED format=banner code=${error.code}');
          if (mounted) setState(() => _loaded = false);
          // Single spaced retry, never a loop, never reset on resume.
          if (!_retried && !IapService().adsRemovedCached) {
            _retried = true;
            _retryTimer = Timer(const Duration(seconds: 60), () {
              if (mounted) _load();
            });
          }
        },
      ),
    )..load();
  }

  @override
  Widget build(BuildContext context) {
    if (IapService().adsRemovedCached) return const SizedBox.shrink();
    if (_isHuawei == true) {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: hw.BannerView(
          adSlotId: AdsService.hwBannerSlotId,
          size: hw.BannerAdSize.s320x50,
          backgroundColor: Colors.transparent,
          refreshDuration: const Duration(seconds: 60),
        ),
      );
    }
    if (_loaded && _bannerAd != null && _adSize != null) {
      return SafeArea(
        top: false,
        child: SizedBox(
          width: _adSize!.width.toDouble(),
          height: _adSize!.height.toDouble(),
          child: AdWidget(ad: _bannerAd!),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
