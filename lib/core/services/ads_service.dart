import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hw;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'iap_service.dart';
import '../config/app_config.dart';

/// Centralized ads service.
///
/// Strategy:
///  - AdMob (with Unity mediation adapter) on Google Play / App Store devices.
///  - Huawei Ads Kit (Petal Ads) on HMS-only devices (Huawei / Honor without GMS).
///  - UMP consent is requested BEFORE any SDK initialization (GDPR / EEA policy).
///  - Audience targeting (COPPA / TFUA) applied via RequestConfiguration.
///  - Interstitial is frequency-capped via a cooldown to stay AdMob-policy safe.
class AdsService {
  static final AdsService _instance = AdsService._internal();
  factory AdsService() => _instance;
  AdsService._internal();

  final IapService _iapService = IapService();

  // Resolved platform state.
  bool _isHuawei = false;
  bool _initialized = false;
  bool _initializing = false;

  // --- Google Mobile Ads (AdMob) state ---
  InterstitialAd? _interstitialAd;
  int _interstitialLoadAttempts = 0;
  RewardedAd? _rewardedAd;
  int _rewardedLoadAttempts = 0;

  // --- Huawei Ads (Petal Ads) state ---
  hw.InterstitialAd? _hwInterstitialAd;
  bool _hwInterstitialLoading = false;
  int _hwInterstitialLoadAttempts = 0;
  hw.RewardAd? _hwRewardAd;
  bool _hwRewardLoading = false;
  int _hwRewardLoadAttempts = 0;

  // --- Interstitial frequency capping ---
  DateTime? _lastInterstitialShownAt;

