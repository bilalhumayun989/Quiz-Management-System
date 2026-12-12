import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_ids.dart';

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key, this.horizontalMargin = 12});

  final double horizontalMargin;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_requested && AdIds.isNativePlatform) {
      _requested = true;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      await AdIds.initialize();
      if (!mounted) return;
      final availableWidth = (MediaQuery.sizeOf(context).width -
              widget.horizontalMargin * 2)
          .truncate();
      if (defaultTargetPlatform == TargetPlatform.android &&
          availableWidth < AdSize.banner.width) {
        debugPrint('Banner ad skipped: device is narrower than 320 logical pixels.');
        return;
      }
      final size = defaultTargetPlatform == TargetPlatform.android
          ? AdSize.banner
          : await AdSize
              .getCurrentOrientationAnchoredAdaptiveBannerAdSize(
                availableWidth,
              );
      if (!mounted || size == null) return;

      final ad = BannerAd(
        adUnitId: AdIds.banner,
        size: size,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (loadedAd) {
            if (!mounted) {
              loadedAd.dispose();
              return;
            }
            setState(() => _ad = loadedAd as BannerAd);
          },
          onAdFailedToLoad: (failedAd, error) {
            failedAd.dispose();
            debugPrint('Banner ad failed to load: $error');
          },
        ),
      );
      ad.load();
    } catch (error) {
      debugPrint('Banner ad initialization failed: $error');
    }
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!AdIds.isNativePlatform || ad == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.horizontalMargin),
      child: SizedBox(
        width: double.infinity,
        height: ad.size.height.toDouble(),
        child: Center(
          child: SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: AdWidget(ad: ad),
          ),
        ),
      ),
    );
  }
}
