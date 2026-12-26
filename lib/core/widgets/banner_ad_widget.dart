import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hw;
import '../services/ads_service.dart';
import '../services/iap_service.dart';

/// A resilient banner ad widget.
///
/// Improvements over previous version (ported from phonewallpaper pattern):
///  - [WidgetsBindingObserver]: reloads banner when app returns to foreground.
///  - [_logAdSource]: logs which ad network / adapter served the ad.
///  - Retry capped at 5 attempts with exponential back-off.
///  - Properly disposes old banner before creating a new one.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget>
    with WidgetsBindingObserver {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _adsRemoved = false;
  bool _isHuawei = false;

  int _retryAttempts = 0;
  static const int _maxRetries = 5;
  Timer? _retryTimer;

  final IapService _iapService = IapService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStateAndLoad();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _retryTimer?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Reload banner when app comes back to foreground and no ad is visible.
    if (state == AppLifecycleState.resumed && !_isLoaded && !_adsRemoved && !_isHuawei) {
      debugPrint('BannerAdWidget: App resumed, reloading banner...');
      _retryAttempts = 0;
      _retryTimer?.cancel();
      _loadBannerAd();
    }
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
      _loadBannerAd();
    } else {
      final removed = await _iapService.isAdsRemoved();
      final huawei = await _iapService.isHuaweiDevice();
      if (!mounted) return;
      setState(() {
        _adsRemoved = removed;
        _isHuawei = huawei;
      });
      if (removed || huawei) return;
      _loadBannerAd();
    }
  }

  void _loadBannerAd() {
    if (_retryAttempts > _maxRetries) return;

    // Dispose old banner before creating a new one.
    _bannerAd?.dispose();
    _bannerAd = null;

    debugPrint('BannerAdWidget: Loading banner (attempt $_retryAttempts)...');

    _bannerAd = BannerAd(
      adUnitId: AdsService.bannerAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() {
              _isLoaded = true;
              _retryAttempts = 0;
            });
            _logAdSource(ad);
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('BannerAdWidget: Failed to load: $error');
          ad.dispose();
          _bannerAd = null;
          if (!mounted) return;
          setState(() => _isLoaded = false);
          _scheduleRetry();
        },
      ),
    )..load();
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    if (_retryAttempts >= _maxRetries) {
      debugPrint('BannerAdWidget: Max retries reached, giving up.');
      return;
    }
    _retryAttempts++;
    final delaySeconds = [3, 6, 12, 24, 48][_retryAttempts.clamp(1, 5) - 1];
    debugPrint('BannerAdWidget: Retrying in ${delaySeconds}s (attempt $_retryAttempts/$_maxRetries)...');
    _retryTimer = Timer(Duration(seconds: delaySeconds), () {
      if (mounted) _loadBannerAd();
    });
  }

  void _logAdSource(Ad ad) {
    final responseInfo = ad.responseInfo;
    final adapterName =
        responseInfo?.loadedAdapterResponseInfo?.adSourceName ??
        'AdMob (direct / no mediation)';
    debugPrint('BannerAdWidget: Loaded from → $adapterName');
  }

  @override
  Widget build(BuildContext context) {
    if (_adsRemoved) return const SizedBox.shrink();

    if (_isHuawei) {
      // Huawei (Petal Ads) banner — auto-loads on platform view creation.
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

    if (_isLoaded && _bannerAd != null) {
      return SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }
    return const SizedBox.shrink();
  }
}
