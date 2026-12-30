import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/auth_service.dart';

class SettingsController extends GetxController {
  SettingsController(this._auth);

  final AuthService _auth;

  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final numberCtrl = TextEditingController();
  final currentPasswordCtrl = TextEditingController();
  final newPasswordCtrl = TextEditingController();
  final confirmPasswordCtrl = TextEditingController();

  final isProfileLoading = false.obs;
  final isSavingProfile = false.obs;
  final isChangingPassword = false.obs;
  final isPasswordPanelOpen = false.obs;
  final isTopMessageVisible = false.obs;
  final topMessageTitle = ''.obs;
  final topMessageText = ''.obs;
  final isTopMessageSuccess = true.obs;

  Timer? _topMessageTimer;

  void _showTopMessage({
    required String title,
    required String message,
    required bool success,
  }) {
    final cleaned = message.replaceAll('\n', ' ').trim();
    final shortMessage = cleaned.isEmpty
        ? 'Done'
        : (cleaned.length > 180 ? '${cleaned.substring(0, 180)}...' : cleaned);

    _topMessageTimer?.cancel();
    topMessageTitle.value = title;
    topMessageText.value = shortMessage;
    isTopMessageSuccess.value = success;
    isTopMessageVisible.value = true;

    _topMessageTimer = Timer(const Duration(seconds: 3), dismissTopMessage);
  }

  void showTopSuccess(String title, String message) {
    _showTopMessage(title: title, message: message, success: true);
  }

  void dismissTopMessage() {
    isTopMessageVisible.value = false;
  }

  void togglePasswordPanel() {
    isPasswordPanelOpen.toggle();
  }

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  Future<void> loadProfile() async {
    isProfileLoading.value = true;
    try {
      await _auth.loadSession();
      final user = await _auth.fetchProfile();
      nameCtrl.text = (user['name'] ?? '').toString();
      emailCtrl.text = (user['email'] ?? '').toString();
      numberCtrl.text = (user['mobile_number'] ?? '').toString();
    } catch (e) {
      _showTopMessage(
        title: 'Profile',
        message: e.toString().replaceFirst('Exception: ', ''),
        success: false,
      );
    } finally {
      isProfileLoading.value = false;
    }
  }

  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter name';
    }
    return null;
  }

  String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter email';
    }
    if (!GetUtils.isEmail(value.trim())) {
      return 'Please enter valid email';
    }
    return null;
  }

  String? validateNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter number';
    }
    return null;
  }

  Future<void> saveProfile() async {
    final form = formKey.currentState;
    if (form == null || !form.validate()) return;

    isSavingProfile.value = true;
    try {
      final user = await _auth.updateProfile(
        name: nameCtrl.text,
        email: emailCtrl.text,
        mobileNumber: numberCtrl.text,
      );

      final updatedName = (user['name'] ?? nameCtrl.text.trim()).toString();
      final updatedEmail = (user['email'] ?? emailCtrl.text.trim()).toString();
      final updatedNumber =
          (user['mobile_number'] ?? numberCtrl.text.trim()).toString();

      nameCtrl.text = updatedName;
      emailCtrl.text = updatedEmail;
      numberCtrl.text = updatedNumber;

      _showTopMessage(
        title: 'Success',
        message: 'Profile updated successfully',
        success: true,
      );
    } catch (e) {
      _showTopMessage(
        title: 'Profile',
        message: e.toString().replaceFirst('Exception: ', ''),
        success: false,
      );
    } finally {
      isSavingProfile.value = false;
    }
  }

  Future<void> changePassword() async {
    final currentPassword = currentPasswordCtrl.text;
    final newPassword = newPasswordCtrl.text;
    final confirmPassword = confirmPasswordCtrl.text;

    if (currentPassword.isEmpty) {
      _showTopMessage(
        title: 'Password',
        message: 'Current password is required',
        success: false,
      );
      return;
    }

    if (newPassword.length < 6) {
      _showTopMessage(
        title: 'Password',
        message: 'New password must be at least 6 characters',
        success: false,
      );
      return;
    }

    if (newPassword != confirmPassword) {
      _showTopMessage(
        title: 'Password',
        message: 'Confirm password does not match',
        success: false,
      );
      return;
    }

    isChangingPassword.value = true;
    try {
      await _auth.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );

      currentPasswordCtrl.clear();
      newPasswordCtrl.clear();
      confirmPasswordCtrl.clear();
      isPasswordPanelOpen.value = false;
      _showTopMessage(
        title: 'Success',
        message: 'Password changed successfully',
        success: true,
      );
    } catch (e) {
      _showTopMessage(
        title: 'Password',
        message: e.toString().replaceFirst('Exception: ', ''),
        success: false,
      );
    } finally {
      isChangingPassword.value = false;
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
      Get.offAllNamed(Routes.LOGIN);
    } catch (e) {
      _showTopMessage(
        title: 'Logout',
        message: e.toString().replaceFirst('Exception: ', ''),
        success: false,
      );
    }
  }

  @override
  void onClose() {
    _topMessageTimer?.cancel();
    nameCtrl.dispose();
    emailCtrl.dispose();
    numberCtrl.dispose();
    currentPasswordCtrl.dispose();
    newPasswordCtrl.dispose();
    confirmPasswordCtrl.dispose();
    super.onClose();
  }
}
