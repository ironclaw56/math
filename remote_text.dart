import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';

/// Firebase Remote Config se aane wala text. Internet na ho to
/// aakhri saved ya neeche wala default dikhta hai.
class RemoteStrings {
  static const defaults = <String, String>{
    'developer_name': 'Muhammad Usman',
    'developer_email': 'husman11967@gmail.com',
    'title_line1': 'Absolute',
    'title_line2': 'Mathematic',
    'home_tagline': 'Learn  •  Practice  •  Excel',
    'about_text': 'A simple, fast, and clean app for students to study '
        'Mathematics from Class 9 to Class 12. Browse chapters and exercises '
        'for each class, with content designed to be easy to navigate on the '
        'go — even offline.',
  };

  static final changes = ValueNotifier<int>(0);
  static FirebaseRemoteConfig? _rc;

  static String get(String key) {
    final v = _rc?.getString(key) ?? '';
    return v.isEmpty ? defaults[key]! : v;
  }

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 15),
        minimumFetchInterval: const Duration(hours: 1),
      ));
      await rc.setDefaults(defaults);
      _rc = rc;
      changes.value++; // pehle se saved values
      // App khuli ho aur Firebase mein Publish ho to foran update
      rc.onConfigUpdated.listen((_) async {
        await rc.activate();
        changes.value++;
      }, onError: (Object e) => debugPrint('Remote Config: $e'));
      await rc.fetchAndActivate();
      changes.value++;
    } catch (e) {
      debugPrint('Remote Config failed: $e');
    }
  }
}

class RemoteText extends StatelessWidget {
  final String Function() text;
  final TextStyle? style;
  final TextAlign? textAlign;
  const RemoteText(this.text, {super.key, this.style, this.textAlign});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: RemoteStrings.changes,
        builder: (_, __, ___) =>
            Text(text(), style: style, textAlign: textAlign),
      );
}
