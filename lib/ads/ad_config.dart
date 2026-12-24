import 'package:flutter/foundation.dart';

/// Ad IDs. Abhi sab Google ke official TEST IDs hain.
/// Publish karne se pehle inko apni AdMob ad unit IDs se badlen
/// (aur AndroidManifest.xml mein APPLICATION_ID bhi).
class AdConfig {
  static const String bannerId = 'ca-app-pub-3940256099942544/6300978111';

  /// Full screen VIDEO test interstitial.
  static const String interstitialId =
      'ca-app-pub-3940256099942544/8691691433';

  /// Full screen ad ke baad itni der tak dobara full screen ad nahi.
  static const Duration fullScreenCooldown = Duration(minutes: 2);

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
}
