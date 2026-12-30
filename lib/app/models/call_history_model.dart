class CallHistoryItem {
  final int id;
  final String name;
  final String number;
  final String status;
  final String notes;
  final int attempts;
  final int durationSec;
  final DateTime? calledAt;

  CallHistoryItem({
    required this.id,
    required this.name,
    required this.number,
    required this.status,
    required this.notes,
    required this.attempts,
    required this.durationSec,
    required this.calledAt,
  });

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toLocal();
    try {
      return DateTime.parse(value.toString()).toLocal();
    } catch (_) {
      return null;
    }
  }

  factory CallHistoryItem.fromJson(Map<String, dynamic> json) {
    final notes = (json['notes'] ?? 'NA').toString().trim();

    return CallHistoryItem(
      id: _toInt(json['id']),
      name: (json['name'] ?? '').toString(),
      number: (json['number'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      notes: notes.isEmpty ? 'NA' : notes,
      attempts: _toInt(json['attempts']),
      durationSec: _toInt(json['duration_sec']),
      calledAt: _toDateTime(json['called_at']),
    );
  }
}
