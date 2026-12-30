import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hw;
import 'iap_service.dart';
import '../config/app_config.dart';

/// Centralized ads service — load near show, never preload-loop.
///
/// Proven root cause fixed here (AdMob 2026-12-23..29, Android):
/// rewarded 15,689 requests / 4,528 matched / 0 impressions because the ad
/// was loaded at init and on every connectivity change but no screen ever
/// showed it; interstitial 14,743 / 1,037 and app-open 6,876 / 608 from
/// cold-start preload + reload-after-dismiss + retry loops. Now:
///  - init loads NOTHING. Interstitial/app-open load only after real
///    engagement (markEngaged / backgrounding), one in-flight load each,
///    no retry timers, no reload after dismiss.
///  - Rewarded loads only when the user taps the rewarded entry, then
///    shows as soon as it loads; the reward hides ads for 24 hours.
///  - No test device ids anywhere in release, non-personalized requests,
///    no ATT prompt, UMP checked with canRequestAds before SDK init.
///  - Pro / rewarded-hide removes every format immediately (notifier).
class AdsService with WidgetsBindingObserver {
  static final AdsService _instance = AdsService._internal();
  factory AdsService() => _instance;
  AdsService._internal();

  final IapService _iapService = IapService();

  bool get isHuawei => _isHuawei;
  bool get adsRemoved => _iapService.adsRemovedCached;
  bool get isInitialized => _initialized;

  bool _isHuawei = false;
  bool _initialized = false;
  bool _initializing = false;
  bool _canRequestAds = true;
  bool _engaged = false;
  bool _observerRegistered = false;
  bool _notifierAttached = false;

  InterstitialAd? _interstitialAd;
  bool _interstitialLoading = false;
  DateTime? _interstitialAttemptAt;
  DateTime? _interstitialLoadedAt;

  bool _rewardedLoading = false;

  AppOpenAd? _appOpenAd;
  DateTime? _appOpenLoadTime;
  bool _appOpenLoading = false;
  DateTime? _appOpenAttemptAt;

  hw.InterstitialAd? _hwInterstitialAd;
  bool _hwInterstitialLoading = false;
  hw.RewardAd? _hwRewardAd;
  bool _hwRewardLoading = false;

  DateTime? _lastInterstitialShownAt;
  int _interstitialsShownThisSession = 0;
  DateTime? _lastBackgroundedAt;
  bool _fullscreenShowing = false;
  DateTime? _lastFullscreenDismissedAt;

  // ===================== Ad unit IDs (AdMob) =====================
  static String get bannerAdUnitId => Platform.isAndroid
      ? 'ca-app-pub-1953373847953177/9738678238'
      : 'ca-app-pub-1953373847953177/7641742326';
  static String get interstitialAdUnitId => Platform.isAndroid
      ? 'ca-app-pub-1953373847953177/8425596560'
      : 'ca-app-pub-1953373847953177/3518930412';
  static String get rewardedAdUnitId => Platform.isAndroid
      ? 'ca-app-pub-1953373847953177/1275644524'
      : 'ca-app-pub-1953373847953177/8763252303';
  static String get nativeAdUnitId => Platform.isAndroid
      ? 'ca-app-pub-1953373847953177/6310569114'
      : 'ca-app-pub-1953373847953177/9892767072';
  static String get appOpenAdUnitId => Platform.isAndroid
      ? 'ca-app-pub-1953373847953177/3049096470'
      : 'ca-app-pub-1953373847953177/5923093280';

  // Huawei slots: test slots only in debug builds, never in release.
  static String get hwBannerSlotId =>
      kDebugMode ? AppConfig.huaweiTestBannerSlot : AppConfig.huaweiBannerAdSlotId;
  static String get hwInterstitialSlotId => kDebugMode
      ? AppConfig.huaweiTestInterstitialSlot
      : AppConfig.huaweiInterstitialAdSlotId;
  static String get hwRewardedSlotId =>
      kDebugMode ? AppConfig.huaweiTestRewardedSlot : AppConfig.huaweiRewardedAdSlotId;

  void _log(String event, String format) =>
      debugPrint('ADS_$event format=$format');

  bool get _blocked => !_initialized || adsRemoved || !_canRequestAds;

  // ===================== UMP consent =====================

