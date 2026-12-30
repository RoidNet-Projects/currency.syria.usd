import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hw;
import '../services/ads_service.dart';
import '../services/iap_service.dart';

/// Native ad slot that loads only when it is near the viewport.
/// Before: every slot in every tab loaded in initState and retried 5x
/// (AdMob native: 49,362 requests / 724 impressions in 7 days).
/// Renders through the app's own "listTile" factory (MediaView + Ad
/// badge) on Android and iOS. Collapses when unfilled or Pro.
class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({super.key});
  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget> {
  NativeAd? _ad;
  bool _loaded = false;
  bool _loading = false;
  bool _attempted = false;
  bool _retried = false;
  bool? _isHuawei;
  ScrollPosition? _scrollPosition;
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    IapService().adsRemovedNotifier.addListener(_onRemovedChanged);
    AdsService().isHuaweiPath().then((v) {
      if (mounted) setState(() => _isHuawei = v);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeLoad());
  }

  void _onRemovedChanged() {
    if (IapService().adsRemovedCached) {
      _retryTimer?.cancel();
      _ad?.dispose();
      _ad = null;
      if (mounted) setState(() => _loaded = false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _scrollPosition) {
      _scrollPosition?.removeListener(_maybeLoad);
      _scrollPosition = position;
      _scrollPosition?.addListener(_maybeLoad);
    }
  }

  @override
  void dispose() {
    IapService().adsRemovedNotifier.removeListener(_onRemovedChanged);
    _scrollPosition?.removeListener(_maybeLoad);
    _retryTimer?.cancel();
    _ad?.dispose();
    super.dispose();
  }

  bool get _nearViewport {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final origin = box.localToGlobal(Offset.zero);
    final size = MediaQuery.of(context).size;
    // On the visible tab (not a neighbouring TabBarView page) and within
    // one screen below the fold (or already visible).
    return origin.dx > -size.width * 0.5 &&
        origin.dx < size.width * 0.9 &&
        origin.dy < size.height * 1.2 &&
        origin.dy > -400;
  }

  void _maybeLoad() {
    if (!mounted || _attempted || _loading || _loaded) return;
    if (IapService().adsRemovedCached || _isHuawei == true) return;
    if (_nearViewport) {
      _attempted = true;
      _load();
    }
  }

  void _load() {
    if (_loading || _loaded || IapService().adsRemovedCached) return;
    _loading = true;
    debugPrint('ADS_LOAD_START format=native');
    _ad = NativeAd(
      adUnitId: AdsService.nativeAdUnitId,
      factoryId: 'listTile',
      request: const AdRequest(nonPersonalizedAds: true),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          _loading = false;
          debugPrint('ADS_LOADED format=native');
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          _loading = false;
          ad.dispose();
          _ad = null;
          debugPrint('ADS_FAILED format=native code=${error.code}');
          if (mounted) setState(() => _loaded = false);
          if (!_retried && !IapService().adsRemovedCached) {
            _retried = true;
            _retryTimer = Timer(const Duration(seconds: 90), () {
              if (mounted && _nearViewport) _load();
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
    if (_loaded && _ad != null) {
      return Container(
        width: double.infinity,
        height: 260,
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: AdWidget(ad: _ad!),
      );
    }
    // Keep a 1px anchor so viewport distance can be measured; no blank
    // reserved box is shown to the user.
    return const SizedBox(height: 1);
  }
}
