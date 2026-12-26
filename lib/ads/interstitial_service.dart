import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_config.dart';

/// PDF se back aane par full screen video ad, 2 minute ke cooldown ke saath.
class InterstitialService {
  InterstitialService._();
  static final InterstitialService instance = InterstitialService._();

  InterstitialAd? _ad;
  DateTime? _loadedAt;
  DateTime? _lastClosedAt;
  bool _loading = false;
  bool _showing = false;

  bool get _coolingDown =>
      _lastClosedAt != null &&
      DateTime.now().difference(_lastClosedAt!) < AdConfig.fullScreenCooldown;

  /// Jab user PDF page kholta hai tab call hota hai.
  void load() {
    if (!AdConfig.fullScreenEnabled || _loading || _showing) return;
    if (_ad != null) {
      // Loaded ad 1 ghante baad expire ho jata hai.
      if (DateTime.now().difference(_loadedAt!) < const Duration(hours: 1)) {
        return;
      }
      _ad!.dispose();
      _ad = null;
    }
    _loading = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _ad = ad;
          _loadedAt = DateTime.now();
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          debugPrint('Interstitial failed: $error');
        },
      ),
    );
  }

  /// Jab user PDF se back jata hai. Ad ready na ho to kuch nahi hota.
  void showOnExit() {
    final ad = _ad;
    if (!AdConfig.fullScreenEnabled || ad == null || _showing || _coolingDown) {
      return;
    }
    _ad = null;
    _showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _showing = false;
        _lastClosedAt = DateTime.now(); // 2 minute yahan se shuru
        ad.dispose();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _showing = false;
        ad.dispose();
      },
    );
    ad.show();
  }
}