  /// UMP before SDK init. No test identifiers in any build; the consent
  /// debug geography is debug-only. Times out so splash can never hang,
  /// and records canRequestAds: when consent forbids ad requests, the
  /// SDK is not initialized and nothing loads.
  Future<void> requestConsent() async {
    if (await _iapService.isHuaweiDevice()) return;
    final completer = Completer<void>();
    void done() {
      if (!completer.isCompleted) completer.complete();
    }

    final params = ConsentRequestParameters(
      tagForUnderAgeOfConsent: false,
      consentDebugSettings: kDebugMode
          ? ConsentDebugSettings(
              debugGeography: DebugGeography.debugGeographyEea)
          : null,
    );
    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () {
        ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) {
            debugPrint('ADS_CONSENT form error=${error.errorCode}');
          }
          done();
        });
      },
      (FormError error) {
        debugPrint('ADS_CONSENT update failed=${error.errorCode}');
        done();
      },
    );
    await completer.future
        .timeout(const Duration(seconds: 10), onTimeout: () {});
    try {
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      _canRequestAds = true;
    }
    debugPrint('ADS_CONSENT canRequestAds=$_canRequestAds');
  }

  Future<bool> privacyOptionsRequired() async {
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  void showPrivacyOptions() {
    ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) {
        debugPrint('ADS_CONSENT privacy options error=${error.errorCode}');
      }
    });
  }

  // ===================== Init (loads nothing) =====================

  Future<void> init() async {
    if (_initialized || _initializing) return;
    _initializing = true;
    if (!_observerRegistered) {
      WidgetsBinding.instance.addObserver(this);
      _observerRegistered = true;
    }
    if (!_notifierAttached) {
      _notifierAttached = true;
      _iapService.adsRemovedNotifier.addListener(_onAdsRemovedChanged);
    }
    await _iapService.refresh();
    if (adsRemoved || !_canRequestAds) {
      _initialized = true;
      _initializing = false;
      debugPrint('ADS_INIT skipped adsRemoved=$adsRemoved canRequestAds=$_canRequestAds');
      return;
    }
    _isHuawei = await _iapService.isHuaweiDevice();
    try {
      if (_isHuawei) {
        await _initHuawei();
      } else {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(
            tagForChildDirectedTreatment:
                AppConfig.tagForChildDirectedTreatment,
            tagForUnderAgeOfConsent: AppConfig.tagForUnderAgeOfConsent,
            maxAdContentRating: AppConfig.maxAdContentRating,
            // No testDeviceIds: release must never carry a test device.
          ),
        );
        await MobileAds.instance.initialize();
      }
      _initialized = true;
      debugPrint('ADS_INIT done huawei=$_isHuawei loads=none');
    } catch (e) {
      debugPrint('ADS_INIT failed: $e');
    }
    _initializing = false;
  }

  Future<void> _initHuawei() async {
    if (!Platform.isAndroid) return;
    await hw.HwAds.init();
    await hw.HwAds.setRequestOptions(
      hw.RequestOptions(
        tagForChildProtection:
            AppConfig.tagForChildDirectedTreatment == 1
                ? hw.TagForChild.TAG_FOR_CHILD_PROTECTION_TRUE
                : hw.TagForChild.TAG_FOR_CHILD_PROTECTION_FALSE,
        tagForUnderAgeOfPromise: AppConfig.tagForUnderAgeOfConsent == 1
            ? hw.UnderAge.PROMISE_TRUE
            : hw.UnderAge.PROMISE_FALSE,
        adContentClassification:
            hw.ContentClassification.AD_CONTENT_CLASSIFICATION_W,
      ),
    );
  }

  void _onAdsRemovedChanged() {
    if (!adsRemoved) return;
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _appOpenAd?.dispose();
    _appOpenAd = null;
    _hwInterstitialAd?.destroy();
    _hwInterstitialAd = null;
    _hwRewardAd = null;
    debugPrint('ADS_REMOVED cached fullscreen ads disposed');
  }

  /// Real user engagement (first tab/calculator/scroll interaction).
  /// This is the earliest moment a fullscreen ad may load — near its
  /// natural-break show, not at cold start.
  void markEngaged() {
    if (_engaged) return;
    _engaged = true;
    prepareInterstitial();
    prepareAppOpen();
  }

  bool _attemptAllowed(DateTime? last) =>
      last == null ||
      DateTime.now().difference(last) > const Duration(seconds: 60);

  // ===================== Interstitial (load near show) =====================

  void prepareInterstitial() {
    if (_blocked || _fullscreenShowing) return;
    if (_isHuawei) {
      _loadHwInterstitial();
      return;
    }
    if (_interstitialAd != null || _interstitialLoading) return;
    if (!_attemptAllowed(_interstitialAttemptAt)) return;
    _interstitialLoading = true;
    _interstitialAttemptAt = DateTime.now();
    _log('LOAD_START', 'interstitial');
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialLoading = false;
          _interstitialAd = ad;
          _interstitialLoadedAt = DateTime.now();
          _log('LOADED', 'interstitial');
        },
        onAdFailedToLoad: (error) {
          // No retry loop: the next engagement/break may try again,
          // at most once a minute.
          _interstitialLoading = false;
          _interstitialAd = null;
          debugPrint('ADS_FAILED format=interstitial code=${error.code}');
        },
      ),
    );
  }

  Future<void> showInterstitialAd() async {
    if (_blocked || _fullscreenShowing) return;
    if (_interstitialsShownThisSession >=
        AppConfig.maxInterstitialsPerSession) {
      return;
    }
    final now = DateTime.now();
    if (_lastInterstitialShownAt != null &&
        now.difference(_lastInterstitialShownAt!) <
            AppConfig.interstitialCooldown) {
      return;
    }
    if (_isHuawei) {
      await _showHwInterstitial();
      return;
    }
    final ad = _interstitialAd;
    final stale = _interstitialLoadedAt == null ||
        now.difference(_interstitialLoadedAt!) > const Duration(hours: 1);
    if (ad == null || stale) {
      ad?.dispose();
      _interstitialAd = null;
      // Load for the NEXT natural break instead of popping late.
      prepareInterstitial();
      return;
    }
    _fullscreenShowing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        _lastInterstitialShownAt = DateTime.now();
        _interstitialsShownThisSession++;
        _log('SHOWN', 'interstitial');
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        _fullscreenShowing = false;
        _lastFullscreenDismissedAt = DateTime.now();
        _log('DISMISSED', 'interstitial');
        // No reload here: next load waits for the next engagement.
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _interstitialAd = null;
        _fullscreenShowing = false;
        debugPrint('ADS_SHOW_FAILED format=interstitial code=${error.code}');
      },
    );
    await ad.show();
  }

  void _loadHwInterstitial() {
    if (_hwInterstitialAd != null || _hwInterstitialLoading) return;
    _hwInterstitialLoading = true;
    _log('LOAD_START', 'hw_interstitial');
    final ad = hw.InterstitialAd(
      adSlotId: hwInterstitialSlotId,
      listener: (event, {errorCode}) {
        if (event == hw.AdEvent.loaded) {
          _hwInterstitialLoading = false;
          _log('LOADED', 'hw_interstitial');
        } else if (event == hw.AdEvent.failed) {
          _hwInterstitialLoading = false;
          _hwInterstitialAd = null;
          debugPrint('ADS_FAILED format=hw_interstitial code=$errorCode');
        } else if (event == hw.AdEvent.closed) {
          _hwInterstitialAd?.destroy();
          _hwInterstitialAd = null;
          _fullscreenShowing = false;
          _lastFullscreenDismissedAt = DateTime.now();
        }
      },
    );
    ad.loadAd();
    _hwInterstitialAd = ad;
  }

  Future<void> _showHwInterstitial() async {
    final ad = _hwInterstitialAd;
    if (ad == null || await ad.isLoaded() != true) {
      _loadHwInterstitial();
      return;
    }
    _fullscreenShowing = true;
    _lastInterstitialShownAt = DateTime.now();
    _interstitialsShownThisSession++;
    _log('SHOWN', 'hw_interstitial');
    await ad.show();
  }

  // ===================== App open (load on engagement/background) =====================

  void prepareAppOpen() {
    if (_blocked || _isHuawei || _fullscreenShowing) return;
    if (_appOpenAd != null || _appOpenLoading) return;
    if (!_attemptAllowed(_appOpenAttemptAt)) return;
    _appOpenLoading = true;
    _appOpenAttemptAt = DateTime.now();
    _log('LOAD_START', 'app_open');
    AppOpenAd.load(
      adUnitId: appOpenAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenLoading = false;
          _appOpenAd = ad;
          _appOpenLoadTime = DateTime.now();
          _log('LOADED', 'app_open');
        },
        onAdFailedToLoad: (error) {
          _appOpenLoading = false;
          _appOpenAd = null;
          debugPrint('ADS_FAILED format=app_open code=${error.code}');
        },
      ),
    );
  }

  bool get _appOpenAvailable =>
      _appOpenAd != null &&
      _appOpenLoadTime != null &&
      DateTime.now().difference(_appOpenLoadTime!) <
          const Duration(hours: 4);

  void showAppOpenAdIfAvailable() {
    if (_blocked || _isHuawei || _fullscreenShowing) return;
    // Never straight after another fullscreen ad.
    if (_lastFullscreenDismissedAt != null &&
        DateTime.now().difference(_lastFullscreenDismissedAt!) <
            const Duration(seconds: 30)) {
      return;
    }
    if (!_appOpenAvailable) {
      _appOpenAd?.dispose();
      _appOpenAd = null;
      return; // Next load happens on engagement/background, not on resume.
    }
    _fullscreenShowing = true;
    final ad = _appOpenAd!;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        _lastInterstitialShownAt = DateTime.now();
        _log('SHOWN', 'app_open');
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _appOpenAd = null;
        _fullscreenShowing = false;
        _lastFullscreenDismissedAt = DateTime.now();
        _log('DISMISSED', 'app_open');
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _appOpenAd = null;
        _fullscreenShowing = false;
        debugPrint('ADS_SHOW_FAILED format=app_open code=${error.code}');
      },
    );
    ad.show();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _lastBackgroundedAt = DateTime.now();
      // The user actually left: one app-open load for the return.
      if (_engaged) prepareAppOpen();
    } else if (state == AppLifecycleState.resumed) {
      final bgAt = _lastBackgroundedAt;
      _lastBackgroundedAt = null;
      if (bgAt == null) return;
      if (DateTime.now().difference(bgAt) >=
          AppConfig.appOpenMinBackgroundDuration) {
        showAppOpenAdIfAvailable();
      }
    }
  }

  // ===================== Rewarded (load only on entry tap) =====================

  /// Loads and shows a rewarded ad because the user just tapped the
  /// rewarded entry. Nothing is preloaded before that tap. On reward,
  /// ads hide for 24 hours. [onResult] false = no ad / not earned.
  Future<void> showRewardedAd(
      void Function(bool rewardGranted) onResult) async {
    if (adsRemoved) {
      onResult(true);
      return;
    }
    if (_blocked || _fullscreenShowing || _rewardedLoading) {
      onResult(false);
      return;
    }
    if (_isHuawei) {
      await _showHwRewarded(onResult);
      return;
    }
    _rewardedLoading = true;
    _log('LOAD_START', 'rewarded');
    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) async {
          _rewardedLoading = false;
          _log('LOADED', 'rewarded');
          var rewarded = false;
          _fullscreenShowing = true;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (_) => _log('SHOWN', 'rewarded'),
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _fullscreenShowing = false;
              _lastFullscreenDismissedAt = DateTime.now();
              _log('DISMISSED', 'rewarded');
              if (!rewarded) onResult(false);
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _fullscreenShowing = false;
              debugPrint('ADS_SHOW_FAILED format=rewarded code=${error.code}');
              onResult(false);
            },
          );
          await ad.show(
            onUserEarnedReward: (ad, reward) async {
              rewarded = true;
              await _iapService.grantRewardedHide();
              onResult(true);
            },
          );
        },
        onAdFailedToLoad: (error) {
          _rewardedLoading = false;
          debugPrint('ADS_FAILED format=rewarded code=${error.code}');
          onResult(false);
        },
      ),
    );
  }

  Future<void> _showHwRewarded(
      void Function(bool rewardGranted) onResult) async {
    if (_hwRewardLoading) {
      onResult(false);
      return;
    }
    _hwRewardLoading = true;
    _log('LOAD_START', 'hw_rewarded');
    var rewarded = false;
    final ad = hw.RewardAd(
      listener: (event, {reward, errorCode}) async {
        if (event == hw.RewardAdEvent.loaded) {
          _log('LOADED', 'hw_rewarded');
          _fullscreenShowing = true;
          _log('SHOWN', 'hw_rewarded');
          final shown = await _hwRewardAd?.show();
          if (shown != true) {
            _fullscreenShowing = false;
            _hwRewardLoading = false;
            onResult(false);
          }
        } else if (event == hw.RewardAdEvent.rewarded) {
          rewarded = true;
          await _iapService.grantRewardedHide();
          onResult(true);
        } else if (event == hw.RewardAdEvent.closed) {
          _hwRewardAd = null;
          _hwRewardLoading = false;
          _fullscreenShowing = false;
          _lastFullscreenDismissedAt = DateTime.now();
          if (!rewarded) onResult(false);
        } else if (event == hw.RewardAdEvent.failedToLoad) {
          _hwRewardAd = null;
          _hwRewardLoading = false;
          debugPrint('ADS_FAILED format=hw_rewarded code=$errorCode');
          onResult(false);
        }
      },
    );
    _hwRewardAd = ad;
    ad.loadAd(adSlotId: hwRewardedSlotId, adParam: hw.AdParam());
  }

  Future<bool> isHuaweiPath() async =>
      _initialized ? _isHuawei : _iapService.isHuaweiDevice();
}
