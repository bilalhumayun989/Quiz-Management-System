import 'package:flutter/foundation.dart';

/// Google's sample IDs are intentionally used until the app's real AdMob IDs
/// are supplied. Keep test IDs in development builds to avoid invalid traffic.
class AdIds {
  AdIds._();

  static bool get isNativePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get banner => switch (defaultTargetPlatform) {
        TargetPlatform.android => 'ca-app-pub-3940256099942544/9214589741',
        TargetPlatform.iOS => 'ca-app-pub-3940256099942544/2435281174',
        _ => throw UnsupportedError('AdMob is supported on Android and iOS.'),
      };

  static String get rewarded => switch (defaultTargetPlatform) {
        TargetPlatform.android => 'ca-app-pub-3940256099942544/5224354917',
        TargetPlatform.iOS => 'ca-app-pub-3940256099942544/1712485313',
        _ => throw UnsupportedError('AdMob is supported on Android and iOS.'),
      };
}
