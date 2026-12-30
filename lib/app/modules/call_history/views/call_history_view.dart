import 'package:dialer_app/core/widget/history/filter_chip.dart' as app;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widget/app_bottom_nav.dart';
import '../../../../core/widget/history/call_tile.dart';
import '../../../../core/services/call_status_registry.dart';
import '../../../models/call_history_model.dart';
import '../controllers/call_history_controller.dart';

class CallHistoryView extends GetView<CallHistoryController> {
  const CallHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
  canPop: false,
  onPopInvokedWithResult: (didPop, result) {
    if (didPop) return;

    Get.offAllNamed(Routes.DIALER);
  },
  child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF101C22)
            : const Color(0xFFF6F7F8),

        /// ---------------- HEADER ----------------
        appBar: AppBar(
          elevation: 0,
          backgroundColor: isDark
              ? const Color(0xCC101C22)
              : const Color(0xCCF6F7F8),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Get.offAllNamed(Routes.DIALER),
          ),
          title: const Text(
            'Call History',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),

        /// ---------------- BODY ----------------
        body: Column(
          children: [
            /// SEARCH (UI only – backend wiring optional)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  /// SEARCH
                  Expanded(
                    child: TextField(
                      onChanged: controller.onSearchChanged, // ✅ CONNECTED
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, size: 14),
                        hintText: 'Search name or number',
                        isDense: true, // ✅ reduce height
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1F2933)
                            : Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 6, // ✅ compact height
                          horizontal: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  /// DATE CHIP
                  Obx(() {
                    final d = controller.selectedDate.value;

                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: d,
                          firstDate: DateTime(2024),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) controller.changeDate(picked);
                      },
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1F2933)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.calendar_today, size: 16),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),

            /// ---------------- FILTER CHIPS (DYNAMIC) ----------------
            SizedBox(
              height: 34,
              child: Obx(() {
                final registry = Get.find<CallStatusRegistry>();
                final selected = controller.selectedStatus.value;
                final chips = ['All', ...registry.statusNames];

                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: chips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    final key = chips[index];
                    final visual = key == 'All' ? null : registry.resolve(key);

                    return app.FilterChip(
                      label: key == 'All' ? 'All' : visual!.label,
                      selected: selected == key,
                      color: visual?.color, // ✅ BACKEND COLOR
                      onTap: () => controller.changeStatus(key),
                    );
                  },
                );
              }),
            ),

            const SizedBox(height: 8),

            /// ---------------- CALL LIST ----------------
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (controller.calls.isEmpty) {
                  return const Center(child: Text('No call history found'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: controller.calls.length,
                  itemBuilder: (context, index) {
                    final CallHistoryItem item = controller.calls[index];
                    return CallTile(row: item);
                  },
                );
              }),
            ),
          ],
        ),

        /// ---------------- BOTTOM NAV ----------------
        bottomNavigationBar: const AppBottomNav(
          currentIndex: 1, // History
        ),
      ),
    );
  }
}
