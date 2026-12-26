import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_config.dart';
import '../services/remote_config.dart';

/// Banner / half page ad. Ad tabhi load hota hai jab ye widget screen
/// par banta hai, yani jab user us page par aata hai.
class BannerAdBox extends StatefulWidget {
  final AdSize size;

  const BannerAdBox({super.key, this.size = AdSize.banner});

  @override
  State<BannerAdBox> createState() => _BannerAdBoxState();
}

class _BannerAdBoxState extends State<BannerAdBox>
    with AutomaticKeepAliveClientMixin {
  BannerAd? _ad;
  bool _loaded = false;

  // Scroll karne par ad dobara load na ho.
  @override
  bool get wantKeepAlive => true;

  bool _requested = false;

  void _load() {
    if (_requested) return;
    _requested = true;
    _ad = BannerAd(
      adUnitId: AdConfig.bannerId,
      size: widget.size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner failed: $error');
          ad.dispose();
          _ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RemoteBuilder(builder: _buildAd);
  }

  Widget _buildAd(BuildContext context) {
    if (!AdConfig.enabled) return const SizedBox.shrink();
    _load();
    // Jagah pehle se reserve hai taake ad aane par buttons na khisken.
    return Center(
      heightFactor: 1,
      child: SizedBox(
        width: widget.size.width.toDouble(),
        height: widget.size.height.toDouble(),
        child: _loaded && _ad != null ? AdWidget(ad: _ad!) : null,
      ),
    );
  }
}
