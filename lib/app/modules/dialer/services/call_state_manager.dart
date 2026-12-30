import 'dart:async';

import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:phone_state/phone_state.dart';

import '../../../models/call_item.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/dialer_service.dart';
import '../controllers/dialer_controller.dart';

class CallStateManager {
  final DialerController controller;
  late final AuthService auth;
  late final DialerService dialer;

  StreamSubscription<PhoneState>? _phoneSub;
  Timer? _nextDialTimer;

  bool _wired = false;
  bool _isDialingInProgress = false;
  bool _callEndedHandled = false;
  DateTime? _callStartAt;
  CallItem? _lastDialedItem;

  CallStateManager(this.controller) {
    auth = Get.find<AuthService>();
    dialer = Get.find<DialerService>();
  }

  void wirePhoneState() {
    if (_wired) return;
    _wired = true;
    _phoneSub = PhoneState.stream.listen(_onPhoneStateChange);
  }

  void dispose() {
    _phoneSub?.cancel();
    _nextDialTimer?.cancel();
    _wired = false;
    _isDialingInProgress = false;
    _callEndedHandled = false;
  }

  Future<void> start() async {
    wirePhoneState();

    if (_isDialingInProgress || controller.isOutcomeSubmitting.value) return;

    if (controller.lastCompleted.value != null) {
      controller.statusText.value = 'Select call outcome';
      return;
    }

    if (controller.queueManager.isEmpty) {
      controller.statusText.value = 'No contacts to dial';
      return;
    }

    final phone = await Permission.phone.request();
    if (!phone.isGranted) {
      controller.statusText.value = 'Phone permission denied';
      return;
    }

    controller.isRunning.value = true;
    controller.isPaused.value = false;
    await _moveNextAndDial();
  }

  void pause() {
    controller.isPaused.value = true;
    _nextDialTimer?.cancel();
  }

  void stop() {
    controller.isRunning.value = false;
    controller.isPaused.value = false;
    _nextDialTimer?.cancel();
    _isDialingInProgress = false;
    auth.resumeLogout();
  }

  Future<void> _moveNextAndDial() async {
    if (_isDialingInProgress) return;
    _isDialingInProgress = true;

    try {
      final qm = controller.queueManager;
      final nextIndex = qm.currentIndex < 0 ? 0 : qm.currentIndex + 1;

      if (nextIndex >= qm.queue.length) {
        controller.isRunning.value = false;
        controller.statusText.value = 'Call list finished';
        return;
      }

      qm.index.value = nextIndex;
      qm.recomputeStats();
      qm.peekNeighbors();
      qm.updateHeader();

      await _dialCurrent();
    } finally {
      _isDialingInProgress = false;
    }
  }

  Future<void> _dialCurrent() async {
    final qm = controller.queueManager;
    final i = qm.currentIndex;

    if (i < 0 || i >= qm.queue.length) return;

    final item = qm.queue[i];
    _lastDialedItem = item;
    _callEndedHandled = false;

    controller.statusText.value =
        'Dialing ${item.displayName ?? item.displayNumber}';
    _callStartAt = DateTime.now();

    try {
      await FlutterPhoneDirectCaller.callNumber(item.displayNumber);
    } catch (_) {}
  }

  Future<void> _onPhoneStateChange(PhoneState event) async {
    if (event.status == PhoneStateStatus.CALL_STARTED) {
      if (_lastDialedItem == null) return;
      _callStartAt = DateTime.now();
      auth.suppressLogout();
      return;
    }

    if (event.status == PhoneStateStatus.CALL_ENDED) {
      if (_callEndedHandled || _lastDialedItem == null) return;
      _callEndedHandled = true;
      auth.resumeLogout();
      _handleCallEnded(event.duration);
    }
  }

  void _handleCallEnded(Duration? osDuration) {
    if (_lastDialedItem == null) return;

    _callStartAt ??= DateTime.now();
    final duration = osDuration ?? DateTime.now().difference(_callStartAt!);

    controller.lastCompleted.value = CallItem(
      displayNumber: _lastDialedItem!.displayNumber,
      displayName: _lastDialedItem!.displayName,
      duration: duration,
    );
    controller.resetOutcomeNotes();

    controller.statusText.value = 'Select call outcome';
    _callStartAt = null;
    _refreshDailyStats();
  }

  static const int nextCallDelaySec = 7;

  void dialNextAfterOutcome() {
    _refreshDailyStats();
    _nextDialTimer?.cancel();

    if (!controller.isRunning.value || controller.isPaused.value) return;

    if (nextCallDelaySec == 0) {
      _moveNextAndDial();
      return;
    }

    controller.statusText.value =
        'Dialing next number in $nextCallDelaySec seconds';

    _nextDialTimer = Timer(Duration(seconds: nextCallDelaySec), () {
      if (!controller.isRunning.value || controller.isPaused.value) return;
      _moveNextAndDial();
    });
  }

  Future<void> _refreshDailyStats() async {
    try {
      final s = await dialer.fetchDailyStats();
      controller.dailyDialed.value = int.tryParse('${s['dialed_today']}') ?? 0;
      controller.dailyConnected.value = int.tryParse('${s['connected']}') ?? 0;
      controller.dailyPending.value = int.tryParse('${s['pending']}') ?? 0;
    } catch (_) {}
  }
}
