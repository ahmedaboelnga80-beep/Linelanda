import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';
import 'app_repository.dart';
import 'seed_data.dart';

class FirebaseConnectionCheck {
  final bool ok;
  final String message;

  const FirebaseConnectionCheck(this.ok, this.message);
}

/// Direct Firebase Realtime Database repository over HTTPS REST API.
///
/// Works seamlessly across Android APK, Laptop Web Dashboard, and Windows
/// Desktop without requiring native NDK builds. Stores all collections in clean
/// Firebase paths under `/line_land/...`:
///   - `/line_land/settings`
///   - `/line_land/users/<id>`
///   - `/line_land/offices/<id>`
///   - `/line_land/drivers/<id>`
///   - `/line_land/customers/<id>`
///   - `/line_land/orders/<id>`
///   - `/line_land/topUpRequests/<id>`
///   - `/line_land/walletTransactions/<id>`
///   - `/line_land/settlements/<id>`
class FirebaseRealtimeRepository implements AppRepository {
  final String databaseUrl;
  final String authToken;
  final http.Client _client;

  FirebaseRealtimeRepository({
    required String databaseUrl,
    this.authToken = '',
    http.Client? client,
  })  : databaseUrl = normalizeDatabaseUrl(databaseUrl),
        _client = client ?? http.Client();

  static String normalizeDatabaseUrl(String raw) {
    var s = raw.trim();
    if (s.endsWith('.json')) {
      s = s.substring(0, s.length - 5);
    }
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  Uri _buildUri(String path) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final base = '$databaseUrl$cleanPath.json';
    if (authToken.trim().isNotEmpty) {
      return Uri.parse('$base?auth=${Uri.encodeQueryComponent(authToken.trim())}');
    }
    return Uri.parse(base);
  }

  @override
  String get modeLabel {
    final uri = Uri.tryParse(databaseUrl);
    final host = uri?.host.isNotEmpty == true ? uri!.host : databaseUrl;
    return 'Firebase ($host)';
  }

  Future<FirebaseConnectionCheck> checkConnectionDetailed() async {
    if (!databaseUrl.startsWith('https://') ||
        (!databaseUrl.contains('firebaseio.com') &&
            !databaseUrl.contains('firebasedatabase.app'))) {
      return const FirebaseConnectionCheck(
        false,
        'رابط Firebase يجب أن يبدأ بـ https:// وينتهي بـ firebaseio.com أو firebasedatabase.app',
      );
    }

    try {
      final res = await _client
          .get(_buildUri('/line_land/meta'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        return const FirebaseConnectionCheck(
          true,
          'تم الاتصال بقاعدة بيانات Firebase بنجاح!',
        );
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        return const FirebaseConnectionCheck(
          false,
          'قاعدة بيانات Firebase رفضت الصلاحية (401/403). افتح تبويب Rules في Firebase Realtime Database وفعّل القراءة والكتابة لمسار line_land.',
        );
      }
      if (res.statusCode == 404) {
        return const FirebaseConnectionCheck(
          false,
          'تأكد من إنشاء Realtime Database داخل مشروع Firebase ومن صحة الرابط.',
        );
      }
      return FirebaseConnectionCheck(
        false,
        'فشل الاتصال بـ Firebase (كود ${res.statusCode}).',
      );
    } catch (e) {
      return FirebaseConnectionCheck(
        false,
        'تعذر الوصول إلى Firebase. تأكد من الإنترنت وصحة الرابط ($e).',
      );
    }
  }

  @override
  Future<bool> testConnection() async {
    final check = await checkConnectionDetailed();
    return check.ok;
  }

  @override
  Future<AppDatabaseState> loadState() async {
    final res = await _client
        .get(_buildUri('/line_land'))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('فشل القراءة من Firebase (${res.statusCode})');
    }

    final decoded = jsonDecode(res.body);
    if (decoded == null || decoded is! Map<String, dynamic>) {
      final initial = SeedData.createInitialState();
      await saveState(initial);
      return initial;
    }

    return _decodeFirebasePayload(decoded);
  }

  @override
  Future<void> saveState(AppDatabaseState state) async {
    final payload = _encodeFirebasePayload(state);
    final res = await _client
        .put(
          _buildUri('/line_land'),
          headers: const {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('فشل الحفظ في Firebase (${res.statusCode})');
    }
  }

  static Map<String, dynamic> _encodeFirebasePayload(AppDatabaseState state) {
    Map<String, dynamic> byId<T>(
      List<T> items,
      String Function(T) idOf,
      Map<String, dynamic> Function(T) toJson,
    ) {
      final map = <String, dynamic>{};
      for (final item in items) {
        map[idOf(item)] = toJson(item);
      }
      return map;
    }

    return {
      'meta': {
        'app': 'LINE LAND',
        'schemaVersion': 2,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      'settings': state.settings.toJson(),
      'users': byId(state.users, (e) => e.id, (e) => e.toJson()),
      'offices': byId(state.offices, (e) => e.id, (e) => e.toJson()),
      'drivers': byId(state.drivers, (e) => e.id, (e) => e.toJson()),
      'customers': byId(state.customers, (e) => e.id, (e) => e.toJson()),
      'orders': byId(state.orders, (e) => e.id, (e) => e.toJson()),
      'topUpRequests':
          byId(state.topUpRequests, (e) => e.id, (e) => e.toJson()),
      'walletTransactions':
          byId(state.walletTransactions, (e) => e.id, (e) => e.toJson()),
      'settlements': byId(state.settlements, (e) => e.id, (e) => e.toJson()),
    };
  }

  static List<Map<String, dynamic>> _extractCollection(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().toList();
    }
    if (raw is Map) {
      return raw.values.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }

  static AppDatabaseState _decodeFirebasePayload(Map<String, dynamic> data) {
    final settingsMap = data['settings'] is Map<String, dynamic>
        ? data['settings'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return AppDatabaseState(
      settings: SystemSettings.fromJson(settingsMap),
      users: _extractCollection(data['users'])
          .map(AppUser.fromJson)
          .toList(),
      offices: _extractCollection(data['offices'])
          .map(DeliveryOffice.fromJson)
          .toList(),
      drivers: _extractCollection(data['drivers'])
          .map(Driver.fromJson)
          .toList(),
      customers: _extractCollection(data['customers'])
          .map(Customer.fromJson)
          .toList(),
      orders: _extractCollection(data['orders'])
          .map(DeliveryOrder.fromJson)
          .toList(),
      topUpRequests: _extractCollection(data['topUpRequests'])
          .map(TopUpRequest.fromJson)
          .toList(),
      walletTransactions: _extractCollection(data['walletTransactions'])
          .map(WalletTransaction.fromJson)
          .toList(),
      settlements: _extractCollection(data['settlements'])
          .map(DailySettlement.fromJson)
          .toList(),
    );
  }
}
