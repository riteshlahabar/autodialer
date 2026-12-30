class OfflineAction {
  final String type; // e.g. 'SAVE_OUTCOME'
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  OfflineAction({
    required this.type,
    required this.payload,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'type': type,
    'payload': payload,
    'createdAt': createdAt.toIso8601String(),
  };

  factory OfflineAction.fromJson(Map<String, dynamic> json) {
    return OfflineAction(
      type: json['type'],
      payload: Map<String, dynamic>.from(json['payload']),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}
