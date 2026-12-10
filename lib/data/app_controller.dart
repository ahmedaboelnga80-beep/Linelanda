import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/firebase_config.dart';
import '../models/app_flavor.dart';
import '../models/app_models.dart';
import '../models/billing_engine.dart';
import '../services/delivery_proof_service.dart';
import 'app_repository.dart';
import 'firebase_repository.dart';
import 'seed_data.dart';

enum BackendMode {
  localOnly,
  firebase,
  localServer;

  String get arabicLabel => switch (this) {
        BackendMode.localOnly => 'تخزين محلي (أوفلاين)',
        BackendMode.firebase => 'Firebase السحابي',
        BackendMode.localServer => 'سيرفر محلي (LAN)',
      };
}

class ActionResult {
  final bool success;
  final String message;

  const ActionResult.ok(this.message) : success = true;
  const ActionResult.error(this.message) : success = false;
}

class AppController extends ChangeNotifier {
  static const String _prefBackendMode = 'line_land_backend_mode_v2';
  static const String _prefFirebaseUrl = 'line_land_firebase_url_v2';
  static const String _prefFirebaseToken = 'line_land_firebase_token_v2';
  static const String _prefServerUrl = 'line_land_server_url_v2';
  static const String _prefLastUserId = 'line_land_last_user_id_v2';

  final AppFlavor flavor;
  final bool _hasInjectedRepo;
  AppRepository _repository;
  AppDatabaseState _state;
  AppUser? _currentUser;
  bool _isInitialized = false;
  bool _isBusy = false;
  bool _isSaving = false;
  BackendMode _backendMode = BackendMode.localOnly;
  String _firebaseUrl = FirebaseConfig.defaultDatabaseUrl;
  String _firebaseToken = FirebaseConfig.defaultAuthToken;
  String _serverUrl = 'http://192.168.1.10:8080';
  String? _syncError;
  DateTime? _lastSyncedAt;
  Timer? _syncTimer;

  AppController({
    AppRepository? repository,
    this.flavor = AppFlavor.publicApp,
  })  : _hasInjectedRepo = repository != null,
        _repository = repository ?? LocalPrefsRepository(),
        _state = SeedData.createInitialState();

  String get _userPrefKey => '${_prefLastUserId}_${flavor.name}';

