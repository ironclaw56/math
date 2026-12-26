import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Firebase Remote Config. Internet na ho to aakhri saved value,
/// warna neeche wala default istemal hota hai.
class Remote {
  // google-services.json se (ye password nahi hai)
  static const _options = FirebaseOptions(
    apiKey: 'AIzaSyD8Zd90dSjV44YtksO2Sml-W1ex5-JrfMI',
    appId: '1:759961362326:android:1bfa5d6716367d294787b7',
    messagingSenderId: '759961362326',
    projectId: 'math-app-8c6f0',
    storageBucket: 'math-app-8c6f0.firebasestorage.app',
  );

  static const defaults = <String, dynamic>{
    'developer_name': 'Muhammad Usman',
    'developer_email': 'husman11967@gmail.com',
    'title_line1': 'Absolute',
    'title_line2': 'Mathematic',
    'home_tagline': 'Learn  •  Practice  •  Excel',
    'about_text': 'A simple, fast, and clean app for students to study '
        'Mathematics from Class 9 to Class 12. Browse chapters and exercises '
        'for each class, with content designed to be easy to navigate on the '
        'go — even offline.',
    'primary_color': '#1565C0',
    'announcement_title': '',
    'announcement_text': '',
    'announcement_link': '',
    'ads_enabled': true,
    'interstitial_enabled': true,
    'ad_cooldown_minutes': 2,
    'banner_ad_id': 'ca-app-pub-3940256099942544/6300978111',
    'interstitial_ad_id': 'ca-app-pub-3940256099942544/8691691433',
    'share_link': 'https://www.youtube.com/@AbsoluteMathematic',
    'home_cards': '[]',
    'formulas': '[]',
    'book_class9': '',
    'book_class10': '',
    'book_class11': '',
    'book_class12': '',
  };

  /// Jab bhi nayi values aati hain ye barhta hai aur screens update hoti hain.
  static final changes = ValueNotifier<int>(0);
  static FirebaseRemoteConfig? _rc;

  static String text(String key) {
    final v = _rc?.getString(key) ?? '';
    return v.isEmpty ? '${defaults[key]}' : v;
  }

  static bool flag(String key) => _rc?.getBool(key) ?? defaults[key] as bool;

  static int number(String key) => _rc?.getInt(key) ?? defaults[key] as int;

  /// JSON list; ghalat JSON ho to khali list (app crash nahi hoti).
  static List<Map<String, dynamic>> list(String key) {
    try {
      return (json.decode(text(key)) as List)
          .whereType<Map<String, dynamic>>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Color get primaryColor {
    final hex = text('primary_color').replaceAll('#', '').trim();
    final v = hex.length == 6 ? int.tryParse(hex, radix: 16) : null;
    return Color(0xFF000000 | (v ?? 0x1565C0));
  }

  static Future<void> openLink(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Link failed: $e');
    }
  }

  /// Phone par saved values (foran, internet ke bina).
  static Future<void> load() async {
    try {
      await Firebase.initializeApp(options: _options);
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 15),
        minimumFetchInterval: const Duration(hours: 1),
      ));
      await rc.setDefaults(defaults);
      _rc = rc;
    } catch (e) {
      debugPrint('Remote Config failed: $e');
    }
  }

  /// Firebase se nayi values, aur app khuli ho to live update.
  static Future<void> sync() async {
    final rc = _rc;
    if (rc == null) return;
    try {
      rc.onConfigUpdated.listen((_) async {
        await rc.activate();
        changes.value++;
      }, onError: (Object e) => debugPrint('Remote Config: $e'));
      await rc.fetchAndActivate();
      changes.value++;
    } catch (e) {
      debugPrint('Remote Config fetch failed: $e');
    }
  }
}

/// [builder] ko Firebase update par dobara chalata hai.
class RemoteBuilder extends StatelessWidget {
  final WidgetBuilder builder;
  const RemoteBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Remote.changes,
        builder: (context, _, __) => builder(context),
      );
}
