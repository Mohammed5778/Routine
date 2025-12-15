import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:myapp/settings_provider.dart';
import 'package:myapp/notification_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
      ),
      body: ListView(
        children: <Widget>[
          ListTile(
            title: const Text('إدارة الإشعارات'),
            leading: const Icon(Icons.notifications),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificationSettingsScreen()),
              );
            },
          ),
          ListTile(
            title: const Text('المظهر'),
            leading: const Icon(Icons.color_lens),
            onTap: () {
              _showThemeDialog(context);
            },
          ),
          ListTile(
            title: const Text('حول التطبيق'),
            leading: const Icon(Icons.info),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'مدير حياتي',
                applicationVersion: '1.0.0',
                applicationIcon: const Icon(Icons.app_registration),
                children: [
                  const Text('تطبيق يساعدك على تنظيم مهامك اليومية.'),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _showThemeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('اختر المظهر'),
          content: Consumer<SettingsProvider>(
            builder: (context, provider, child) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<ThemeMode>(
                    title: const Text('فاتح'),
                    value: ThemeMode.light,
                    groupValue: provider.themeMode,
                    onChanged: (value) {
                      if (value != null) {
                        provider.setThemeMode(value);
                      }
                      Navigator.pop(context);
                    },
                  ),
                  RadioListTile<ThemeMode>(
                    title: const Text('داكن'),
                    value: ThemeMode.dark,
                    groupValue: provider.themeMode,
                    onChanged: (value) {
                      if (value != null) {
                        provider.setThemeMode(value);
                      }
                      Navigator.pop(context);
                    },
                  ),
                  RadioListTile<ThemeMode>(
                    title: const Text('النظام'),
                    value: ThemeMode.system,
                    groupValue: provider.themeMode,
                    onChanged: (value) {
                      if (value != null) {
                        provider.setThemeMode(value);
                      }
                      Navigator.pop(context);
                    },
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
