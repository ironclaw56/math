import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'ads/ad_config.dart';
import 'services/app_theme.dart';
import 'services/remote_config.dart';
import 'services/app_state.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock the app to portrait orientation as required.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Remote.load();
  runApp(const MathLearningApp());
  Remote.sync();
  _setupNotifications();
  _setupAds();
}

Future<void> _setupAds() async {
  if (!AdConfig.supported) return;
  try {
    // Students ki app hai, is liye sirf G rated ads.
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(maxAdContentRating: MaxAdContentRating.g),
    );
    await MobileAds.instance.initialize();
  } catch (e) {
    debugPrint('Ads setup failed: $e');
  }
}

Future<void> _setupNotifications() async {
  try {
    await NotificationService.init();
    if (await NotificationService.isEnabled()) {
      await NotificationService.scheduleWeekly();
    }
  } catch (e) {
    debugPrint('Notification setup failed: $e');
  }
}

class MathLearningApp extends StatelessWidget {
  const MathLearningApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([AppState.instance, Remote.changes]),
      builder: (context, _) {
        return MaterialApp(
          title: 'Mathematics Learning App',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: AppState.instance.themeMode,
          // No splash screen / artificial delay — opens straight to Home
          // so the app feels instant on launch.
          home: const HomeScreen(),
        );
      },
    );
  }
}
