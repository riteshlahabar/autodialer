import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widget/app_bottom_nav.dart';
import '../controllers/settings_controller.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Get.offAllNamed(Routes.DIALER);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Get.offAllNamed(Routes.DIALER),
          ),
          title: const Text('Settings'),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Column(
            children: [
              _topMessageBanner(),
              Expanded(
                child: Obx(() {
                  if (controller.isProfileLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: controller.formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My Profile',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _field(
                            controller: controller.nameCtrl,
                            label: 'Name',
                            icon: Icons.person_outline,
                            validator: controller.validateName,
                          ),
                          const SizedBox(height: 12),
                          _field(
                            controller: controller.emailCtrl,
                            label: 'Email',
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            validator: controller.validateEmail,
                          ),
                          const SizedBox(height: 12),
                          _field(
                            controller: controller.numberCtrl,
                            label: 'Number',
                            icon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            validator: controller.validateNumber,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: Obx(() {
                              final isLoading =
                                  controller.isSavingProfile.value;
                              return FilledButton(
                                onPressed:
                                    isLoading ? null : controller.saveProfile,
                                child: isLoading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Save Profile'),
                              );
                            }),
                          ),
                          const SizedBox(height: 20),
                          const Divider(),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: controller.togglePasswordPanel,
                              icon: const Icon(Icons.lock_outline),
                              label: const Text('Change Password'),
                            ),
                          ),
                          Obx(() {
                            if (!controller.isPasswordPanelOpen.value) {
                              return const SizedBox.shrink();
                            }

                            return _passwordPanel();
                          }),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: controller.logout,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.logout),
                              label: const Text('Logout'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        bottomNavigationBar: const AppBottomNav(currentIndex: 2),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _topMessageBanner() {
    return Obx(() {
      if (!controller.isTopMessageVisible.value) {
        return const SizedBox.shrink();
      }

      final color = controller.isTopMessageSuccess.value
          ? Colors.green.shade700
          : Colors.red.shade700;

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              controller.isTopMessageSuccess.value
                  ? Icons.check_circle_outline
                  : Icons.error_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    controller.topMessageTitle.value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    controller.topMessageText.value,
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: controller.dismissTopMessage,
              icon: const Icon(Icons.close, color: Colors.white),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      );
    });
  }

  Widget _passwordPanel() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12, bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          _passwordField(
            controller: controller.currentPasswordCtrl,
            label: 'Current Password',
          ),
          const SizedBox(height: 10),
          _passwordField(
            controller: controller.newPasswordCtrl,
            label: 'New Password',
          ),
          const SizedBox(height: 10),
          _passwordField(
            controller: controller.confirmPasswordCtrl,
            label: 'Confirm Password',
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: Obx(() {
              final loading = controller.isChangingPassword.value;
              return FilledButton(
                onPressed: loading ? null : controller.changePassword,
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Update Password'),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
  }) {
    return TextField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        border: const OutlineInputBorder(),
      ),
    );
  }
}
