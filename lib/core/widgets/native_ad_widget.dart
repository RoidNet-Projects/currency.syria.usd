import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hw;
import '../services/ads_service.dart';
import '../services/iap_service.dart';

/// A native ad slot.
///
/// Instead of loading (and destroying) its own native ad on every mount/dispose
/// cycle — which caused the "ad disappears after scrolling" bug in a ListView —
/// this widget borrows an already-loaded ad from the shared pool kept by
/// [AdsService] and returns it on dispose. Scrolling a slot off-screen and back
/// therefore shows the ad instantly, with no reload.
///
/// If no ad is currently available in the pool, the slot collapses to nothing
/// (no placeholder), which is the desired behavior.
class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({super.key});

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  /// Borrowed from the pool. Not owned — returned on dispose.
  NativeAd? _ad;
  bool _adsRemoved = false;
  bool _isHuawei = false;

  final IapService _iapService = IapService();
  VoidCallback? _poolListener;

  @override
  void initState() {
    super.initState();
    _checkStateAndAcquire();
  }

  Future<void> _checkStateAndAcquire() async {
    final removed = await _iapService.isAdsRemoved();
    final huawei = await _iapService.isHuaweiDevice();
    if (!mounted) return;
    setState(() {
      _adsRemoved = removed;
      _isHuawei = huawei;
    });
    if (removed || huawei) return; // Huawei renders via build(); removed hides.

    // Grab an already-loaded ad immediately if one is waiting.
    _tryAcquire();

    // Otherwise, pick one up the moment the pool finishes preloading.
    _poolListener = () {
      if (mounted && _ad == null) _tryAcquire();
    };
    AdsService().registerNativeAdListener(_poolListener!);
  }

  void _tryAcquire() {
    if (_ad != null) return;
    final ad = AdsService().acquireNativeAd();
    if (ad != null && mounted) {
      setState(() => _ad = ad);
    }
  }

  @override
  void dispose() {
    if (_poolListener != null) {
      AdsService().unregisterNativeAdListener(_poolListener!);
    }
    final ad = _ad;
    _ad = null;
    // Return the ad to the shared pool instead of destroying it, so it can be
    // reused instantly when this (or another) slot scrolls back into view.
    if (ad != null) {
      AdsService().releaseNativeAd(ad);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_adsRemoved) return const SizedBox.shrink();

    if (_isHuawei) {
      // On HMS devices, fall back to a Huawei banner (Petal Ads) in place of
      // native to keep revenue flowing inside the lists.
      return Container(
        height: 100,
        margin: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        child: hw.BannerView(
          adSlotId: AdsService.hwBannerSlotId,
          size: hw.BannerAdSize.s320x100,
          backgroundColor: Colors.transparent,
          refreshDuration: const Duration(seconds: 60),
        ),
      );
    }

    final ad = _ad;
    if (ad != null) {
      return Container(
        width: double.infinity,
        height: 100,
        margin: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        child: AdWidget(ad: ad),
      );
    }
    // No ad available right now — collapse the slot to nothing.
    return const SizedBox.shrink();
  }
}
