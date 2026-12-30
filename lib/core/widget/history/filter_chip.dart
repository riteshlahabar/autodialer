import 'package:flutter/material.dart';

class FilterChip extends StatelessWidget {
  const FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color, // ✅ NEW
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color; // ✅ status color from backend

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final bg = selected
        ? (color ?? cs.primary).withValues(alpha: 0.18)
        : (color ?? cs.secondaryContainer).withValues(alpha: 0.10);

    final fg = color ?? cs.onSurface;

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: color ?? cs.outlineVariant,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: fg,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}
