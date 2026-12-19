import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../services/notification_service.dart';

/// Settings page: dark mode, offline info and study reminders toggle.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifOn = true;

  @override
  void initState() {
    super.initState();
    NotificationService.isEnabled().then((v) {
      if (mounted) setState(() => _notifOn = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: AnimatedBuilder(
        animation: AppState.instance,
        builder: (context, _) {
          final isDark = AppState.instance.themeMode == ThemeMode.dark;
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Dark Mode'),
                subtitle: const Text('Switch between light and dark theme'),
                value: isDark,
                onChanged: (value) => AppState.instance.toggleDarkMode(value),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: const Text('Offline Support'),
                subtitle: const Text('All content is available offline'),
                trailing: Switch(value: true, onChanged: (_) {}),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined),
                title: const Text('Study Reminders'),
                subtitle: const Text('Two gentle reminders per week'),
                value: _notifOn,
                onChanged: (v) async {
                  setState(() => _notifOn = v);
                  await NotificationService.setEnabled(v);
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
