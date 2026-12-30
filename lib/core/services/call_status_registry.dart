import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CallStatusRegistry extends GetxService {
  final _map = <String, StatusVisual>{}.obs;

  /// Load status definitions from backend
  /// Expected format:
  /// [{ name, label, icon, color }]
  void loadFromBackend(List<Map<String, dynamic>> statuses) {
    _map.clear();
    for (final s in statuses) {
      final name = (s['name'] as String).toLowerCase();
      _map[name] = StatusVisual(
        label: s['label'] ?? name,
        icon: _iconFromName(s['icon']),
        color: _colorFromHex(s['color']),
      );
    }
  }

  /// ✅ ADDED: expose all status keys for filters
  List<String> get statusNames => _map.keys.toList();

  /// Resolve a status into its visual representation
  StatusVisual resolve(String status) {
    return _map[status.toLowerCase()] ??
        const StatusVisual(
          label: 'Unknown',
          icon: Icons.call,
          color: Colors.grey,
        );
  }

  // ---------------- helpers ----------------

  IconData _iconFromName(String? name) {
    switch (name) {
      case 'call_made':
        return Icons.call_made;
      case 'call_missed':
        return Icons.call_missed;
      case 'phone_paused':
        return Icons.phone_paused;
      case 'phone_disabled':
        return Icons.phone_disabled;
      case 'handshake':
        return Icons.handshake;
      default:
        return Icons.call;
    }
  }

  Color _colorFromHex(String? hex) {
    if (hex == null || hex.isEmpty) return Colors.grey;
    return Color(int.parse(hex.replaceFirst('#', '0xFF')));
  }
}

class StatusVisual {
  final String label;
  final IconData icon;
  final Color color;

  const StatusVisual({
    required this.label,
    required this.icon,
    required this.color,
  });

  /// Background color for badges / chips
  Color get badgeBg => color.withValues(alpha: 0.15);
}
