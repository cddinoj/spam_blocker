class CallLogEntry {
  final String id;
  final String number;
  final String name;
  final int type; // 1 = incoming, 2 = outgoing, 3 = missed
  final DateTime date;
  final int duration;

  CallLogEntry({
    required this.id,
    required this.number,
    required this.name,
    required this.type,
    required this.date,
    required this.duration,
  });

  String get formattedDate {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  String get callTypeLabel {
    switch (type) {
      case 1:
        return 'Incoming';
      case 2:
        return 'Outgoing';
      case 3:
        return 'Missed';
      default:
        return 'Unknown';
    }
  }

  String get durationFormatted {
    if (duration == 0) return '';
    final minutes = duration ~/ 60;
    final seconds = duration % 60;
    if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }
}