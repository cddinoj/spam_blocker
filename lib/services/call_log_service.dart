import 'package:flutter/services.dart';
import '../models/call_log_entry.dart';

class CallLogService {
  static const _channel = MethodChannel('com.spamblocker.app/call_log');

  Future<List<CallLogEntry>> getRecentCalls({int limit = 50}) async {
    try {
      final result = await _channel.invokeMethod('getRecentCalls', {
        'limit': limit,
      });

      if (result == null) return [];

      final List<dynamic> calls = result as List<dynamic>;
      return calls.map((call) {
        final map = call as Map<dynamic, dynamic>;
        return CallLogEntry(
          id: map['id']?.toString() ?? '',
          number: map['number']?.toString() ?? '',
          name: map['name']?.toString() ?? '',
          type: (map['type'] as num?)?.toInt() ?? 0,
          date: DateTime.fromMillisecondsSinceEpoch(
            (map['date'] as num?)?.toInt() ?? 0,
          ),
          duration: (map['duration'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    } on PlatformException catch (e) {
      print('Failed to get call log: ${e.message}');
      return [];
    }
  }
}