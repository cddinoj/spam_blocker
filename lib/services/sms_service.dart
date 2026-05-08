import 'dart:async';
import 'package:flutter/services.dart';
import '../models/sms_message.dart';

class SmsService {
  static const _channel = MethodChannel('com.spamblocker.app/sms');

  Future<List<SmsMessage>> getRecentMessages({int limit = 50}) async {
    try {
      final result = await _channel.invokeMethod('getRecentMessages', {
        'limit': limit,
      });

      if (result == null) return [];

      final List<dynamic> messages = result as List<dynamic>;
      return messages.map((msg) {
        final map = msg as Map<dynamic, dynamic>;
        return SmsMessage(
          id: map['id']?.toString() ?? '',
          address: map['address']?.toString() ?? '',
          body: map['body']?.toString() ?? '',
          date: DateTime.fromMillisecondsSinceEpoch(
            (map['date'] as num?)?.toInt() ?? 0,
          ),
          isRead: (map['isRead'] as num?)?.toInt() == 1,
          threadId: (map['threadId'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    } on PlatformException catch (e) {
      print('Failed to get SMS: ${e.message}');
      return [];
    }
  }
}