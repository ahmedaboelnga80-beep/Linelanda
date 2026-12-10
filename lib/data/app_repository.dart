import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_models.dart';
import 'seed_data.dart';

abstract class AppRepository {
  String get modeLabel;
  Future<AppDatabaseState> loadState();
  Future<void> saveState(AppDatabaseState state);
  Future<bool> testConnection();
}

class LocalPrefsRepository implements AppRepository {
  static const String storageKey = 'line_land_database_v2';

  @override
  String get modeLabel => 'تخزين محلي (أوفلاين)';

  @override
  Future<AppDatabaseState> loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      final seeded = SeedData.createInitialState();
      await saveState(seeded);
      return seeded;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return AppDatabaseState.fromJson(decoded);
    } catch (_) {
      final seeded = SeedData.createInitialState();
      await saveState(seeded);
      return seeded;
    }
  }

  @override
  Future<void> saveState(AppDatabaseState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(state.toJson()));
  }

  @override
  Future<bool> testConnection() async => true;
}

class RemoteApiRepository implements AppRepository {
  final String baseUrl;
  final http.Client _client;

  RemoteApiRepository({
    required String baseUrl,
    http.Client? client,
  })  : baseUrl = baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl,
        _client = client ?? http.Client();

  @override
  String get modeLabel => 'سيرفر مشترك ($baseUrl)';

  @override
  Future<bool> testConnection() async {
    try {
      final res = await _client
          .get(Uri.parse('$baseUrl/api/health'))
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<AppDatabaseState> loadState() async {
    final res = await _client
        .get(Uri.parse('$baseUrl/api/state'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('فشل الاتصال بالسيرفر (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return AppDatabaseState.fromJson(decoded);
  }

  @override
  Future<void> saveState(AppDatabaseState state) async {
    final res = await _client
        .put(
          Uri.parse('$baseUrl/api/state'),
          headers: const {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(state.toJson()),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('فشل حفظ البيانات على السيرفر (${res.statusCode})');
    }
  }
}
