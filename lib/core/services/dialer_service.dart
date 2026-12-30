// lib/data/services/dialer_service.dart
import 'package:dialer_app/app/models/daily_summary.dart';
import 'package:dio/dio.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import '../../app/models/contact.dart';

class DialerService {
  DialerService(this._http, {this.defaultRegion = IsoCode.IN});

  final Dio _http;
  final IsoCode defaultRegion;

  int _asInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    final asString = value.toString().trim();
    if (asString.isEmpty) return fallback;
    final asInt = int.tryParse(asString);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(asString);
    return asDouble?.toInt() ?? fallback;
  }

  int _pickInt(Map<String, dynamic> source, List<String> keys, {int fallback = 0}) {
    for (final key in keys) {
      if (source.containsKey(key) && source[key] != null) {
        return _asInt(source[key], fallback: fallback);
      }
    }
    return fallback;
  }

  // Optional normalization to keep consistent phone format
  String normalize(String input) {
    try {
      final p = PhoneNumber.parse(input, callerCountry: defaultRegion);
      return p.international; // or p.e164 if desired
    } catch (_) {
      return input.trim();
    }
  }

  // Fetch assigned spreadsheet tab rows for the authenticated user (contacts only)
  // Server returns only blank-status rows when only_blank=true, in deterministic row order.
  Future<List<Contact>> fetchAssignedRowsAsContacts({
    int? rowsLimit,
    bool onlyBlank = true,
  }) async {
    final res = await _http.get(
      '/sheets/rows/assigned',
      queryParameters: {'only_blank': onlyBlank},
      options: Options(headers: const {'Accept': 'application/json'}),
    );
    if (res.statusCode == 200 &&
        res.data is Map &&
        (res.data['data'] is List)) {
      final List list = res.data['data'] as List;
      return list.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        final name = (m['name'] ?? '') as String;
        final number = (m['number'] ?? '') as String;
        return Contact(name: name, phone: number);
      }).toList();
    }
    return <Contact>[];
  }

  // Fetch assigned rows with all raw fields (rowIndex, name, number, status)
  Future<List<Map<String, dynamic>>> fetchAssignedRowsRaw({
    int? rowsLimit,
    bool onlyBlank = true,
  }) async {
    final res = await _http.get(
      '/sheets/rows/assigned',
      queryParameters: {'only_blank': onlyBlank},
      options: Options(headers: const {'Accept': 'application/json'}),
    );
    if (res.statusCode == 200 &&
        res.data is Map &&
        (res.data['data'] is List)) {
      return List<Map<String, dynamic>>.from(
        (res.data['data'] as List).map(
          (e) => Map<String, dynamic>.from(e as Map),
        ),
      );
    }
    return <Map<String, dynamic>>[];
  }

  // Fetch assigned rows with meta included (spreadsheet_id, tab_title, etc.)
  Future<Map<String, dynamic>> fetchAssignedRowsBundle({
    int? rowsLimit,
    bool onlyBlank = true,
  }) async {
    final res = await _http.get(
      '/sheets/rows/assigned',
      queryParameters: {'only_blank': onlyBlank},
      options: Options(headers: const {'Accept': 'application/json'}),
    );

    if (res.statusCode == 200 && res.data is Map) {
      final map = Map<String, dynamic>.from(res.data as Map);
      final dataList = List<Map<String, dynamic>>.from(
        (map['data'] as List? ?? const []),
      );
      final metaMap = Map<String, dynamic>.from(
        (map['meta'] as Map? ?? const {}),
      );
      return {'data': dataList, 'meta': metaMap};
    }

    return {'data': <Map<String, dynamic>>[], 'meta': <String, dynamic>{}};
  }

  // Report call result so backend updates status and daily counters
  // Endpoint expects spreadsheet_id, tab_title, row_index, status, optional duration_sec and ended_at.
  // data/services/dialer_service.dart (update reportResult to return the summary)
  Future<DailySummary?> reportResult({
    required String spreadsheetId,
    required String tabTitle,
    required int rowIndex,
    required String status,
    int? durationSec,
    DateTime? endedAt,
  }) async {
    final payload = <String, dynamic>{
      'spreadsheet_id': spreadsheetId,
      'tab_title': tabTitle,
      'row_index': rowIndex,
      'status': status,
      if (durationSec != null) 'duration_sec': durationSec,
      if (endedAt != null) 'ended_at': endedAt.toIso8601String(),
    };

    final res = await _http.post(
      '/dial/result',
      data: payload,
      options: Options(headers: const {'Accept': 'application/json'}),
    );

    // Dio decodes JSON for you; res.data is already a Map or List as appropriate.
    // Parse daily_summary directly if present.
    if (res.statusCode == 200 || res.statusCode == 201) {
      final body = res.data as Map; // already decoded JSON
      final ds = body['daily_summary'];
      if (ds is Map) {
        return DailySummary.fromMap(Map<String, dynamic>.from(ds));
      }
      return null;
    }

    throw DioException(
      requestOptions: res.requestOptions,
      response: res,
      message: 'Failed to report result',
      type: DioExceptionType.badResponse,
    );
  }

  // Optional: fetch daily stats (total/dialed/pending/connected, midnight boundary)
  // In DialerService
  // DialerService
  Future<Map<String, dynamic>> fetchDailyStats() async {
    final res = await _http.get(
      '/dialer/daily-stats',
      options: Options(headers: const {'Accept': 'application/json'}),
    );
    if (res.statusCode == 200) {
      final root = Map<String, dynamic>.from(res.data as Map);
      final data = root['data'] is Map
          ? Map<String, dynamic>.from(root['data'] as Map)
          : root;

      final dialed = _pickInt(
        data,
        const ['dialed_today', 'dialed', 'dialed_calls', 'total_dialed'],
      );
      final connected = _pickInt(
        data,
        const ['connected', 'connected_today', 'connected_calls', 'total_connected'],
      );
      final pending = _pickInt(
        data,
        const ['pending', 'pending_count'],
      );

      return <String, dynamic>{
        ...root,
        'dialed_today': dialed,
        'connected': connected,
        'pending': pending,
      };
    }
    throw DioException(
      requestOptions: res.requestOptions,
      response: res,
      message: 'Failed to fetch daily stats',
      type: DioExceptionType.badResponse,
    );
  }

  // Example: POST to /v1/calls/status (relative to baseUrl)