  AppDatabaseState get state => _state;
  SystemSettings get settings => _state.settings;
  AppUser? get currentUser => _currentUser;
  bool get isInitialized => _isInitialized;
  bool get isBusy => _isBusy;
  BackendMode get backendMode => _backendMode;
  bool get isRemoteMode => _backendMode != BackendMode.localOnly;
  bool get isFirebaseConnected => _backendMode == BackendMode.firebase;
  String get firebaseUrl => _firebaseUrl;
  String get firebaseToken => _firebaseToken;
  String get serverUrl => _serverUrl;
  String get connectionLabel => _repository.modeLabel;
  String? get syncError => _syncError;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  void _restartAutoSyncTimer() {
    _syncTimer?.cancel();
    if (_hasInjectedRepo || _backendMode == BackendMode.localOnly) return;
    _syncTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_isSaving && !_isBusy) {
        _silentRefresh();
      }
    });
  }

  Future<void> _silentRefresh() async {
    try {
      final latest = await _repository.loadState();
      _state = latest;
      _lastSyncedAt = DateTime.now();
      _syncError = null;
      if (_currentUser != null) {
        final found =
            _state.users.where((u) => u.id == _currentUser!.id).toList();
        if (found.isNotEmpty) {
          _currentUser = found.first;
        }
      }
      notifyListeners();
    } catch (_) {
      // Keep current state silently on transient polling error
    }
  }

  Future<void> initialize() async {
    _isBusy = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();

      if (!_hasInjectedRepo) {
        final savedModeStr = prefs.getString(_prefBackendMode);
        _firebaseUrl =
            prefs.getString(_prefFirebaseUrl) ?? FirebaseConfig.defaultDatabaseUrl;
        _firebaseToken = prefs.getString(_prefFirebaseToken) ??
            FirebaseConfig.defaultAuthToken;
        _serverUrl = prefs.getString(_prefServerUrl) ?? _serverUrl;

        if (savedModeStr != null) {
          _backendMode = BackendMode.values.firstWhere(
            (m) => m.name == savedModeStr,
            orElse: () => BackendMode.localOnly,
          );
        } else if (FirebaseConfig.defaultDatabaseUrl.trim().isNotEmpty) {
          _backendMode = BackendMode.firebase;
        } else if (kIsWeb) {
          final origin = Uri.base.origin;
          if (origin.startsWith('http://') || origin.startsWith('https://')) {
            final webServer = RemoteApiRepository(baseUrl: origin);
            if (await webServer.testConnection()) {
              _backendMode = BackendMode.localServer;
              _serverUrl = origin;
            }
          }
        }

        await _activateBackendMode(_backendMode);
      } else {
        _state = await _repository.loadState();
      }

      final savedUserId = prefs.getString(_userPrefKey);
      if (savedUserId != null) {
        final found = _state.users
            .where((u) => u.id == savedUserId && flavor.allowsRole(u.role))
            .toList();
        if (found.isNotEmpty) {
          _currentUser = found.first;
        }
      }
      _restartAutoSyncTimer();
    } catch (e) {
      _syncError = 'حدث خطأ أثناء تحميل البيانات: $e';
      _state = SeedData.createInitialState();
    } finally {
      _isInitialized = true;
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _activateBackendMode(BackendMode mode) async {
    if (mode == BackendMode.firebase && _firebaseUrl.trim().isNotEmpty) {
      final fb = FirebaseRealtimeRepository(
        databaseUrl: _firebaseUrl,
        authToken: _firebaseToken,
      );
      if (await fb.testConnection()) {
        _repository = fb;
        _backendMode = BackendMode.firebase;
        _state = await _repository.loadState();
        _lastSyncedAt = DateTime.now();
        _syncError = null;
        return;
      }
      _syncError =
          'تعذر الاتصال بـ Firebase حالياً، تم التحويل المؤقت للتخزين المحلي.';
    } else if (mode == BackendMode.localServer && _serverUrl.trim().isNotEmpty) {
      final remote = RemoteApiRepository(baseUrl: _serverUrl);
      if (await remote.testConnection()) {
        _repository = remote;
        _backendMode = BackendMode.localServer;
        _state = await _repository.loadState();
        _lastSyncedAt = DateTime.now();
        _syncError = null;
        return;
      }
      _syncError =
          'تعذر الاتصال بالسيرفر $_serverUrl، تم التحويل للتخزين المحلي.';
    }

    _backendMode = BackendMode.localOnly;
    _repository = LocalPrefsRepository();
    _state = await _repository.loadState();
  }

  Future<void> _persist(AppDatabaseState nextState) async {
    _state = nextState;
    _isSaving = true;
    notifyListeners();
    try {
      await _repository.saveState(nextState);
      _lastSyncedAt = DateTime.now();
      _syncError = null;
    } catch (e) {
      _syncError = 'تعذر حفظ التغييرات على السحابة: $e';
      notifyListeners();
    } finally {
      _isSaving = false;
    }
  }

  Future<ActionResult> refreshState() async {
    _isBusy = true;
    notifyListeners();
    try {
      _state = await _repository.loadState();
      _lastSyncedAt = DateTime.now();
      if (_currentUser != null) {
        final found =
            _state.users.where((u) => u.id == _currentUser!.id).toList();
        _currentUser = found.isNotEmpty ? found.first : null;
      }
      _syncError = null;
      return const ActionResult.ok('تم تحديث البيانات من قاعدة البيانات بنجاح');
    } catch (e) {
      _syncError = 'تعذر التحديث: $e';
      return ActionResult.error('تعذر التحديث: $e');
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<ActionResult> configureFirebase({
    required String databaseUrl,
    String authToken = '',
    bool pushLocalDataIfEmpty = true,
  }) async {
    final normalized = FirebaseRealtimeRepository.normalizeDatabaseUrl(databaseUrl);
    final fb = FirebaseRealtimeRepository(
      databaseUrl: normalized,
      authToken: authToken.trim(),
    );
    final check = await fb.checkConnectionDetailed();
    if (!check.ok) {
      return ActionResult.error(check.message);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefBackendMode, BackendMode.firebase.name);
    await prefs.setString(_prefFirebaseUrl, normalized);
    await prefs.setString(_prefFirebaseToken, authToken.trim());

    _firebaseUrl = normalized;
    _firebaseToken = authToken.trim();
    _backendMode = BackendMode.firebase;
    _repository = fb;
    _state = await fb.loadState();
    _lastSyncedAt = DateTime.now();
    _syncError = null;
    _restartAutoSyncTimer();
    notifyListeners();
    return const ActionResult.ok(
      'تم الربط بـ Firebase Realtime Database بنجاح! جميع البيانات تتزامن لحظياً الآن.',
    );
  }

  Future<ActionResult> configureLocalServer({required String url}) async {
    final cleaned = url.trim();
    if (cleaned.isEmpty ||
        (!cleaned.startsWith('http://') && !cleaned.startsWith('https://'))) {
      return const ActionResult.error(
          'اكتب رابط سيرفر صحيح يبدأ بـ http:// أو https://');
    }

    final remote = RemoteApiRepository(baseUrl: cleaned);
    final reachable = await remote.testConnection();
    if (!reachable) {
      return ActionResult.error(
          'السيرفر غير متاح حالياً على $cleaned. تأكد من تشغيل سيرفر LINE LAND.');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefBackendMode, BackendMode.localServer.name);
    await prefs.setString(_prefServerUrl, cleaned);

    _serverUrl = cleaned;
    _backendMode = BackendMode.localServer;
    _repository = remote;
    _state = await remote.loadState();
    _lastSyncedAt = DateTime.now();
    _syncError = null;
    _restartAutoSyncTimer();
    notifyListeners();
    return ActionResult.ok('تم الاتصال بسيرفر LINE LAND بنجاح ($cleaned)');
  }

  Future<ActionResult> useLocalOnlyMode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefBackendMode, BackendMode.localOnly.name);
    _backendMode = BackendMode.localOnly;
    _repository = LocalPrefsRepository();
    _state = await _repository.loadState();
    _syncError = null;
    _restartAutoSyncTimer();
    notifyListeners();
    return const ActionResult.ok('تم التبديل لوضع التخزين المحلي على الجهاز');
  }

  // -------------------- Auth --------------------

  Future<ActionResult> login(
    String phone,
    String pin, {
    UserRole? expectedRole,
  }) async {
    final normalizedPhone = _normalizePhone(phone);
    final normalizedPin = pin.trim();

    final matches = _state.users.where(
      (u) =>
          _normalizePhone(u.phone) == normalizedPhone &&
          u.pin == normalizedPin,
    );
    if (matches.isEmpty) {
      return const ActionResult.error(
          'رقم الموبايل أو الرقم السري غير صحيح. راجع البيانات وحاول مرة أخرى.');
    }

    final user = matches.first;
    if (!flavor.allowsRole(user.role)) {
      if (flavor == AppFlavor.admin) {
        return const ActionResult.error(
            'هذه اللوحة مخصصة لإدارة LINE LAND فقط.');
      }
      return const ActionResult.error(
          'حساب الإدارة يفتح من داشبورد الإدارة المستقلة فقط.');
    }

    if (expectedRole != null && user.role != expectedRole) {
      if (expectedRole == UserRole.officeOwner) {
        return const ActionResult.error(
            'هذا الرقم مسجّل كمندوب دليفري. اختر تبويب "بوابة المندوب / الدليفري" للدخول.');
      }
      if (expectedRole == UserRole.driver) {
        return const ActionResult.error(
            'هذا الرقم مسجّل كمكتب دليفري. اختر تبويب "بوابة مكتب الدليفري" للدخول.');
      }
    }

    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userPrefKey, _currentUser!.id);
    notifyListeners();
    return ActionResult.ok('أهلاً بك، ${_currentUser!.name}');
  }

  Future<ActionResult> quickLoginByPhone(String phone) async {
    final normalizedPhone = _normalizePhone(phone);
    final matches = _state.users.where(
      (u) =>
          _normalizePhone(u.phone) == normalizedPhone &&
          flavor.allowsRole(u.role),
    );
    if (matches.isEmpty) {
      return const ActionResult.error('الحساب غير مصرح له في هذه النسخة');
    }
    _currentUser = matches.first;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userPrefKey, _currentUser!.id);
    notifyListeners();
    return ActionResult.ok('تم الدخول كـ ${_currentUser!.name}');
  }

  Future<void> logout() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userPrefKey);
    notifyListeners();
  }

  Future<ActionResult> updateAdminCredentials({
    required String phone,
    required String newPin,
  }) async {
    final cleanPhone = _normalizePhone(phone);
    final cleanPin = newPin.trim();
    if (cleanPhone.length < 10 || cleanPin.length < 4) {
      return const ActionResult.error(
          'أدخل رقم موبايل صحيح ورقم سري من 4 أرقام على الأقل.');
    }

    final nextUsers = _state.users.map((u) {
      if (u.role == UserRole.superAdmin) {
        return u.copyWith(phone: cleanPhone, pin: cleanPin);
      }
      return u;
    }).toList();

    await _persist(_state.copyWith(users: nextUsers));
    if (_currentUser?.role == UserRole.superAdmin) {
      _currentUser = _currentUser!.copyWith(phone: cleanPhone, pin: cleanPin);
      notifyListeners();
    }
    return const ActionResult.ok('تم تحديث بيانات دخول الإدارة بنجاح');
  }

  /// Registers a new Delivery Office in the database (with 7-day free trial).
  Future<ActionResult> registerOffice({
    required String officeName,
    required String ownerName,
    required String phone,
    required String pin,
    required String city,
  }) async {
    final cleanPhone = _normalizePhone(phone);
    if (officeName.trim().isEmpty ||
        ownerName.trim().isEmpty ||
        cleanPhone.length < 10 ||
        pin.trim().length < 4) {
      return const ActionResult.error(
          'يرجى إدخال اسم المكتب، اسم المالك، رقم موبايل صحيح، ورقم سري من 4 أرقام على الأقل.');
    }

    final exists = _state.users.any((u) => _normalizePhone(u.phone) == cleanPhone);
    if (exists) {
      return const ActionResult.error(
          'رقم الموبايل ده مسجّل بالفعل في قاعدة البيانات. سجّل دخول مباشرة أو استخدم رقم تاني.');
    }

    final now = DateTime.now();
    final officeId = 'off_${now.millisecondsSinceEpoch}';
    final userId = 'usr_${now.millisecondsSinceEpoch}';

    final newOffice = DeliveryOffice(
      id: officeId,
      name: officeName.trim(),
      ownerName: ownerName.trim(),
      phone: cleanPhone,
      city: city.trim().isEmpty ? 'القاهرة' : city.trim(),
      createdAt: now,
      trialEndsAt: now.add(Duration(days: _state.settings.trialDays)),
      walletBalance: 0.0,
    );

    final newUser = AppUser(
      id: userId,
      name: '${ownerName.trim()} (${officeName.trim()})',
      phone: cleanPhone,
      pin: pin.trim(),
      role: UserRole.officeOwner,
      officeId: officeId,
    );

    await _persist(_state.copyWith(
      offices: [newOffice, ..._state.offices],
      users: [..._state.users, newUser],
    ));

    _currentUser = newUser;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userPrefKey, newUser.id);
    notifyListeners();

    return ActionResult.ok(
      'مبروك! تم تسجيل مكتب "${newOffice.name}" في قاعدة البيانات وتفعيل أول ${_state.settings.trialDays} أيام مجاناً.',
    );
  }

  /// Registers a new Delivery Driver directly into the database (Firebase/Local)
  /// linked to an office (or unassigned until linked later), and logs straight
  /// into the dedicated Driver UI.
  Future<ActionResult> registerDriver({
    required String name,
    required String phone,
    required String pin,
    required String city,
    required String vehicleType,
    String officeId = '',
  }) async {
    final cleanPhone = _normalizePhone(phone);
    if (name.trim().isEmpty ||
        cleanPhone.length < 10 ||
        pin.trim().length < 4) {
      return const ActionResult.error(
          'يرجى إدخال اسم المندوب، رقم موبايل صحيح، ورقم سري من 4 أرقام على الأقل.');
    }

    final exists = _state.users.any((u) => _normalizePhone(u.phone) == cleanPhone);
    if (exists) {
      return const ActionResult.error(
          'رقم الموبايل ده مسجّل بالفعل في قاعدة البيانات. سجّل دخول مباشرة.');
    }

    final now = DateTime.now();
    final driverId = 'drv_${now.millisecondsSinceEpoch}';
    final userId = 'usr_drv_${now.millisecondsSinceEpoch}';

    final driver = Driver(
      id: driverId,
      officeId: officeId,
      name: name.trim(),
      phone: cleanPhone,
      pin: pin.trim(),
      city: city.trim().isEmpty ? 'القاهرة' : city.trim(),
      vehicleType: vehicleType.trim().isEmpty ? 'موتوسيكل' : vehicleType.trim(),
      status: DriverStatus.available,
      approvalStatus: DriverApprovalStatus.pending,
      commissionType: CommissionType.percentage,
      commissionValue: 80,
    );

    final user = AppUser(
      id: userId,
      name: driver.name,
      phone: cleanPhone,
      pin: pin.trim(),
      role: UserRole.driver,
      officeId: officeId.isEmpty ? null : officeId,
      driverId: driverId,
    );

    await _persist(_state.copyWith(
      drivers: [driver, ..._state.drivers],
      users: [..._state.users, user],
    ));

    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userPrefKey, user.id);
    notifyListeners();

    final office = officeId.isNotEmpty ? officeById(officeId) : null;
    return ActionResult.ok(
      office != null
          ? 'تم تسجيلك كمندوب بنجاح وإرسال طلب انضمام إلى "${office.name}" بانتظار موافقة المكتب.'
          : 'تم تسجيل حسابك كمندوب في قاعدة البيانات بنجاح! اختر مكتب الدليفري لطلب الانضمام.',
    );
  }

  Future<ActionResult> joinOfficeAsDriver({
    required String driverId,
    required String officeId,
    bool autoApprove = false,
  }) async {
    final office = officeById(officeId);
    if (office == null) {
      return const ActionResult.error('المكتب غير موجود');
    }

    final nextStatus = autoApprove
        ? DriverApprovalStatus.approved
        : DriverApprovalStatus.pending;

    final nextDrivers = _state.drivers
        .map((d) => d.id == driverId
            ? d.copyWith(officeId: officeId, approvalStatus: nextStatus)
            : d)
        .toList();
    final nextUsers = _state.users
        .map((u) => u.driverId == driverId ? u.copyWith(officeId: officeId) : u)
        .toList();

    await _persist(_state.copyWith(drivers: nextDrivers, users: nextUsers));
    if (_currentUser?.driverId == driverId) {
      _currentUser = _currentUser!.copyWith(officeId: officeId);
      notifyListeners();
    }
    return ActionResult.ok(
      autoApprove
          ? 'تم قبول وربط المندوب بمكتب "${office.name}" بنجاح'
          : 'تم إرسال طلب الانضمام لمكتب "${office.name}" — بانتظار موافقة صاحب المكتب.',
    );
  }

  Future<ActionResult> approveDriverJoinRequest({
    required String driverId,
    required CommissionType commissionType,
    required double commissionValue,
  }) async {
    final nextDrivers = _state.drivers
        .map((d) => d.id == driverId
            ? d.copyWith(
                approvalStatus: DriverApprovalStatus.approved,
                commissionType: commissionType,
                commissionValue: commissionValue,
              )
            : d)
        .toList();
    await _persist(_state.copyWith(drivers: nextDrivers));
    final driver = driverById(driverId);
    return ActionResult.ok(
        'تم قبول المندوب "${driver?.name ?? ''}" بنجاح! يمكنه الآن استلام الأوردرات.');
  }

  Future<ActionResult> rejectDriverJoinRequest(String driverId) async {
    final nextDrivers = _state.drivers
        .map((d) => d.id == driverId
            ? d.copyWith(approvalStatus: DriverApprovalStatus.rejected)
            : d)
        .toList();
    await _persist(_state.copyWith(drivers: nextDrivers));
    return const ActionResult.ok('تم رفض طلب انضمام المندوب');
  }

  Future<ActionResult> linkDriverByPhoneToOffice({
    required String officeId,
    required String driverPhone,
  }) async {
    final cleanPhone = _normalizePhone(driverPhone);
    final found = _state.drivers
        .where((d) => _normalizePhone(d.phone) == cleanPhone)
        .toList();
    if (found.isEmpty) {
      return const ActionResult.error(
          'لا يوجد مندوب مسجّل بهذا الرقم. اطلب منه التسجيل كمندوب أولاً أو أضفه يدوياً.');
    }
    return joinOfficeAsDriver(
      driverId: found.first.id,
      officeId: officeId,
      autoApprove: true,
    );
  }

  // -------------------- Queries --------------------

  DeliveryOffice? get currentOffice {
    final officeId = _currentUser?.officeId;
    if (officeId == null || officeId.isEmpty) return null;
    final found = _state.offices.where((o) => o.id == officeId).toList();
    return found.isEmpty ? null : found.first;
  }

  Driver? get currentDriver {
    final driverId = _currentUser?.driverId;
    if (driverId == null) return null;
    final found = _state.drivers.where((d) => d.id == driverId).toList();
    return found.isEmpty ? null : found.first;
  }

  DeliveryOffice? officeById(String officeId) {
    final found = _state.offices.where((o) => o.id == officeId).toList();
    return found.isEmpty ? null : found.first;
  }

  Driver? driverById(String? driverId) {
    if (driverId == null) return null;
    final found = _state.drivers.where((d) => d.id == driverId).toList();
    return found.isEmpty ? null : found.first;
  }

  List<Driver> driversForOffice(String officeId) => _state.drivers
      .where((d) =>
          d.officeId == officeId &&
          d.isActive &&
          d.approvalStatus == DriverApprovalStatus.approved)
      .toList();

  List<Driver> pendingDriversForOffice(String officeId) => _state.drivers
      .where((d) =>
          d.officeId == officeId &&
          d.isActive &&
          d.approvalStatus == DriverApprovalStatus.pending)
      .toList();

  List<Customer> customersForOffice(String officeId) =>
      _state.customers.where((c) => c.officeId == officeId).toList();

  Customer? findCustomerByPhone(String officeId, String phone) {
    final clean = _normalizePhone(phone);
    if (clean.length < 7) return null;
    final found = _state.customers.where(
      (c) => c.officeId == officeId && _normalizePhone(c.phone) == clean,
    );
    return found.isEmpty ? null : found.first;
  }

  List<Customer> searchCustomers(String officeId, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return _state.customers
        .where((c) =>
            c.officeId == officeId &&
            (c.phone.contains(q) || c.name.toLowerCase().contains(q)))
        .take(5)
        .toList();
  }

  List<DeliveryOrder> ordersForOffice(String officeId) {
    final list = _state.orders.where((o) => o.officeId == officeId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<DeliveryOrder> ordersForDriver(String driverId) {
    final list = _state.orders.where((o) => o.driverId == driverId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<TopUpRequest> topUpsForOffice(String officeId) {
    final list =
        _state.topUpRequests.where((t) => t.officeId == officeId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<TopUpRequest> get allTopUpRequests {
    final list = [..._state.topUpRequests];
    list.sort((a, b) {
      if (a.status == TopUpStatus.pending && b.status != TopUpStatus.pending) {
        return -1;
      }
      if (a.status != TopUpStatus.pending && b.status == TopUpStatus.pending) {
        return 1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  List<WalletTransaction> transactionsForOffice(String officeId) {
    final list = _state.walletTransactions
        .where((tx) => tx.officeId == officeId)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<DailySettlement> settlementsForOffice(String officeId) {
    final list =
        _state.settlements.where((s) => s.officeId == officeId).toList();
    list.sort((a, b) => b.settledAt.compareTo(a.settledAt));
    return list;
  }

  // -------------------- Office Orders & Billing --------------------

  Future<ActionResult> createOrder({
    required String officeId,
    required String customerPhone,
    required String customerName,
    required String address,
    required String senderName,
    required double orderAmount,
    required double deliveryFee,
    required String notes,
    String? driverId,
  }) async {
    final office = officeById(officeId);
    if (office == null) {
      return const ActionResult.error('المكتب غير موجود');
    }

    final cleanPhone = _normalizePhone(customerPhone);
    if (cleanPhone.length < 7 ||
        customerName.trim().isEmpty ||
        address.trim().isEmpty) {
      return const ActionResult.error(
          'أدخل رقم العميل واسمه والعنوان لتسجيل الأوردر.');
    }

    final now = DateTime.now();
    final decision =
        BillingEngine.evaluateOrderCreation(office, _state.settings, now);
    if (!decision.allowed) {
      return ActionResult.error(
          decision.blockReason ?? 'لا يمكن تسجيل أوردر جديد حالياً.');
    }

    final orderNumber = 1001 + _state.orders.length;
    final orderId = 'ord_${now.millisecondsSinceEpoch}';
    final orderCode = 'LL-$orderNumber';

    final newOrder = DeliveryOrder(
      id: orderId,
      code: orderCode,
      officeId: officeId,
      customerPhone: cleanPhone,
      customerName: customerName.trim(),
      address: address.trim(),
      senderName: senderName.trim(),
      orderAmount: orderAmount,
      deliveryFee: deliveryFee,
      systemFeeCharged: decision.feeToCharge,
      wasFreeTrial: decision.isFreeTrial,
      notes: notes.trim(),
      driverId: driverId,
      status: driverId != null ? OrderStatus.assigned : OrderStatus.pending,
      createdAt: now,
      updatedAt: now,
    );

    final updatedOffice = office.copyWith(
      walletBalance: decision.projectedBalance,
    );
    final nextOffices = _state.offices
        .map((o) => o.id == officeId ? updatedOffice : o)
        .toList();

    final nextTransactions = [..._state.walletTransactions];
    if (decision.feeToCharge > 0) {
      nextTransactions.insert(
        0,
        WalletTransaction(
          id: 'tx_${now.millisecondsSinceEpoch}',
          officeId: officeId,
          type: WalletTxType.orderFee,
          amount: -decision.feeToCharge,
          balanceAfter: decision.projectedBalance,
          description: 'خصم تسجيل أوردر #$orderCode',
          createdAt: now,
        ),
      );
    }

    final nextCustomers = [..._state.customers];
    final existingIdx = nextCustomers.indexWhere(
      (c) => c.officeId == officeId && _normalizePhone(c.phone) == cleanPhone,
    );
    if (existingIdx >= 0) {
      final old = nextCustomers[existingIdx];
      nextCustomers[existingIdx] = old.copyWith(
        name: customerName.trim(),
        address: address.trim(),
        ordersCount: old.ordersCount + 1,
        lastOrderAt: now,
      );
    } else {
      nextCustomers.insert(
        0,
        Customer(
          id: 'cust_${now.millisecondsSinceEpoch}',
          officeId: officeId,
          phone: cleanPhone,
          name: customerName.trim(),
          address: address.trim(),
          ordersCount: 1,
          lastOrderAt: now,
        ),
      );
    }

    final nextDrivers = _state.drivers.map((d) {
      if (driverId != null &&
          d.id == driverId &&
          d.status == DriverStatus.available) {
        return d.copyWith(status: DriverStatus.busy);
      }
      return d;
    }).toList();

    await _persist(_state.copyWith(
      offices: nextOffices,
      orders: [newOrder, ..._state.orders],
      customers: nextCustomers,
      drivers: nextDrivers,
      walletTransactions: nextTransactions,
    ));

    if (decision.isFreeTrial) {
      return ActionResult.ok('تم تسجيل الأوردر #$orderCode (مجاناً — فترة تجريبية)');
    }
    return ActionResult.ok(
      'تم تسجيل الأوردر #$orderCode (تم خصم ${decision.feeToCharge.toStringAsFixed(0)} ج.م — رصيدك ${decision.projectedBalance.toStringAsFixed(0)} ج.م)',
    );
  }

  Future<ActionResult> assignDriverToOrder(
      String orderId, String driverId) async {
    final now = DateTime.now();
    final nextOrders = _state.orders.map((o) {
      if (o.id != orderId) return o;
      return o.copyWith(
        driverId: driverId,
        status: o.status == OrderStatus.pending ? OrderStatus.assigned : o.status,
        updatedAt: now,
      );
    }).toList();

    final nextDrivers = _state.drivers.map((d) {
      if (d.id == driverId && d.status == DriverStatus.available) {
        return d.copyWith(status: DriverStatus.busy);
      }
      return d;
    }).toList();

    await _persist(_state.copyWith(orders: nextOrders, drivers: nextDrivers));
    return const ActionResult.ok('تم إسناد الأوردر للطيار بنجاح');
  }

  Future<ActionResult> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
    String? returnReason,
  }) async {
    final now = DateTime.now();
    String? affectedDriverId;

    final nextOrders = _state.orders.map((o) {
      if (o.id != orderId) return o;
      affectedDriverId = o.driverId;
      return o.copyWith(
        status: status,
        returnReason:
            status == OrderStatus.returned ? returnReason : o.returnReason,
        updatedAt: now,
        deliveredAt: status == OrderStatus.delivered ? now : o.deliveredAt,
      );
    }).toList();

    var nextDrivers = _state.drivers;
    if (affectedDriverId != null) {
      final stillActive = nextOrders.any(
        (o) => o.driverId == affectedDriverId && o.status.isActive,
      );
      if (!stillActive) {
        nextDrivers = _state.drivers.map((d) {
          if (d.id == affectedDriverId && d.status == DriverStatus.busy) {
            return d.copyWith(status: DriverStatus.available);
          }
          return d;
        }).toList();
      }
    }

    await _persist(_state.copyWith(orders: nextOrders, drivers: nextDrivers));
    return ActionResult.ok('تم تحديث حالة الأوردر إلى "${status.arabicLabel}"');
  }

  /// Marks an order delivered with a photographed product proof:
  /// 1. Generates a real PDF containing order details + product photo.
  /// 2. Uploads the PDF automatically to Google Drive (`ahmedaboelnga80@gmail.com`)
  ///    when the Drive Webhook URL is configured.
  /// 3. Saves the photo & PDF link into Firebase / Local DB for Office & Admin.
  Future<ActionResult> deliverOrderWithProof({
    required String orderId,
    required Uint8List photoBytes,
    String? deliveryNote,
  }) async {
    final orderIdx = _state.orders.indexWhere((o) => o.id == orderId);
    if (orderIdx < 0) {
      return const ActionResult.error('الأوردر غير موجود');
    }
    final order = _state.orders[orderIdx];
    final office = officeById(order.officeId);
    final driver = driverById(order.driverId);
    if (office == null || driver == null) {
      return const ActionResult.error('بيانات المكتب أو المندوب غير مكتملة');
    }

    final now = DateTime.now();
    final uploadResult = await DeliveryProofService.generateAndUploadProof(
      order: order,
      office: office,
      driver: driver,
      photoBytes: photoBytes,
      settings: _state.settings,
      deliveredAt: now,
    );

    final updatedNotes = (deliveryNote != null && deliveryNote.trim().isNotEmpty)
        ? (order.notes.isEmpty
            ? deliveryNote.trim()
            : '${order.notes} • ${deliveryNote.trim()}')
        : order.notes;

    final nextOrders = _state.orders.map((o) {
      if (o.id != orderId) return o;
      return o.copyWith(
        status: OrderStatus.delivered,
        notes: updatedNotes,
        deliveryPhotoBase64: base64Encode(photoBytes),
        deliveryPdfFileName: uploadResult.fileName,
        deliveryPdfUrl: uploadResult.driveFileUrl,
        deliveryPdfUploaded: uploadResult.uploadedToDrive,
        updatedAt: now,
        deliveredAt: now,
      );
    }).toList();

    var nextDrivers = _state.drivers;
    final stillActive = nextOrders.any(
      (o) => o.driverId == driver.id && o.status.isActive,
    );
    if (!stillActive) {
      nextDrivers = _state.drivers.map((d) {
        if (d.id == driver.id && d.status == DriverStatus.busy) {
          return d.copyWith(status: DriverStatus.available);
        }
        return d;
      }).toList();
    }

    await _persist(_state.copyWith(orders: nextOrders, drivers: nextDrivers));
    return ActionResult.ok(uploadResult.message);
  }

  /// Retries uploading an already-photographed delivery order's PDF to Google Drive.
  Future<ActionResult> retryUploadDeliveryProofPdf(String orderId) async {
    final found = _state.orders.where((o) => o.id == orderId).toList();
    if (found.isEmpty) return const ActionResult.error('الأوردر غير موجود');
    final order = found.first;
    if (order.deliveryPhotoBase64 == null ||
        order.deliveryPhotoBase64!.isEmpty) {
      return const ActionResult.error('لا توجد صورة تسليم محفوظة لهذا الأوردر');
    }
    final office = officeById(order.officeId);
    final driver = driverById(order.driverId);
    if (office == null || driver == null) {
      return const ActionResult.error('بيانات المكتب أو المندوب غير موجودة');
    }

    final photoBytes = base64Decode(order.deliveryPhotoBase64!);
    final uploadResult = await DeliveryProofService.generateAndUploadProof(
      order: order,
      office: office,
      driver: driver,
      photoBytes: photoBytes,
      settings: _state.settings,
      deliveredAt: order.deliveredAt ?? DateTime.now(),
    );

    if (uploadResult.uploadedToDrive) {
      final nextOrders = _state.orders.map((o) {
        if (o.id != orderId) return o;
        return o.copyWith(
          deliveryPdfFileName: uploadResult.fileName,
          deliveryPdfUrl: uploadResult.driveFileUrl,
          deliveryPdfUploaded: true,
          updatedAt: DateTime.now(),
        );
      }).toList();
      await _persist(_state.copyWith(orders: nextOrders));
    }

    return uploadResult.uploadedToDrive
        ? ActionResult.ok(uploadResult.message)
        : ActionResult.error(uploadResult.message);
  }

  // -------------------- Drivers & Custody --------------------

  Future<ActionResult> addDriver({
    required String officeId,
    required String name,
    required String phone,
    required String pin,
    required CommissionType commissionType,
    required double commissionValue,
  }) async {
    final cleanPhone = _normalizePhone(phone);
    if (name.trim().isEmpty || cleanPhone.length < 10 || pin.trim().length < 4) {
      return const ActionResult.error(
          'أدخل اسم الطيار، رقم موبايل صحيح، ورقم سري من 4 أرقام.');
    }

    final exists = _state.users.any((u) => _normalizePhone(u.phone) == cleanPhone);
    if (exists) {
      return const ActionResult.error(
          'رقم الموبايل مسجّل بالفعل. استخدم "ربط مندوب مسجّل" لو المندوب عمل حساب بالفعل.');
    }

    final now = DateTime.now();
    final driverId = 'drv_${now.millisecondsSinceEpoch}';
    final userId = 'usr_drv_${now.millisecondsSinceEpoch}';

    final driver = Driver(
      id: driverId,
      officeId: officeId,
      name: name.trim(),
      phone: cleanPhone,
      pin: pin.trim(),
      status: DriverStatus.available,
      commissionType: commissionType,
      commissionValue: commissionValue,
    );

    final user = AppUser(
      id: userId,
      name: name.trim(),
      phone: cleanPhone,
      pin: pin.trim(),
      role: UserRole.driver,
      officeId: officeId,
      driverId: driverId,
    );

    await _persist(_state.copyWith(
      drivers: [..._state.drivers, driver],
      users: [..._state.users, user],
    ));
    return ActionResult.ok('تم إضافة الطيار "${driver.name}" بنجاح');
  }

  Future<ActionResult> updateDriverStatus(
      String driverId, DriverStatus status) async {
    final nextDrivers = _state.drivers
        .map((d) => d.id == driverId ? d.copyWith(status: status) : d)
        .toList();
    await _persist(_state.copyWith(drivers: nextDrivers));
    return ActionResult.ok('تم تغيير الحالة إلى "${status.arabicLabel}"');
  }

  Future<void> toggleDriverContribution({
    required String officeId,
    required bool enabled,
    double amount = 1.0,
  }) async {
    final nextOffices = _state.offices.map((o) {
      if (o.id != officeId) return o;
      return o.copyWith(
        driverContributionEnabled: enabled,
        driverContributionEgp: amount,
      );
    }).toList();
    await _persist(_state.copyWith(offices: nextOffices));
  }

  Future<ActionResult> settleDriverCustody(
      String officeId, String driverId) async {
    final office = officeById(officeId);
    final driver = driverById(driverId);
    if (office == null || driver == null) {
      return const ActionResult.error('بيانات المكتب أو الطيار غير موجودة');
    }

    final officeOrders = ordersForOffice(officeId);
    final summary = BillingEngine.calculateDriverCustody(
      office: office,
      driver: driver,
      officeOrders: officeOrders,
    );

    if (!summary.hasUnsettledActivity) {
      return const ActionResult.error('لا توجد أوردرات غير مقفلة لهذا الطيار.');
    }

    final orderIdsToSettle = {
      ...summary.unsettledDeliveredOrders.map((e) => e.id),
      ...summary.unsettledReturnedOrders.map((e) => e.id),
    };

    final now = DateTime.now();
    final nextOrders = _state.orders.map((o) {
      if (orderIdsToSettle.contains(o.id)) {
        return o.copyWith(isSettled: true, updatedAt: now);
      }
      return o;
    }).toList();

    final settlement = DailySettlement(
      id: 'set_${now.millisecondsSinceEpoch}',
      officeId: officeId,
      driverId: driverId,
      driverName: driver.name,
      deliveredCount: summary.deliveredCount,
      returnedCount: summary.returnedCount,
      totalCashCollected: summary.totalCashCollected,
      driverCommission: summary.netDriverEarnings,
      driverSystemContribution: summary.driverSystemContribution,
      netDueToOffice: summary.netDueToOffice,
      officeNetProfit: summary.officeNetProfit,
      settledAt: now,
    );

    await _persist(_state.copyWith(
      orders: nextOrders,
      settlements: [settlement, ..._state.settlements],
    ));

    return ActionResult.ok(
      'تم تقفيل عُهدة ${driver.name} — صافي التوريد للمكتب: ${summary.netDueToOffice.toStringAsFixed(0)} ج.م',
    );
  }

  // -------------------- Wallet & Manual Top-Up Approval --------------------

  Future<ActionResult> submitTopUpRequest({
    required String officeId,
    required double amount,
    required TopUpMethod method,
    required String senderPhoneOrRef,
    Uint8List? screenshotBytes,
    String? screenshotFileName,
  }) async {
    final office = officeById(officeId);
    if (office == null) {
      return const ActionResult.error('المكتب غير موجود');
    }
    if (amount < 20) {
      return const ActionResult.error('أقل مبلغ للشحن هو 20 ج.م');
    }
    if (screenshotBytes == null || screenshotBytes.isEmpty) {
      return const ActionResult.error(
          'يرجى إرفاق صورة السكرين شوت لإيصال التحويل أولاً.');
    }

    final now = DateTime.now();
    final request = TopUpRequest(
      id: 'top_${now.millisecondsSinceEpoch}',
      officeId: officeId,
      officeName: office.name,
      amount: amount,
      method: method,
      senderPhoneOrRef: senderPhoneOrRef.trim(),
      screenshotBase64: base64Encode(screenshotBytes),
      screenshotFileName: screenshotFileName ?? 'receipt.jpg',
      status: TopUpStatus.pending,
      createdAt: now,
    );

    await _persist(_state.copyWith(
      topUpRequests: [request, ..._state.topUpRequests],
    ));

    return const ActionResult.ok(
      'تم إرسال إيصال التحويل للإدارة بنجاح. سيتم إضافة الرصيد فوراً بعد مراجعة السكرين شوت وتأكيد الاستلام.',
    );
  }

  Future<ActionResult> approveTopUpRequest(
    String requestId, {
    String? adminNote,
  }) async {
    final reqIdx = _state.topUpRequests.indexWhere((r) => r.id == requestId);
    if (reqIdx < 0) return const ActionResult.error('طلب الشحن غير موجود');
    final req = _state.topUpRequests[reqIdx];
    if (req.status != TopUpStatus.pending) {
      return const ActionResult.error('تمت مراجعة هذا الطلب بالفعل');
    }

    final office = officeById(req.officeId);
    if (office == null) return const ActionResult.error('المكتب غير موجود');

    final now = DateTime.now();
    final newBalance = office.walletBalance + req.amount;

    final nextRequests = [..._state.topUpRequests];
    nextRequests[reqIdx] = req.copyWith(
      status: TopUpStatus.approved,
      adminNote: adminNote?.trim().isNotEmpty == true
          ? adminNote!.trim()
          : 'تم التأكيد وإضافة الرصيد',
      reviewedAt: now,
    );

    final nextOffices = _state.offices.map((o) {
      if (o.id != office.id) return o;
      return o.copyWith(walletBalance: newBalance);
    }).toList();

    final tx = WalletTransaction(
      id: 'tx_${now.millisecondsSinceEpoch}',
      officeId: office.id,
      type: WalletTxType.topUpApproved,
      amount: req.amount,
      balanceAfter: newBalance,
      description:
          'شحن رصيد ${req.method.arabicLabel} مؤكد (+${req.amount.toStringAsFixed(0)} ج.م)',
      createdAt: now,
    );

    await _persist(_state.copyWith(
      offices: nextOffices,
      topUpRequests: nextRequests,
      walletTransactions: [tx, ..._state.walletTransactions],
    ));

    return ActionResult.ok(
      'تم تأكيد الشحن وإضافة ${req.amount.toStringAsFixed(0)} ج.م لمحفظة "${office.name}" (الرصيد الجديد: ${newBalance.toStringAsFixed(0)} ج.م)',
    );
  }

  Future<ActionResult> rejectTopUpRequest(
    String requestId, {
    required String reason,
  }) async {
    final reqIdx = _state.topUpRequests.indexWhere((r) => r.id == requestId);
    if (reqIdx < 0) return const ActionResult.error('طلب الشحن غير موجود');
    final req = _state.topUpRequests[reqIdx];
    if (req.status != TopUpStatus.pending) {
      return const ActionResult.error('تمت مراجعة هذا الطلب بالفعل');
    }

    final now = DateTime.now();
    final nextRequests = [..._state.topUpRequests];
    nextRequests[reqIdx] = req.copyWith(
      status: TopUpStatus.rejected,
      adminNote: reason.trim().isEmpty
          ? 'لم يتم التحقق من التحويل — يرجى إعادة الإرسال'
          : reason.trim(),
      reviewedAt: now,
    );

    await _persist(_state.copyWith(topUpRequests: nextRequests));
    return const ActionResult.ok('تم رفض طلب الشحن بدون تعديل الرصيد');
  }

  // -------------------- Super Admin Controls --------------------

  Future<ActionResult> adminAdjustOfficeBalance({
    required String officeId,
    required double delta,
    required String reason,
  }) async {
    final office = officeById(officeId);
    if (office == null) return const ActionResult.error('المكتب غير موجود');
    final now = DateTime.now();
    final newBalance = office.walletBalance + delta;

    final nextOffices = _state.offices
        .map((o) => o.id == officeId ? o.copyWith(walletBalance: newBalance) : o)
        .toList();

    final tx = WalletTransaction(
      id: 'tx_${now.millisecondsSinceEpoch}',
      officeId: officeId,
      type: WalletTxType.adminAdjustment,
      amount: delta,
      balanceAfter: newBalance,
      description: reason.trim().isEmpty
          ? 'تعديل إداري للرصيد'
          : 'تعديل إداري: ${reason.trim()}',
      createdAt: now,
    );

    await _persist(_state.copyWith(
      offices: nextOffices,
      walletTransactions: [tx, ..._state.walletTransactions],
    ));
    return ActionResult.ok(
        'تم تعديل رصيد "${office.name}" إلى ${newBalance.toStringAsFixed(0)} ج.م');
  }

  Future<ActionResult> adminToggleOfficeSuspension(
      String officeId, bool suspended) async {
    final nextOffices = _state.offices
        .map((o) =>
            o.id == officeId ? o.copyWith(isManuallySuspended: suspended) : o)
        .toList();
    await _persist(_state.copyWith(offices: nextOffices));
    return ActionResult.ok(
        suspended ? 'تم إيقاف المكتب مؤقتاً' : 'تم إعادة تفعيل المكتب');
  }

  Future<ActionResult> adminExtendTrial(String officeId, int days) async {
    final now = DateTime.now();
    final nextOffices = _state.offices.map((o) {
      if (o.id != officeId) return o;
      final base = o.trialEndsAt.isAfter(now) ? o.trialEndsAt : now;
      return o.copyWith(trialEndsAt: base.add(Duration(days: days)));
    }).toList();
    await _persist(_state.copyWith(offices: nextOffices));
    return ActionResult.ok('تم تمديد الفترة المجانية $days أيام إضافية');
  }

  Future<ActionResult> updateSystemSettings(SystemSettings nextSettings) async {
    await _persist(_state.copyWith(settings: nextSettings));
    return const ActionResult.ok('تم حفظ إعدادات السيستم بنجاح');
  }

  Future<ActionResult> resetDemoData() async {
    final fresh = SeedData.createInitialState();
    await _persist(fresh);
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userPrefKey);
    notifyListeners();
    return const ActionResult.ok('تمت إعادة تعيين البيانات التجريبية بنجاح');
  }

  Future<ActionResult> clearDemoDataForProduction() async {
    final adminUsers =
        _state.users.where((u) => u.role == UserRole.superAdmin).toList();
    final cleanState = AppDatabaseState(
      settings: _state.settings,
      users: adminUsers.isNotEmpty
          ? adminUsers
          : [
              const AppUser(
                id: 'usr_admin',
                name: 'إدارة LINE LAND',
                phone: FirebaseConfig.defaultPaymentPhone,
                pin: '1234',
                role: UserRole.superAdmin,
              ),
            ],
      offices: const [],
      drivers: const [],
      customers: const [],
      orders: const [],
      topUpRequests: const [],
      walletTransactions: const [],
      settlements: const [],
    );
    await _persist(cleanState);
    return const ActionResult.ok(
        'تم تفريغ البيانات التجريبية بنجاح — المنظومة جاهزة للعمل الفعلي!');
  }

  String _normalizePhone(String input) {
    return input.replaceAll(RegExp(r'[^0-9]'), '');
  }
}
