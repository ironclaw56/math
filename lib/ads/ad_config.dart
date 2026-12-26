import 'package:flutter/foundation.dart';
import '../services/remote_config.dart';

/// Ads ki settings Firebase Remote Config se aati hain.
/// Default IDs Google ke official TEST IDs hain.
/// (AdMob APP ID AndroidManifest.xml mein hai; wo build se hi badalti hai.)
class AdConfig {
  static String get bannerId => Remote.text('banner_ad_id');
  static String get interstitialId => Remote.text('interstitial_ad_id');

  /// Full screen ad ke baad itni der tak dobara full screen ad nahi.
  static Duration get fullScreenCooldown =>
      Duration(minutes: Remote.number('ad_cooldown_minutes'));

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get enabled => supported && Remote.flag('ads_enabled');

  static bool get fullScreenEnabled =>
      enabled && Remote.flag('interstitial_enabled');
}
