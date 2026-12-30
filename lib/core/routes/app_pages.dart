import 'package:get/get.dart';

import '../../app/modules/call_history/bindings/call_history_binding.dart';
import '../../app/modules/call_history/views/call_history_view.dart';
import '../../app/modules/dialer/bindings/dialer_binding.dart';
import '../../app/modules/dialer/views/dialer_view.dart';
import '../../app/modules/login/bindings/login_binding.dart';
import '../../app/modules/login/views/login_view.dart';
import '../../app/modules/settings/bindings/settings_binding.dart';
import '../../app/modules/settings/views/settings_view.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = <GetPage>[
    GetPage(
      name: Routes.LOGIN,
      page: () => const LoginView(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: Routes.DIALER,
      page: () => const DialerView(),
      binding: DialerBinding(),
    ),
    GetPage(
      name: Routes.CALL_HISTORY,
      page: () => const CallHistoryView(),
      binding: CallHistoryBinding(),
    ),
    GetPage(
      name: Routes.SETTINGS,
      page: () => const SettingsView(),
      binding: SettingsBinding(),
    ),
  ];
}
