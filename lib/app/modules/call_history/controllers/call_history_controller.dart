import 'dart:async' show Timer;
import 'package:get/get.dart';
import '../../../../core/services/dialer_service.dart';
import '../../../models/call_history_model.dart';


class CallHistoryController extends GetxController {
  // Services
  late final DialerService dialer;  

  // UI state
  final isLoading = false.obs;
  final calls = <CallHistoryItem>[].obs; 


  // Filters
  final selectedStatus = 'All'.obs;        // 'All' or backend status key
  final selectedDate = DateTime.now().obs; // date-wise history
  final searchText = ''.obs;  
  Timer? _debounce;
  bool _needsRefetch = false;

  @override
  void onInit() {
    super.onInit();
    dialer = Get.find<DialerService>();
    fetchHistory(); // 🔥 MUST load on screen open
  }

  /// Fetch history from backend with optional filters
  Future<void> fetchHistory() async {
    if (isLoading.value) {
      _needsRefetch = true;
      return;
    }
    try {
      isLoading.value = true;
      _needsRefetch = false;

      final d = selectedDate.value;
final date =
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

      final res = await dialer.fetchCallHistory(
  date: date,
  search: searchText.value.isEmpty ? null : searchText.value,
  status: selectedStatus.value == 'All' ? null : selectedStatus.value,
);

      final list = List<Map<String, dynamic>>.from(res['data'] ?? []);

      final items =
          list.map((e) => CallHistoryItem.fromJson(e)).toList();

      // Apply local status filter (backend-friendly & fast)
      calls.assignAll(items);

    } catch (e) {
      Get.snackbar(
        'History',
        'Failed to load call history',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
      if (_needsRefetch) {
        _needsRefetch = false;
        fetchHistory();
      }
    }
  }

  /// Change status chip
  void changeStatus(String status) {
  _debounce?.cancel();  
  selectedStatus.value = status;
  fetchHistory();
}

  void onSearchChanged(String value) {
  final v = value.trim();

  if (v == searchText.value) return; // ✅ prevent duplicate calls

  searchText.value = v;

  _debounce?.cancel();
  _debounce = Timer(const Duration(milliseconds: 500), () {
    fetchHistory();
  });
}
  /// Change date
void changeDate(DateTime d) {
  _debounce?.cancel();   
  selectedDate.value = d;
  fetchHistory();
}

  @override
  void onClose() {
    _debounce?.cancel();
    super.onClose();
  }
}
