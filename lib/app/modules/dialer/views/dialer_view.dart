import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/call_status_registry.dart';
import '../../../../core/services/dialer_service.dart';
import '../../../../core/tiles/current_call_tile.dart';
import '../../../../core/widget/app_bottom_nav.dart';
import '../../../../core/widget/stat_card.dart';
import '../controllers/dialer_controller.dart';

class DialerView extends GetView<DialerController> {
  const DialerView({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final shouldLogout = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Logout'),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Logout'),
              ),
            ],
          ),
        );

        if (shouldLogout == true) {
          controller.logout();
        }
      },
      child: Scaffold(
        backgroundColor: cs.surface,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          centerTitle: true,
          backgroundColor: cs.surface,
          surfaceTintColor: Colors.transparent,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/logo.png', height: 28),
              const SizedBox(width: 8),
              Text(
                'Turnkey Dialer',
                style: TextStyle(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Logout',
              onPressed: controller.logout,
              icon: Transform.rotate(
                angle: -math.pi / 2,
                child: const Icon(Icons.logout_rounded),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Obx(() {
            if (controller.isLoading.value ||
                controller.queueManager.isLoadingNumbers.value) {
              return const Center(child: CircularProgressIndicator());
            }

            final nxt = controller.next.value;
            final statuses = controller.statusOptions;
            final registry = Get.find<CallStatusRegistry>();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (controller.statusText.value.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: cs.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          controller.statusText.value,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: cs.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          label: 'Dialed',
                          value: '${controller.dailyDialed.value}',
                          valueColor: cs.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'Connected',
                          value: '${controller.dailyConnected.value}',
                          valueColor: cs.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'Pending',
                          value: '${controller.dailyPending.value}',
                          valueColor: cs.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (controller.queueManager.queue.isNotEmpty)
                    CurrentCallTile(
                      name: nxt.displayName,
                      number: nxt.displayNumber,
                      duration: _format(nxt.duration),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: Text('No numbers assigned')),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: controller.isRunning.value
                              ? null
                              : controller.start,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Start'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: controller.isRunning.value
                              ? controller.stop
                              : null,
                          icon: const Icon(Icons.stop),
                          label: const Text('Stop'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Select Call Outcome for',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: cs.onSurface,
                    ),
                  ),
                  Obx(() {
                    final item = controller.lastCompleted.value;
                    if (item == null) return const SizedBox.shrink();

                    return Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${item.displayName ?? 'Customer'} • ${item.displayNumber}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 6),
                  if (controller.lastCompleted.value != null) ...[
                    TextField(
                      controller: controller.outcomeNotesController,
                      minLines: 2,
                      maxLines: 4,
                      textInputAction: TextInputAction.newline,
                      onTap: () {
                        if (controller.outcomeNotesController.text
                                .trim()
                                .toUpperCase() ==
                            DialerController.defaultOutcomeNotes) {
                          controller.outcomeNotesController.clear();
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Notes',
                        hintText: DialerController.defaultOutcomeNotes,
                        isDense: true,
                        filled: true,
                        fillColor: cs.surfaceContainerHighest.withValues(
                          alpha: 0.35,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (statuses.isEmpty)
                    Center(
                      child: Text(
                        'No statuses available',
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 6,
                            childAspectRatio: 3.8,
                          ),
                      itemCount: statuses.length,
                      itemBuilder: (context, index) {
                        final status = statuses[index];
                        final name = status['name'] as String;
                        final visual = registry.resolve(name);

                        return OutlinedButton.icon(
                          onPressed: controller.isOutcomeSubmitting.value
                              ? null
                              : () => _handleStatusSelection(name),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: visual.color,
                            side: BorderSide(color: visual.color),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                          ),
                          icon: Icon(
                            visual.icon,
                            size: 14,
                            color: visual.color,
                          ),
                          label: Text(
                            visual.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          }),
        ),
        bottomNavigationBar: const AppBottomNav(currentIndex: 0),
      ),
    );
  }

  Future<void> _handleStatusSelection(String statusName) async {
    final cur = controller.lastCompleted.value;
    if (cur == null) {
      Get.snackbar(
        'Call not finished',
        'Please complete a call before selecting outcome',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (controller.isOutcomeSubmitting.value) return;

    controller.isOutcomeSubmitting.value = true;
    try {
      final rawDataId = controller.queueManager.getRowIndexForNumber(
        cur.displayNumber,
      );

      if (rawDataId == null) {
        throw Exception('Raw data not found');
      }

      await Get.find<DialerService>().postCallStatus(
        rawDataId: rawDataId,
        status: statusName,
        notes: controller.outcomeNotesText,
        durationSec: cur.duration.inSeconds,
        endedAt: DateTime.now(),
      );

      Get.closeAllSnackbars();
      Get.snackbar(
        'Success',
        'Outcome updated successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );

      controller.lastCompleted.value = null;
      controller.isOutcomeSubmitting.value = false;
      controller.onOutcomeSaved();
    } catch (_) {
      controller.isOutcomeSubmitting.value = false;
      Get.snackbar(
        'Error',
        'Failed to update outcome',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  String _format(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }
}
