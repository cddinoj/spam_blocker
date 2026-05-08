import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class ReportService {
  static const _channel = MethodChannel('com.spamblocker.app/sms_send');

  /// Reports a call as spam by sending SMS to 1909
  Future<bool> reportCallAsSpam(String phoneNumber) async {
    final now = DateTime.now();
    final dateStr = DateFormat('dd/MM/yy').format(now);
    final message = 'unsolicited commercial call from $phoneNumber, $dateStr';

    return await _sendTo1909(message);
  }

  /// Reports an SMS as spam by sending SMS to 1909
  Future<bool> reportSmsAsSpam(String phoneNumber) async {
    final now = DateTime.now();
    final dateStr = DateFormat('dd/MM/yy').format(now);
    final message = 'unsolicited commercial SMS from $phoneNumber, $dateStr';

    return await _sendTo1909(message);
  }

  Future<bool> _sendTo1909(String message) async {
    try {
      final result = await _channel.invokeMethod('sendSms', {
        'phoneNumber': '1909',
        'message': message,
      });
      return result == true;
    } on PlatformException catch (e) {
      print('Failed to send SMS: ${e.message}');
      return false;
    }
  }
}