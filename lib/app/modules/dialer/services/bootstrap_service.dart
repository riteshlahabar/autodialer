import 'package:get/get.dart';

import '../../../../core/services/auth_service.dart';
import '../../../../core/services/dialer_service.dart';
import '../controllers/dialer_controller.dart';

class BootstrapService {
  final DialerController controller;
  late final AuthService auth;
  late final DialerService dialer;

  BootstrapService(this.controller) {
    auth = Get.find<AuthService>();
    dialer = Get.find<DialerService>();
  }

  Future<void> init() async {
    await auth.loadSession();
    await _refreshDailyStats();
  }

  Future<void> _refreshDailyStats() async {
    try {
      final s = await dialer.fetchDailyStats();
      controller.dailyDialed.value = int.tryParse('${s['dialed_today']}') ?? 0;
      controller.dailyConnected.value = int.tryParse('${s['connected']}') ?? 0;
      controller.dailyPending.value = int.tryParse('${s['pending']}') ?? 0;
    } catch (_) {}
  }

  Future<void> logout() async {
    try {
      controller.isRunning.value = false;
      controller.isPaused.value = false;
      await auth.signOut();
      Get.offAllNamed('/login');
    } catch (e) {
      Get.snackbar(
        'Logout',
        'Failed to logout: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void dispose() {
    auth.resumeLogout();
  }
}
