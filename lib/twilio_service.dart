import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:twilio_flutter/twilio_flutter.dart';

/// Result of sending an SMS via Twilio
class SmsSendResult {
  final bool success;
  final String? messageSid; // Message SID if successful
  final String? error; // Error message if failed

  SmsSendResult({required this.success, this.messageSid, this.error});

  @override
  String toString() =>
      success ? 'Success (SID: $messageSid)' : 'Failed: $error';
}

class TwilioService {
  static TwilioFlutter? _client;

  static Future<void> _initClient() async {
    if (_client != null) return;

    final sid = dotenv.env['TWILIO_ACCOUNT_SID'] ?? '';
    final token = dotenv.env['TWILIO_AUTH_TOKEN'] ?? '';
    final from = dotenv.env['TWILIO_FROM_NUMBER'] ?? '';

    if (sid.isEmpty || token.isEmpty || from.isEmpty) {
      throw Exception('Twilio credentials not configured in .env file');
    }

    _client = TwilioFlutter(
      accountSid: sid,
      authToken: token,
      twilioNumber: from,
    );
  }

  /// Send SMS and return result with status and SID (if successful)
  static Future<SmsSendResult> sendSms(String to, String message) async {
    try {
      await _initClient();
      if (_client == null) {
        return SmsSendResult(
          success: false,
          error: 'Twilio client not initialized',
        );
      }

      final response = await _client!.sendSMS(
        toNumber: to,
        messageBody: message,
      );
      debugPrint('Twilio SMS response: ${response.responseCode}');
      debugPrint('Twilio SMS response: ${response.toString()}');
      // Response is a TwilioResponse object; use toString() to get the response details
      return SmsSendResult(success: true, messageSid: response.toString());
    } catch (e) {
      return SmsSendResult(success: false, error: e.toString());
    }
  }
}
