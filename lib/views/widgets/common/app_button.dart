import 'package:flutter/material.dart';
class AppButton extends StatelessWidget {
  final String label; final VoidCallback onPressed; final Color? backgroundColor; final Color? foregroundColor; final EdgeInsetsGeometry? padding;
  const AppButton({super.key, required this.label, required this.onPressed, this.backgroundColor, this.foregroundColor, this.padding});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: backgroundColor, foregroundColor: foregroundColor,
        padding: padding ?? const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onPressed, child: Text(label),
    ),
  );
}
