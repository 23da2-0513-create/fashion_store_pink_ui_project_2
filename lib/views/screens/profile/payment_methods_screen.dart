import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class PaymentMethodsScreen extends StatefulWidget {
  static const routeName = '/payment-methods';

  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  String _selected = 'Cash on Delivery';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadDefaultPaymentMethod();
  }

  Future<void> _loadDefaultPaymentMethod() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final value = snapshot.data()?['defaultPaymentMethod']?.toString();
    if (value != null && value.isNotEmpty && mounted) {
      setState(() => _selected = value);
    }
  }

  Future<void> _saveDefault(String value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() {
      _selected = value;
      _isSaving = true;
    });
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email ?? '',
        'defaultPaymentMethod': value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const methods = [
      ('Cash on Delivery', Icons.payments_outlined),
      ('Card Payment', Icons.credit_card_rounded),
      ('Bank Transfer', Icons.account_balance_outlined),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Payment Methods')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final method in methods)
                Card(
                  color: Colors.white,
                  child: ListTile(
                    onTap: () => _saveDefault(method.$1),
                    leading: Icon(method.$2, color: AppColors.primaryDark),
                    title: Text(
                      method.$1,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(method.$1 == 'Cash on Delivery'
                        ? 'Pay when your order arrives'
                        : 'UI ready for future integration'),
                    trailing: Icon(
                      _selected == method.$1
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: _selected == method.$1
                          ? AppColors.primary
                          : AppColors.muted,
                    ),
                  ),
                ),
              if (_isSaving)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
