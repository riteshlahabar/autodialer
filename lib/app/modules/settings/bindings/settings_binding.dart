import 'package:get/get.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/services/auth_service.dart';

import '../controllers/settings_controller.dart';

class SettingsBinding extends Bindings {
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

    Get.lazyPut<SettingsController>(
      () => SettingsController(Get.find<AuthService>()),
    );
  }
}
