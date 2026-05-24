import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  static const routeName = '/settings';

  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;
  bool _darkMode = false;
  String _language = 'English';

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SettingsCard(
                children: [
                  SwitchListTile(
                    value: _notifications,
                    activeThumbColor: AppColors.primary,
                    onChanged: (value) =>
                        setState(() => _notifications = value),
                    title: const Text('Notifications'),
                    subtitle: const Text('Receive order and offer updates'),
                  ),
                  SwitchListTile(
                    value: _darkMode,
                    activeThumbColor: AppColors.primary,
                    onChanged: (value) => setState(() => _darkMode = value),
                    title: const Text('Dark mode'),
                    subtitle: const Text('UI only for future theme support'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.language_outlined),
                    title: const Text('App language'),
                    subtitle: Text(_language),
                    trailing: DropdownButton<String>(
                      value: _language,
                      items: const [
                        DropdownMenuItem(value: 'English', child: Text('English')),
                        DropdownMenuItem(value: 'Tamil', child: Text('Tamil')),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _language = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _SettingsCard(
                children: [
                  ListTile(
                    leading: const Icon(Icons.account_circle_outlined),
                    title: const Text('Account information'),
                    subtitle: Text(user?.email ?? 'No email available'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}
