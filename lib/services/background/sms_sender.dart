import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class SMSSender {
  // Send SMS using system SMS app (SAFE METHOD)
  Future<void> _sendMessage(
      String phoneNumber,
      String message,
      ) async {
    try {
      final Uri smsUri = Uri.parse(
        "sms:$phoneNumber?body=${Uri.encodeComponent(message)}",
      );

      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri);
        if (kDebugMode) {
          debugPrint("SMS intent opened for $phoneNumber");
        }
      } else {
        if (kDebugMode) {
          debugPrint("Could not open SMS app");
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint("Failed to send SMS intent");
        debugPrint(e.toString());
      }
    }
  }

  // Send to multiple recipients
  Future<void> sendAndNavigate(
      BuildContext context,
      String message,
      List<String> recipients,
      ) async {
    try {
      for (String recipient in recipients) {
        await _sendMessage(recipient, message);
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("SMS app opened for emergency messages"),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Failed to open SMS app"),
          ),
        );
      }
    }
  }
}