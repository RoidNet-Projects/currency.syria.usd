import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Guard for the proven ads root cause (AdMob 2026-12-23..29):
/// rewarded loaded at init/connectivity but never shown (15,689
/// requests, 0 impressions), fullscreen preload + retry loops, test
/// device in release. These must never come back.
void main() {
  String read(String path) => File(path).readAsStringSync();
  final ads = read('lib/core/services/ads_service.dart');
  final banner = read('lib/core/widgets/banner_ad_widget.dart');
  final native = read('lib/core/widgets/native_ad_widget.dart');
  final home =
      read('lib/features/home/presentation/pages/home_page.dart');
  final pubspec = read('pubspec.yaml');
  final plist = read('ios/Runner/Info.plist');

  test('no test device / test identifiers in release code', () {
    expect(ads.contains('testDeviceIds'), isFalse);
    expect(ads.contains('testIdentifiers'), isFalse);
    expect(ads.contains('33623E67651AAF52AD0AE466F1246351'), isFalse);
  });

  test('init loads nothing; no connectivity reload, no retry loops', () {
    expect(ads.contains('onConnectivityChanged'), isFalse);
    expect(ads.contains('Future.delayed'), isFalse);
    expect(banner.contains('_maxRetries'), isFalse);
    expect(native.contains('_retryAttempts'), isFalse);
    final initBody = ads.substring(
        ads.indexOf('Future<void> init()'), ads.indexOf('_initHuawei'));
    expect(initBody.contains('_loadInterstitial'), isFalse);
    expect(initBody.contains('prepareInterstitial()'), isFalse);
    expect(initBody.contains('prepareAppOpen()'), isFalse);
  });

  test('rewarded loads only from the entry tap and entry is visible', () {
    expect(home.contains('_RewardedHideEntry'), isTrue);
    expect(home.contains('showRewardedAd'), isTrue);
    // Exactly one rewarded load site, inside showRewardedAd.
    expect('RewardedAd.load'.allMatches(ads).length, 1);
    expect(ads.indexOf('RewardedAd.load'),
        greaterThan(ads.indexOf('Future<void> showRewardedAd')));
  });

  test('double-load guards and non-personalized requests', () {
    expect(ads.contains('_interstitialLoading'), isTrue);
    expect(ads.contains('_appOpenLoading'), isTrue);
    expect(ads.contains('_rewardedLoading'), isTrue);
    expect('nonPersonalizedAds: true'.allMatches(ads).length,
        greaterThanOrEqualTo(3));
    expect(banner.contains('nonPersonalizedAds: true'), isTrue);
    expect(native.contains('nonPersonalizedAds: true'), isTrue);
  });

  test('adaptive banner collapses; native is viewport-gated factory', () {
    expect(banner.contains('AnchoredAdaptiveBannerAdSize'), isTrue);
    expect(banner.contains('SizedBox.shrink'), isTrue);
    expect(native.contains('_nearViewport'), isTrue);
    expect(native.contains("factoryId: 'listTile'"), isTrue);
  });

  test('UMP canRequestAds checked; no ATT', () {
    expect(ads.contains('canRequestAds'), isTrue);
    expect(pubspec.contains('app_tracking_transparency'), isFalse);
    expect(plist.contains('NSUserTrackingUsageDescription'), isFalse);
  });

  test('Pro removes all via shared notifier', () {
    final iap = read('lib/core/services/iap_service.dart');
    expect(iap.contains('adsRemovedNotifier'), isTrue);
    expect(iap.contains('factory IapService() => _instance'), isTrue);
    expect(banner.contains('adsRemovedNotifier'), isTrue);
    expect(native.contains('adsRemovedNotifier'), isTrue);
  });

  test('double back to exit stays', () {
    final back = read('lib/core/widgets/double_back_to_close.dart');
    expect(back.contains('PopScope'), isTrue);
    expect(back.contains('pressBackAgainToExit'), isTrue);
  });
}