  // ===================== Ad Unit IDs (AdMob) =====================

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
      return 'ca-app-pub-1953373847953177/6310569114';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-1953373847953177/9892767072';
    }
    throw UnsupportedError('Unsupported platform');
  }

  // ===================== Huawei slot IDs =====================

  static String get hwBannerSlotId =>
      (kDebugMode || AppConfig.forceTestAds)
          ? AppConfig.huaweiTestBannerSlot
          : AppConfig.huaweiBannerAdSlotId;

  static String get hwInterstitialSlotId =>
      (kDebugMode || AppConfig.forceTestAds)
          ? AppConfig.huaweiTestInterstitialSlot
          : AppConfig.huaweiInterstitialAdSlotId;

  static String get hwRewardedSlotId =>
      (kDebugMode || AppConfig.forceTestAds)
          ? AppConfig.huaweiTestRewardedSlot
          : AppConfig.huaweiRewardedAdSlotId;

  // ===================== Initialization =====================

  /// Initializes the appropriate ad SDK.
  /// Must be called AFTER UMP consent has been gathered (see [requestConsent]).
  Future<void> init() async {
    if (_initialized || _initializing) return;
    _initializing = true;

    if (await _iapService.isAdsRemoved()) {
      _initialized = true;
      _initializing = false;
      return;
    }

    _isHuawei = await _iapService.isHuaweiDevice();

    try {
      if (_isHuawei) {
        await _initHuawei();
      } else {
        await _initAdMob();
      }
      _initialized = true;
    } catch (e) {
      debugPrint('AdsService init failed: $e');
      // Allow a retry on next call instead of locking forever.
      _initializing = false;
      return;
    }

    _initializing = false;

    // Reload ads when connectivity is restored after an offline start.
    Connectivity().onConnectivityChanged.listen((results) {
      final hasConnection =
          results.any((result) => result != ConnectivityResult.none);
      if (!hasConnection) return;
      if (_isHuawei) {
        _ensureHwInterstitial();
        _ensureHwRewarded();
      } else {
        if (_interstitialAd == null) _loadInterstitialAd();
        if (_rewardedAd == null) _loadRewardedAd();
      }
    });
  }

  Future<void> _initAdMob() async {
    // Apply audience targeting (COPPA / TFUA) before any request.
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(
        tagForChildDirectedTreatment: AppConfig.tagForChildDirectedTreatment,
        tagForUnderAgeOfConsent: AppConfig.tagForUnderAgeOfConsent,
        maxAdContentRating: AppConfig.maxAdContentRating,
      ),
    );
    await MobileAds.instance.initialize();
    _loadInterstitialAd();
    _loadRewardedAd();
  }

  Future<void> _initHuawei() async {
    if (!Platform.isAndroid) return;
    await hw.HwAds.init();
    // Apply audience targeting on Huawei side as well.
    await hw.HwAds.setRequestOptions(
      hw.RequestOptions(
        tagForChildProtection:
            AppConfig.tagForChildDirectedTreatment == 1
                ? hw.TagForChild.TAG_FOR_CHILD_PROTECTION_TRUE
                : hw.TagForChild.TAG_FOR_CHILD_PROTECTION_FALSE,
        tagForUnderAgeOfPromise:
            AppConfig.tagForUnderAgeOfConsent == 1
                ? hw.UnderAge.PROMISE_TRUE
                : hw.UnderAge.PROMISE_FALSE,
        adContentClassification:
            hw.ContentClassification.AD_CONTENT_CLASSIFICATION_W,
      ),
    );
    _loadHwInterstitialAd();
    _loadHwRewardedAd();
  }

  // ===================== UMP Consent (AdMob path only) =====================

  /// Requests UMP user consent. Call on the splash screen BEFORE [init()].
  /// On HMS devices UMP is irrelevant (Huawei consent handled separately).
  Future<void> requestConsent() async {
    final isHuawei = await _iapService.isHuaweiDevice();
    if (isHuawei) return; // UMP only applies to Google/Apple stacks.

    final params = ConsentRequestParameters(tagForUnderAgeOfConsent: false);

    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () async {
        // Consent info updated successfully.
        if (await ConsentInformation.instance.isConsentFormAvailable()) {
          await ConsentForm.loadAndShowConsentFormIfRequired((error) {
            if (error != null) {
              debugPrint('Consent form dismissed with error: ${error.errorCode}');
            }
          });
        }
      },
      (FormError error) {
        debugPrint('Consent info update failed: ${error.errorCode}');
      },
    );
  }

  // ===================== AdMob Interstitial =====================

  void _loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialLoadAttempts = 0;
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _interstitialLoadAttempts++;
          // Exponential backoff capped at 4 retries, max ~64s.
          final delaySeconds =
              [4, 8, 16, 32][_interstitialLoadAttempts.clamp(1, 4) - 1];
          Future.delayed(Duration(seconds: delaySeconds), () {
            if (!_initialized || _isHuawei) return;
            _loadInterstitialAd();
          });
        },
      ),
    );
  }

  // ===================== AdMob Rewarded =====================

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedLoadAttempts = 0;
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (error) {
          _rewardedAd = null;
          _rewardedLoadAttempts++;
          final delaySeconds =
              [4, 8, 16, 32][_rewardedLoadAttempts.clamp(1, 4) - 1];
          Future.delayed(Duration(seconds: delaySeconds), () {
            if (!_initialized || _isHuawei) return;
            _loadRewardedAd();
          });
        },
      ),
    );
  }

  // ===================== Huawei Interstitial =====================

  void _loadHwInterstitialAd() {
    if (_hwInterstitialLoading) return;
    _hwInterstitialLoading = true;
    final ad = hw.InterstitialAd(
      adSlotId: hwInterstitialSlotId,
      listener: (event, {errorCode}) {
        switch (event) {
          case hw.AdEvent.loaded:
            _hwInterstitialLoadAttempts = 0;
            _hwInterstitialLoading = false;
            break;
          case hw.AdEvent.failed:
            debugPrint('Huawei interstitial failed: $errorCode');
            _hwInterstitialAd = null;
            _hwInterstitialLoading = false;
            _hwInterstitialLoadAttempts++;
            final delaySeconds =
                [4, 8, 16, 32][_hwInterstitialLoadAttempts.clamp(1, 4) - 1];
            Future.delayed(Duration(seconds: delaySeconds), () {
              if (_isHuawei) _loadHwInterstitialAd();
            });
            break;
          case hw.AdEvent.closed:
            _hwInterstitialAd?.destroy();
            _hwInterstitialAd = null;
            _loadHwInterstitialAd(); // Preload next.
            break;
          default:
            break;
        }
      },
    );
    ad.loadAd();
    _hwInterstitialAd = ad;
  }

  void _ensureHwInterstitial() {
    if (_hwInterstitialAd == null && !_hwInterstitialLoading) {
      _loadHwInterstitialAd();
    }
  }

  // ===================== Huawei Rewarded =====================

  void _loadHwRewardedAd() {
    if (_hwRewardLoading) return;
    _hwRewardLoading = true;
    final ad = hw.RewardAd(
      listener: (event, {reward, errorCode}) {
        switch (event) {
          case hw.RewardAdEvent.loaded:
            _hwRewardLoadAttempts = 0;
            _hwRewardLoading = false;
            break;
          case hw.RewardAdEvent.failedToLoad:
            debugPrint('Huawei rewarded failed to load: $errorCode');
            _hwRewardAd = null;
            _hwRewardLoading = false;
            _hwRewardLoadAttempts++;
            final delaySeconds =
                [4, 8, 16, 32][_hwRewardLoadAttempts.clamp(1, 4) - 1];
            Future.delayed(Duration(seconds: delaySeconds), () {
              if (_isHuawei) _loadHwRewardedAd();
            });
            break;
          default:
            break;
        }
      },
    );
    ad.loadAd(adSlotId: hwRewardedSlotId, adParam: hw.AdParam());
    _hwRewardAd = ad;
  }

  void _ensureHwRewarded() {
    if (_hwRewardAd == null && !_hwRewardLoading) {
      _loadHwRewardedAd();
    }
  }

  // ===================== Public: Interstitial =====================

  Future<void> showInterstitialAd() async {
    if (await _iapService.isAdsRemoved()) return;

    // Frequency cap (AdMob policy: avoid spamming interstitials).
    final now = DateTime.now();
    if (_lastInterstitialShownAt != null) {
      final elapsed = now.difference(_lastInterstitialShownAt!);
      if (elapsed < AppConfig.interstitialCooldown) return;
    }

    if (_isHuawei) {
      await _showHwInterstitial();
      return;
    }

    if (_interstitialAd != null) {
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdShowedFullScreenContent: (_) {
          _lastInterstitialShownAt = DateTime.now();
        },
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _interstitialAd = null;
          _loadInterstitialAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _interstitialAd = null;
          _loadInterstitialAd();
        },
      );
      await _interstitialAd!.show();
    } else {
      _loadInterstitialAd();
    }
  }

  Future<void> _showHwInterstitial() async {
    final ad = _hwInterstitialAd;
    if (ad == null) {
      _loadHwInterstitialAd();
      return;
    }
    final loaded = await ad.isLoaded();
    if (loaded == true) {
      _lastInterstitialShownAt = DateTime.now();
      await ad.show();
    } else {
      _loadHwInterstitialAd();
    }
  }

  // ===================== Public: Rewarded =====================

  /// Shows a rewarded ad. [onEarnedReward] is called when the reward is granted,
  /// or immediately if ads are removed. A [fallback] flag indicates whether the
  /// reward was granted because no ad was available (so callers can decide how
  /// to treat the outcome).
  Future<void> showRewardedAd(Function(bool rewardGranted) onEarnedReward) async {
    if (await _iapService.isAdsRemoved()) {
      onEarnedReward(true);
      return;
    }

    if (_isHuawei) {
      await _showHwRewarded(onEarnedReward);
      return;
    }

    final rewardedAd = _rewardedAd;
    if (rewardedAd == null) {
      _loadRewardedAd();
      // No ad available yet — do NOT silently grant the reward.
      onEarnedReward(false);
      return;
    }

    rewardedAd.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd();
      },
    );

    await rewardedAd.show(
      onUserEarnedReward: (ad, reward) {
        onEarnedReward(true);
      },
    );
  }

  Future<void> _showHwRewarded(
    Function(bool rewardGranted) onEarnedReward,
  ) async {
    final ad = _hwRewardAd;
    if (ad == null) {
      _loadHwRewardedAd();
      onEarnedReward(false);
      return;
    }
    final loaded = await ad.isLoaded();
    if (loaded != true) {
      _loadHwRewardedAd();
      onEarnedReward(false);
      return;
    }

    ad.setRewardAdListener = (event, {reward, errorCode}) {
      if (event == hw.RewardAdEvent.rewarded) {
        onEarnedReward(true);
      } else if (event == hw.RewardAdEvent.closed) {
        _hwRewardAd = null;
        _loadHwRewardedAd();
      }
    };

    final shown = await ad.show();
    if (shown != true) {
      onEarnedReward(false);
    }
  }

  // ===================== Public: platform flags =====================

  /// Whether the device is using the Huawei (HMS) ads path.
  Future<bool> isHuaweiPath() async {
    if (!_initialized) {
      return await _iapService.isHuaweiDevice();
    }
    return _isHuawei;
  }

  /// Whether ad SDKs have finished initializing.
  bool get isInitialized => _initialized;
}
