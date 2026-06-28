import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hw;
import '../services/ads_service.dart';
import '../services/iap_service.dart';

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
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
    _bannerAd = BannerAd(
      adUnitId: AdsService.bannerAdUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() {
              _isLoaded = true;
              _retryAttempts = 0;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('BannerAd failed to load: $error');
          ad.dispose();
          _bannerAd = null;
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
                _loadBannerAd();
              }
            });
          }
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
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
