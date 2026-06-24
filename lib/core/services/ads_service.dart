import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' hide InterstitialAd, BannerAd;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'iap_service.dart';
import '../config/app_config.dart';

class AdsService {
  static final AdsService _instance = AdsService._internal();
  factory AdsService() => _instance;
  AdsService._internal();

  final IapService _iapService = IapService();
  bool _isHuawei = false;
  bool _initialized = false;

  static String get bannerAdUnitId {
    if (kDebugMode || AppConfig.forceTestAds) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/6300978111'
          : 'ca-app-pub-3940256099942544/2934735716';
    }
    if (Platform.isAndroid) {
      return 'ca-app-pub-1953373847953177/9738678238';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-1953373847953177/7641742326';
    }
    throw UnsupportedError('Unsupported platform');
  }

  static String get interstitialAdUnitId {
    if (kDebugMode || AppConfig.forceTestAds) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/1033173712'
          : 'ca-app-pub-3940256099942544/4411468910';
    }
    if (Platform.isAndroid) {
      return 'ca-app-pub-1953373847953177/8425596560';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-1953373847953177/3518930412';
    }
    throw UnsupportedError('Unsupported platform');
  }

  static String get rewardedAdUnitId {
    if (kDebugMode || AppConfig.forceTestAds) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/5224354917'
          : 'ca-app-pub-3940256099942544/1712485313';
    }
    if (Platform.isAndroid) {
      return 'ca-app-pub-1953373847953177/1275644524';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-1953373847953177/8763252303';
    }
    throw UnsupportedError('Unsupported platform');
  }

  static String get nativeAdUnitId {
    if (kDebugMode || AppConfig.forceTestAds) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/2247696110'
          : 'ca-app-pub-3940256099942544/3986694573';
    }
    if (Platform.isAndroid) {
      return 'ca-app-pub-1953373847953177/5980650961';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-1953373847953177/8468750860';
    }
    throw UnsupportedError('Unsupported platform');
  }

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    if (await _iapService.isAdsRemoved()) return;

    _isHuawei = await _iapService.isHuaweiDevice();

    if (_isHuawei) {
      try {
        if (Platform.isAndroid) {
          await HwAds.init();
          _loadHwInterstitialAd();
        }
      } catch (e) {
        debugPrint('Failed to initialize Huawei Ads: $e');
      }
    } else {
      try {
        await MobileAds.instance.initialize();
        _loadInterstitialAd();
        _loadRewardedAd();
      } catch (e) {
        debugPrint('Failed to initialize Google Mobile Ads: $e');
      }
    }

    // Monitor connectivity changes to reload ads if offline when app started
    Connectivity().onConnectivityChanged.listen((results) {
      final hasConnection = results.any((result) => result != ConnectivityResult.none);
      if (hasConnection && !_isHuawei) {
        if (_interstitialAd == null) {
          _loadInterstitialAd();
        }
        if (_rewardedAd == null) {
          _loadRewardedAd();
        }
      }
    });
  }

  void _loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (error) {
          debugPrint('InterstitialAd failed to load: $error');
        },
      ),
    );
  }

  void _loadHwInterstitialAd() {
    // Huawei Ads initialization for Interstitial
    // We can use the Petal Ads interstitial directly if needed, or fallback.
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (error) {
          debugPrint('RewardedAd failed to load: $error');
        },
      ),
    );
  }

  Future<void> showInterstitialAd() async {
    if (await _iapService.isAdsRemoved()) return;

    if (_isHuawei) {
      // Show Huawei Interstitial
    } else {
      if (_interstitialAd != null) {
        _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
          onAdDismissedFullScreenContent: (ad) {
            ad.dispose();
            _interstitialAd = null;
            _loadInterstitialAd(); // Preload next after close
          },
          onAdFailedToShowFullScreenContent: (ad, error) {
            ad.dispose();
            _interstitialAd = null;
            _loadInterstitialAd(); // Preload next after failure
          },
        );
        await _interstitialAd!.show();
      } else {
        _loadInterstitialAd();
      }
    }
  }

  Future<void> showRewardedAd(Function onEarnedReward) async {
    if (await _iapService.isAdsRemoved()) {
      onEarnedReward();
      return;
    }

    if (_rewardedAd != null) {
      _rewardedAd!.show(onUserEarnedReward: (ad, reward) {
        onEarnedReward();
      });
      _rewardedAd = null;
      _loadRewardedAd(); // Preload next
    } else {
      _loadRewardedAd();
    }
  }
}
