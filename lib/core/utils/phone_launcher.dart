import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the device phone dialer with [phone] pre-filled (not auto-dialed).
Future<void> launchPhoneDialer(BuildContext context, String phone) async {
  final sanitized = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (sanitized.isEmpty) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No phone number available'),
          duration: Duration(seconds: 2),
        ),
      );
    }
    return;
  }

  final uri = Uri(scheme: 'tel', path: sanitized);
  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open phone app for $phone'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open phone app for $phone'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
