import 'package:get/get.dart';

import '../../../../core/services/api_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/call_status_registry.dart';
import '../../../../core/services/dialer_service.dart';
import '../controllers/dialer_controller.dart';

class DialerBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ApiService>()) {
      Get.put<ApiService>(
        ApiService(),
        permanent: true,
      );
    }

    if (!Get.isRegistered<AuthService>()) {
      Get.put<AuthService>(
        AuthService(Get.find<ApiService>()),
        permanent: true,
      );
    }

    if (!Get.isRegistered<DialerService>()) {
      final api = Get.find<ApiService>();
      Get.put<DialerService>(
        DialerService(api.http),
        permanent: true,
      );
    }

    if (!Get.isRegistered<CallStatusRegistry>()) {
      Get.put<CallStatusRegistry>(
        CallStatusRegistry(),
        permanent: true,
      );
    }

    Get.lazyPut<DialerController>(
      () => DialerController(),
      fenix: true,
    );
  }
}
