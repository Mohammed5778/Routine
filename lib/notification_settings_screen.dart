import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _notificationsEnabled = true;
  String _notificationSound = 'default';
  int _snoozeDuration = 5;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
      _notificationSound = prefs.getString('notificationSound') ?? 'default';
      _snoozeDuration = prefs.getInt('snoozeDuration') ?? 5;
    });
  }

  void _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool('notificationsEnabled', _notificationsEnabled);
    prefs.setString('notificationSound', _notificationSound);
    prefs.setInt('snoozeDuration', _snoozeDuration);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعدادات الإشعارات'),
      ),
      body: ListView(
        children: <Widget>[
          SwitchListTile(
            title: const Text('تمكين الإشعارات'),
            value: _notificationsEnabled,
            onChanged: (value) {
              setState(() {
                _notificationsEnabled = value;
              });
              _saveSettings();
            },
          ),
          ListTile(
            title: const Text('صوت الإشعار'),
            subtitle: Text(_notificationSound),
            onTap: () {
              _showSoundDialog(context);
            },
          ),
          ListTile(
            title: const Text('مدة الغفوة (بالدقائق)'),
            subtitle: Text('$_snoozeDuration دقائق'),
            onTap: () {
              _showSnoozeDialog(context);
            },
          ),
        ],
      ),
    );
  }

  void _showSoundDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('اختر صوت الإشعار'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('افتراضي'),
                leading: Radio<String>(
                  value: 'default',
                  groupValue: _notificationSound,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _notificationSound = value);
                    _saveSettings();
                    Navigator.pop(dialogContext);
                  },
                ),
                onTap: () {
                  setState(() => _notificationSound = 'default');
                  _saveSettings();
                  Navigator.pop(dialogContext);
                },
              ),
              ListTile(
                title: const Text('صوت 1'),
                leading: Radio<String>(
                  value: 'sound1',
                  groupValue: _notificationSound,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _notificationSound = value);
                    _saveSettings();
                    Navigator.pop(dialogContext);
                  },
                ),
                onTap: () {
                  setState(() => _notificationSound = 'sound1');
                  _saveSettings();
                  Navigator.pop(dialogContext);
                },
              ),
              ListTile(
                title: const Text('صوت 2'),
                leading: Radio<String>(
                  value: 'sound2',
                  groupValue: _notificationSound,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _notificationSound = value);
                    _saveSettings();
                    Navigator.pop(dialogContext);
                  },
                ),
                onTap: () {
                  setState(() => _notificationSound = 'sound2');
                  _saveSettings();
                  Navigator.pop(dialogContext);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSnoozeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('اختر مدة الغفوة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('5 دقائق'),
                leading: Radio<int>(
                  value: 5,
                  groupValue: _snoozeDuration,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _snoozeDuration = value);
                    _saveSettings();
                    Navigator.pop(dialogContext);
                  },
                ),
                onTap: () {
                  setState(() => _snoozeDuration = 5);
                  _saveSettings();
                  Navigator.pop(dialogContext);
                },
              ),
              ListTile(
                title: const Text('10 دقائق'),
                leading: Radio<int>(
                  value: 10,
                  groupValue: _snoozeDuration,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _snoozeDuration = value);
                    _saveSettings();
                    Navigator.pop(dialogContext);
                  },
                ),
                onTap: () {
                  setState(() => _snoozeDuration = 10);
                  _saveSettings();
                  Navigator.pop(dialogContext);
                },
              ),
              ListTile(
                title: const Text('15 دقيقة'),
                leading: Radio<int>(
                  value: 15,
                  groupValue: _snoozeDuration,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _snoozeDuration = value);
                    _saveSettings();
                    Navigator.pop(dialogContext);
                  },
                ),
                onTap: () {
                  setState(() => _snoozeDuration = 15);
                  _saveSettings();
                  Navigator.pop(dialogContext);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
