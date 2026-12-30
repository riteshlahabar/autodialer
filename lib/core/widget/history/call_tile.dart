import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/models/call_history_model.dart';
import '../../../app/modules/call_history/controllers/call_history_controller.dart';
import '../../services/call_status_registry.dart';
import '../../services/dialer_service.dart';

class CallTile extends StatelessWidget {
  const CallTile({super.key, required this.row});
  final CallHistoryItem row;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final visual = Get.find<CallStatusRegistry>().resolve(row.status);
    final notes = row.notes.trim().isEmpty ? 'NA' : row.notes.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 8), // ✅ reduced gap
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8), // ✅ compact
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF0F0F0F)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          if (Theme.of(context).brightness == Brightness.light)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// ───────────── ROW 1 : NAME + STATUS ─────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  row.name.isNotEmpty ? row.name : row.number,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
              ),

              /// STATUS BADGE (RIGHT)
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => _showStatusPicker(context, row),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: visual.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    visual.label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: visual.color,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          /// ───────────── ROW 2 : NUMBER | TIME | DURATION ─────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  row.number,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                _formatTime(row.calledAt),
                style: TextStyle(
                  fontSize: 11.5,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _formatDuration(row.durationSec),
                style: TextStyle(
                  fontSize: 11.5,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.sticky_note_2_outlined,
                  size: 14,
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    notes,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => _showNotesEditor(context, row),
                  child: Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: cs.primary.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Icon(
                      Icons.edit_outlined,
                      size: 15,
                      color: cs.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ───────── HELPERS ─────────

  String _formatTime(DateTime? dt) {
  if (dt == null) return '';
  return DateFormat('hh:mm a').format(dt.toLocal());
}

  String _formatDuration(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m}m ${s}s';
  }

  void _showStatusPicker(BuildContext context, CallHistoryItem row) {
    final registry = Get.find<CallStatusRegistry>();
    final statuses = registry.statusNames;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: statuses.map((s) {
            final v = registry.resolve(s);
            return ListTile(
              dense: true,
              leading: Icon(v.icon, color: v.color),
              title: Text(v.label),
              onTap: () async {
                Navigator.pop(context);

                await Get.find<DialerService>().postCallStatus(
                  rawDataId: row.id,
                  status: s,
                  notes: row.notes,
                );

                Get.find<CallHistoryController>().fetchHistory();
              },
            );
          }).toList(),
        );
      },
    );
  }

  Future<void> _showNotesEditor(
    BuildContext context,
    CallHistoryItem row,
  ) async {
    final initialNotes = row.notes.trim().isEmpty ? 'NA' : row.notes.trim();

    final updatedNotes = await showDialog<String>(
      context: context,
      builder: (_) => _NotesEditorDialog(initialNotes: initialNotes),
    );

    if (updatedNotes == null) return;

    try {
      await Get.find<DialerService>().updateCallHistoryNotes(
        rawDataId: row.id,
        notes: updatedNotes,
      );
      Get.find<CallHistoryController>().fetchHistory();
      Get.snackbar(
        'Notes',
        'Notes updated successfully',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {
      Get.snackbar(
        'Notes',
        'Failed to update notes',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}

class _NotesEditorDialog extends StatefulWidget {
  const _NotesEditorDialog({required this.initialNotes});

  final String initialNotes;

  @override
  State<_NotesEditorDialog> createState() => _NotesEditorDialogState();
}

class _NotesEditorDialogState extends State<_NotesEditorDialog> {
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(text: widget.initialNotes);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Notes'),
      content: TextField(
        controller: _notesController,
        autofocus: true,
        minLines: 3,
        maxLines: 5,
        textInputAction: TextInputAction.newline,
        onTap: () {
          if (_notesController.text.trim().toUpperCase() == 'NA') {
            _notesController.clear();
          }
        },
        decoration: const InputDecoration(
          labelText: 'Notes',
          hintText: 'NA',
          border: OutlineInputBorder(),
          isDense: true,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_notesController.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
