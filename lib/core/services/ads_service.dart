import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' hide InterstitialAd, RewardedAd, BannerAd;

class AdsService {
  static String get bannerAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-1953373847953177/9738678238';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-1953373847953177/7641742326';
    }
    throw UnsupportedError('Unsupported platform');
  }

  static String get interstitialAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-1953373847953177/8425596560';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-1953373847953177/3518930412';
    }
    throw UnsupportedError('Unsupported platform');
  }

  static String get rewardedAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-1953373847953177/1275644524';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-1953373847953177/8763252303';
    }
    throw UnsupportedError('Unsupported platform');
  }

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;

  Future<void> init() async {
    try {
      await MobileAds.instance.initialize();
    } catch (e) {
      debugPrint('Failed to initialize Google Mobile Ads: $e');
    }
    
    try {
      if (Platform.isAndroid) {
        await HwAds.init();
      }
    } catch (e) {
      debugPrint('Failed to initialize Huawei Ads: $e');
    }

    _loadInterstitialAd();
    _loadRewardedAd();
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

  void showInterstitialAd() {
    if (_interstitialAd != null) {
      _interstitialAd!.show();
      _interstitialAd = null;
      _loadInterstitialAd(); // Preload next
    } else {
      _loadInterstitialAd();
    }
  }

  void showRewardedAd(Function onEarnedReward) {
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
