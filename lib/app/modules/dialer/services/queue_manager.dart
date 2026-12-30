// services/queue_manager.dart
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:get/get.dart';
import '../../../models/call_item.dart';
import '../../../models/call_stats.dart';
import '../../../../core/services/dialer_service.dart';
import '../controllers/dialer_controller.dart';

class QueueManager {
  final isLoadingNumbers = false.obs;
  final DialerController controller;
  late final DialerService dialer;

  // Internal state (PRIVATE)
  final _queue = <CallItem>[].obs;
  final _index = (-1).obs;
  final _connectedCount = 0.obs; // ✅ ADDED: Was missing!
  String? _assignedSpreadsheetId;
  String? _assignedTabTitle;
  final Map<String, int> rowIndexByNumber = {};
  final List<int> _queueRowIndexes = <int>[];

  QueueManager(this.controller) {
    dialer = Get.find<DialerService>();
  }

  // ✅ PUBLIC GETTERS (Expose private state)
  List<CallItem> get queue => _queue;
  int get currentIndex => _index.value;
  Rx<int> get index => _index; // ✅ ADDED: Reactive getter for setting
  Rx<int> get connectedCount => _connectedCount; // ✅ ADDED: Reactive getter
  List<int> get queueRowIndexes => _queueRowIndexes;
  String? get assignedSpreadsheetId => _assignedSpreadsheetId;
  String? get assignedTabTitle => _assignedTabTitle;
  bool get isEmpty => _queue.isEmpty;

  int get pending {
    final total = _queue.length;
    final progressed = (_index.value + 1).clamp(0, total);
    return (total - progressed).clamp(0, total);
  }

  // ✅ PUBLIC METHODS (Extracted from original)
  Future<void> loadAssignedFromBackend() async {
    isLoadingNumbers.value = true;

    try {        

      final rows = await dialer.fetchAssignedRowsRaw();

      rowIndexByNumber.clear();
      _queueRowIndexes.clear();
      _queue.clear();

      for (final m in rows) {
        final name = (m['name'] ?? '') as String;
        final number = (m['number'] ?? '') as String;
        if (number.trim().isEmpty) continue;

        final rowIndex = (m['rowIndex'] as num?)?.toInt() ?? 0;
        final normalized = normalize(number);
        if (normalized.isEmpty) continue;

        rowIndexByNumber[normalized] = rowIndex;
        _queueRowIndexes.add(rowIndex);

        _queue.add(
          CallItem(
            displayNumber: number,
            displayName: name.isEmpty ? null : name,
            duration: Duration.zero,
          ),
        );
      }

      _connectedCount.value = 0;
      _index.value = -1;

      recomputeStats();
      peekNeighbors();
      updateHeader();      
    } catch (e) {
      Get.snackbar(
        'Dialer',
        'Load failed: $e',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
    } finally {
      isLoadingNumbers.value = false;
    }
  }

  Future<void> nextNumber() async {
    if (_queue.isEmpty) return;
    final n = _index.value + 1;

    if (n >= _queue.length) {
      _finishQueue();
      return;
    }

    _index.value = n;
    recomputeStats();
    peekNeighbors();
    updateHeader();
  }

  Future<void> prevNumber() async {
    if (_queue.isEmpty) return;
    final p = _index.value - 1;
    if (p < 0) {
      controller.statusText.value = 'At beginning';
      return;
    }
    _index.value = p;
    recomputeStats();
    peekNeighbors();
    updateHeader();
  }

  void _finishQueue() {
    controller.isRunning.value = false;
    controller.isPaused.value = false;
    controller.isFinished.value = true;
    controller.statusText.value = 'Call list finished';
    controller.current.value = const CallItem(
      displayNumber: '',
      displayName: null,
    );
    controller.next.value = const CallItem(
      displayNumber: '',
      displayName: null,
    );
    controller.statusText.value = 'Completed ${_queue.length} calls';
    Get.snackbar(
      'Dialer',
      controller.statusText.value,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 3),
    );
  }

  // ✅ PUBLIC METHODS (State update - called from other services)
  void recomputeStats() {
    final total = _queue.length;
    final connected = _index.value + 1;
    controller.stats.value = CallStats(total: total, connected: connected);
  }

  void peekNeighbors() {
    final i = _index.value;
    controller.current.value = (i >= 0 && i < _queue.length)
        ? _queue[i]
        : const CallItem(
            displayNumber: '',
            displayName: null,
            duration: Duration.zero,
          );
    controller.next.value = (i + 1 >= 0 && i + 1 < _queue.length)
        ? _queue[i + 1]
        : const CallItem(
            displayNumber: '',
            displayName: null,
            duration: Duration.zero,
          );
  }

  void updateHeader() {
    if (controller.isInCallResultPhase.value) return;

    if (_queue.isEmpty) {
      controller.statusText.value = 'No contacts to dial';
    } else if (_index.value < 0) {
      controller.statusText.value = 'Ready (${_queue.length} contacts)';
    } else {
      controller.statusText.value =
          'Dialing ${_index.value + 1}/${_queue.length}';
    }
  }

  // ✅ PUBLIC HELPER
  String normalize(String input) {
    try {
      final p = PhoneNumber.parse(input, callerCountry: IsoCode.IN);
      return p.international;
    } catch (_) {
      return input.trim();
    }
  }

  int? getRowIndexForNumber(String number) {
    final normalized = normalize(number);
    return rowIndexByNumber[normalized] ?? rowIndexByNumber[number.trim()];
  }
}