Future<void> postCallStatus({
  required int rawDataId, // DB id
  required String status, // CONNECTED, NO_ANSWER, etc.
  String notes = 'NA',
  int? durationSec,
  DateTime? endedAt,
}) async {
  final normalizedNotes = notes.trim().isEmpty ? 'NA' : notes.trim();
  final payload = <String, dynamic>{
    'raw_data_id': rawDataId,
    'status': status,
    'notes': normalizedNotes,
    if (durationSec != null) 'duration_sec': durationSec,
    if (endedAt != null) 'ended_at': endedAt.toIso8601String(),
  };

  try {
    final res = await _http.post(
      '/calls/status',
      data: payload,
      options: Options(
        headers: const {'Accept': 'application/json'},
      ),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception(
        'Failed to update call status (${res.statusCode})',
      );
    }
  } catch (e) {
    // 🔴 Let UI handle snackbar / retry
    rethrow;
  }
}


  // Optional: dynamic status options (kept for compatibility)
  Future<List<String>> fetchStatusTemplates() async {
    final res = await _http.get(
      '/templates',
      options: Options(headers: const {'Accept': 'application/json'}),
    );
    if (res.statusCode == 200 && res.data is Map) {
      final list = (res.data['data'] as List?) ?? const [];
      return list
          .map<String>((e) {
            if (e is String) return e;
            if (e is Map) {
              final m = Map<String, dynamic>.from(e);
              return (m['name'] ?? m['label'] ?? '').toString();
            }
            return '';
          })
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return <String>[];
  }

  Future<List<Map<String, dynamic>>> fetchCallStatuses() async {
    final res = await _http.get(
      '/call-statuses',
      options: Options(headers: const {'Accept': 'application/json'}),
    );

    if (res.statusCode == 200 &&
        res.data is Map &&
        res.data['success'] == true) {
      return List<Map<String, dynamic>>.from(res.data['data']);
    }

    return [];
  }

 /// Fetch call history (date-wise)
Future<Map<String, dynamic>> fetchCallHistory({
  String? search,
  String? date,
  String? status,
}) async {
  final res = await _http.get(
    '/callhistory',
    queryParameters: {
      if (search != null && search.isNotEmpty) 'search': search,
      if (date != null) 'date': date,
      if (status != null && status != 'All') 'status': status,
    },
    options: Options(headers: const {'Accept': 'application/json'}),
  );

  if (res.statusCode == 200 && res.data is Map) {
    return Map<String, dynamic>.from(res.data);
  }

  throw Exception('Failed to fetch call history');
}

Future<String> updateCallHistoryNotes({
  required int rawDataId,
  required String notes,
}) async {
  final normalizedNotes = notes.trim().isEmpty ? 'NA' : notes.trim();
  final res = await _http.patch(
    '/callhistory/$rawDataId/notes',
    data: {'notes': normalizedNotes},
    options: Options(headers: const {'Accept': 'application/json'}),
  );

  if (res.statusCode == 200 && res.data is Map) {
    final root = Map<String, dynamic>.from(res.data as Map);
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : const <String, dynamic>{};
    return (data['notes'] ?? normalizedNotes).toString();
  }

  throw Exception('Failed to update notes');
}

}
