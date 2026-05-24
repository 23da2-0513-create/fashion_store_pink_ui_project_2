import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class HelpSupportScreen extends StatelessWidget {
  static const routeName = '/help-support';

  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const topics = ['Orders', 'Delivery', 'Returns', 'Payments', 'Account'];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Help & Support')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SupportCard(
                title: 'Common help topics',
                children: [
                  for (final topic in topics)
                    ListTile(
                      leading: const Icon(Icons.help_outline_rounded),
                      title: Text(topic),
                      subtitle: Text('Get help with $topic'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const _SupportCard(
                title: 'Contact support',
                children: [
                  ListTile(
                    leading: Icon(Icons.email_outlined),
                    title: Text('support@fashionstore.lk'),
                    subtitle: Text('Email support placeholder'),
                  ),
                  ListTile(
                    leading: Icon(Icons.phone_outlined),
                    title: Text('+94 77 000 0000'),
                    subtitle: Text('Phone support placeholder'),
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

class _SupportCard extends StatelessWidget {
  const _SupportCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          ...children,
        ],
      ),
    );
  }
}
