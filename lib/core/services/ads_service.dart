import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hw;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'iap_service.dart';
import '../config/app_config.dart';
import '../theme/app_colors.dart';

/// Centralized ads service.
///
/// Strategy:
///  - AdMob (with Unity mediation adapter) on Google Play / App Store devices.
///  - Huawei Ads Kit (Petal Ads) on HMS-only devices (Huawei / Honor without GMS).
///  - UMP consent is requested BEFORE any SDK initialization (GDPR / EEA policy).
///  - Audience targeting (COPPA / TFUA) applied via RequestConfiguration.
///  - Interstitial is frequency-capped (cooldown + per-session max) to stay
///    AdMob-policy safe while monetizing natural transitions.
///  - App Open Ad is shown on foreground return after a background absence.
class AdsService with WidgetsBindingObserver {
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

  // --- Native ad pool ---
  // Pre-warmed native ads shared by every NativeAdWidget. A widget "acquires"
  // one on mount and "releases" it on dispose (instead of destroying it), so
  // scrolling a slot off-screen and back does NOT trigger a fresh network
  // load — the same ready-to-show ad is reused instantly.
  static const int _nativeAdPoolSize = 5;
  final List<NativeAd> _availableNativeAds = [];
  final List<VoidCallback> _nativeAdListeners = [];
  bool _nativeAdsPreloading = false;
  int _nativeAdLoadAttempts = 0;

  // --- Interstitial frequency capping ---
  DateTime? _lastInterstitialShownAt;
  int _interstitialsShownThisSession = 0;

  // --- App Open Ad ---
  AppOpenAd? _appOpenAd;
  DateTime? _appOpenLoadTime;
  bool _appOpenLoading = false;
  int _appOpenLoadAttempts = 0;

  // --- App lifecycle (for App Open Ads on foreground return) ---
  DateTime? _lastBackgroundedAt;
  bool _isAppOpenAdShowing = false;
  bool _isObserverRegistered = false;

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

