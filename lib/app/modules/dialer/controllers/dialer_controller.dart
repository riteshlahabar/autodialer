import 'package:dialer_app/app/models/call_item.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../models/call_stats.dart';
import '../../../../core/services/call_status_registry.dart';
import '../../../../core/services/dialer_service.dart';
import '../services/bootstrap_service.dart';
import '../services/call_state_manager.dart';
import '../services/queue_manager.dart';

class DialerController extends GetxController {
  static const defaultOutcomeNotes = 'NA';

  late final QueueManager queueManager;
  late final CallStateManager callState;
  late final BootstrapService bootstrap;
  late final DialerService dialer;

  final isFinished = false.obs;
  final isRunning = false.obs;
  final isPaused = false.obs;
  final isLoading = false.obs;

  final canSelectOutcome = false.obs;
  final isInCallResultPhase = false.obs;

  final stats = const CallStats(total: 0, connected: 0).obs;

  final current = const CallItem(
    displayNumber: '',
    displayName: null,
    duration: Duration.zero,
  ).obs;

  final next = const CallItem(
    displayNumber: '',
    displayName: null,
    duration: Duration.zero,
  ).obs;

  final statusText = ''.obs;
  final navIndex = 0.obs;

  final dailyDialed = 0.obs;
  final dailyConnected = 0.obs;
  final dailyPending = 0.obs;

  final statusOptions = <Map<String, dynamic>>[].obs;

  final completedOutcomes = <Map<String, String>>[].obs;
  final lastCompleted = Rx<CallItem?>(null);
  final isOutcomeSubmitting = false.obs;
  final outcomeNotesController = TextEditingController(
    text: defaultOutcomeNotes,
  );
  final currentCallRawId = Rxn<int>();
  final isCallClosed = false.obs;

  DialerController();

  @override
  void onInit() {
    super.onInit();

    dialer = Get.find<DialerService>();
    queueManager = QueueManager(this);
    callState = CallStateManager(this);
    bootstrap = BootstrapService(this);

    _initialize();
  }

  Future<void> _initialize() async {
    try {
      isLoading.value = true;
      await bootstrap.init();
      await _loadStatuses();
      await queueManager.loadAssignedFromBackend();
      queueManager.updateHeader();
    } catch (_) {
      Get.snackbar(
        'Dialer',
        'Failed to initialize dialer',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadStatuses() async {
    final list = await dialer.fetchCallStatuses();
    final parsed = List<Map<String, dynamic>>.from(list);

    statusOptions.assignAll(parsed);
    Get.find<CallStatusRegistry>().loadFromBackend(parsed);
  }

  @override
  void onClose() {
    callState.dispose();
    bootstrap.dispose();
    outcomeNotesController.dispose();
    super.onClose();
  }

  Future<void> start() => callState.start();
  void stop() => callState.stop();
  void pause() => callState.pause();

  Future<void> nextNumber() => queueManager.nextNumber();
  Future<void> prevNumber() => queueManager.prevNumber();

  void setNav(int idx) => navIndex.value = idx;
  Future<void> logout() => bootstrap.logout();

  int get pending => queueManager.pending;

  String get outcomeNotesText {
    final text = outcomeNotesController.text.trim();
    return text.isEmpty ? defaultOutcomeNotes : text;
  }

  void resetOutcomeNotes() {
    outcomeNotesController.text = defaultOutcomeNotes;
  }

  void onOutcomeSaved() {
    resetOutcomeNotes();
    canSelectOutcome.value = false;
    isInCallResultPhase.value = false;
    callState.dialNextAfterOutcome();
  }
}