  static String get appOpenAdUnitId {
    if (kDebugMode || AppConfig.forceTestAds) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/9257395921'
          : 'ca-app-pub-3940256099942544/5575463023';
    }
    if (Platform.isAndroid) {
      return 'ca-app-pub-1953373847953177/3049096470';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-1953373847953177/5923093280';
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

    if (!_isObserverRegistered) {
      WidgetsBinding.instance.addObserver(this);
      _isObserverRegistered = true;
    }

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
        _preloadNativeAds();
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
    _preloadNativeAds(); // Pre-warm the pool so list ads show instantly.
    _loadAppOpenAd(); // Pre-warm the App Open Ad for next foreground return.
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
          if (_interstitialLoadAttempts > 5) return;
          final delaySeconds =
              [4, 8, 16, 32, 64][_interstitialLoadAttempts.clamp(1, 5) - 1];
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
          if (_rewardedLoadAttempts > 5) return;
          final delaySeconds =
              [4, 8, 16, 32, 64][_rewardedLoadAttempts.clamp(1, 5) - 1];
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
            if (_hwInterstitialLoadAttempts > 5) return;
            final delaySeconds =
                [4, 8, 16, 32, 64][_hwInterstitialLoadAttempts.clamp(1, 5) - 1];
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
            if (_hwRewardLoadAttempts > 5) return;
            final delaySeconds =
                [4, 8, 16, 32, 64][_hwRewardLoadAttempts.clamp(1, 5) - 1];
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

  // ===================== Native Ad pool =====================

  void _preloadNativeAds() {
    if (_isHuawei) return;
    _nativeAdLoadAttempts = 0;
    final missing = _nativeAdPoolSize - _availableNativeAds.length;
    for (int i = 0; i < missing; i++) {
      _loadPooledNativeAd();
    }
  }

  void _loadPooledNativeAd() {
    if (_isHuawei) return;
    final nativeAd = NativeAd(
      adUnitId: nativeAdUnitId,
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: AppColors.surface,
        cornerRadius: 12.0,
      ),
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (a) {
          _nativeAdLoadAttempts = 0;
          _availableNativeAds.add(a as NativeAd);
          _notifyNativeAdListeners();
        },
        onAdFailedToLoad: (a, error) {
          debugPrint('Pooled NativeAd failed to load: $error');
          a.dispose();
          _nativeAdLoadAttempts++;
          if (_nativeAdLoadAttempts > 5) return;
          final delaySeconds =
              [4, 8, 16, 32, 64][_nativeAdLoadAttempts.clamp(1, 5) - 1];
          Future.delayed(Duration(seconds: delaySeconds), () {
            if (_initialized && !_isHuawei) _loadPooledNativeAd();
          });
        },
      ),
    );
    nativeAd.load();
  }

  /// Takes a ready-to-show native ad from the pool, or null if the pool is
  /// empty (caller should then render nothing — collapsing the slot).
  NativeAd? acquireNativeAd() {
    if (_isHuawei || _availableNativeAds.isEmpty) return null;
    return _availableNativeAds.removeLast();
  }

  /// Returns a previously acquired ad to the pool for reuse. Call this from
  /// a widget's dispose() instead of disposing the ad.
  void releaseNativeAd(NativeAd ad) {
    if (_availableNativeAds.contains(ad)) return;
    _availableNativeAds.add(ad);
    _notifyNativeAdListeners();
  }

  /// Registers a callback fired whenever an ad becomes available in the pool.
  /// Lets an empty widget pick one up the moment preloading finishes.
  void registerNativeAdListener(VoidCallback cb) {
    _nativeAdListeners.add(cb);
  }

  void unregisterNativeAdListener(VoidCallback cb) {
    _nativeAdListeners.remove(cb);
  }

  void _notifyNativeAdListeners() {
    for (final cb in List<VoidCallback>.of(_nativeAdListeners)) {
      try {
        cb();
      } catch (_) {}
    }
  }

  // ===================== App Open Ads =====================

  void _loadAppOpenAd() {
    if (_isHuawei || _appOpenLoading) return;
    _appOpenLoading = true;
    AppOpenAd.load(
      adUnitId: appOpenAdUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenLoadTime = DateTime.now();
          _appOpenLoading = false;
          _appOpenLoadAttempts = 0;
          _appOpenAd = ad;
        },
        onAdFailedToLoad: (error) {
          _appOpenLoading = false;
          _appOpenAd = null;
          _appOpenLoadAttempts++;
          if (_appOpenLoadAttempts > 5) return;
          final delaySeconds =
              [4, 8, 16, 32, 64][_appOpenLoadAttempts.clamp(1, 5) - 1];
          Future.delayed(Duration(seconds: delaySeconds), () {
            if (!_initialized || _isHuawei) return;
            _loadAppOpenAd();
          });
        },
      ),
    );
  }

  /// App Open Ads expire after 4 hours (AdMob policy).
  bool _isAppOpenAdAvailable() {
    return _appOpenAd != null &&
        _appOpenLoadTime != null &&
        DateTime.now().difference(_appOpenLoadTime!) <
            const Duration(hours: 4);
  }

  /// Shows the cached App Open Ad if one is ready; otherwise preloads for next
  /// time. Called from [didChangeAppLifecycleState] on foreground return.
  void showAppOpenAdIfAvailable() {
    if (_isHuawei) return;
    if (!_initialized) {
      _loadAppOpenAd();
      return;
    }
    if (_isAppOpenAdShowing) return;
    if (!_isAppOpenAdAvailable()) {
      _appOpenAd?.dispose();
      _appOpenAd = null;
      _loadAppOpenAd();
      return;
    }
    _isAppOpenAdShowing = true;
    _appOpenAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        // Treat the app-open impression as a frequency anchor so a returning
        // user isn't immediately hit by an interstitial on top of it.
        _lastInterstitialShownAt = DateTime.now();
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _appOpenAd = null;
        _isAppOpenAdShowing = false;
        _loadAppOpenAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _appOpenAd = null;
        _isAppOpenAdShowing = false;
        _loadAppOpenAd();
      },
    );
    _appOpenAd!.show();
  }

  // --- App lifecycle observer ---

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _lastBackgroundedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      // The observer is registered while the app is already in the foreground
      // (during splash), so it never sees the cold start — every paused→resumed
      // transition it observes is a genuine return from background.
      final bgAt = _lastBackgroundedAt;
      _lastBackgroundedAt = null;
      if (bgAt == null) return;
      
      _preloadNativeAds();
      
      final away = DateTime.now().difference(bgAt);
      if (away >= AppConfig.appOpenMinBackgroundDuration) {
        showAppOpenAdIfAvailable();
      } else {
        // Keep the cached ad fresh while the user is around.
        if (!_isAppOpenAdAvailable() && _appOpenAd == null) _loadAppOpenAd();
      }
    }
  }

  // ===================== Public: Interstitial =====================

  Future<void> showInterstitialAd() async {
    if (await _iapService.isAdsRemoved()) return;

    // Per-session cap (AdMob policy: avoid flooding a single session).
    if (_interstitialsShownThisSession >=
        AppConfig.maxInterstitialsPerSession) {
      return;
    }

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
          _interstitialsShownThisSession++;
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
      _interstitialsShownThisSession++;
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
