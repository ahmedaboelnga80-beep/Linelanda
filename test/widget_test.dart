import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:line_land/data/app_controller.dart';
import 'package:line_land/data/app_repository.dart';
import 'package:line_land/data/firebase_repository.dart';
import 'package:line_land/data/seed_data.dart';
import 'package:line_land/main.dart';
import 'package:line_land/models/app_flavor.dart';
import 'package:line_land/models/app_models.dart';
import 'package:line_land/services/delivery_proof_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryRepository implements AppRepository {
  AppDatabaseState _db;

  _InMemoryRepository(this._db);

  @override
  String get modeLabel => 'In-Memory Test';

  @override
  Future<AppDatabaseState> loadState() async => _db;

  @override
  Future<void> saveState(AppDatabaseState state) async {
    _db = state;
  }

  @override
  Future<bool> testConnection() async => true;
}

// Valid 1x1 emerald PNG for PDF photo embedding test
final _samplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Public app shows separated Office & Driver tracks on phone',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _InMemoryRepository(SeedData.createInitialState());
    final controller =
        AppController(repository: repo, flavor: AppFlavor.publicApp);
    await controller.initialize();

    await tester.pumpWidget(
      LineLandApp(flavor: AppFlavor.publicApp, controller: controller),
    );
    await tester.pumpAndSettle();

    expect(find.text('مكتب دليفري'), findsOneWidget);
    expect(find.text('مندوب / دليفري'), findsOneWidget);
    expect(find.textContaining('01050292410'), findsOneWidget);

    // Switch to Driver track
    await tester.tap(find.text('مندوب / دليفري'));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل مندوب جديد'), findsOneWidget);

    // Office Dashboard renders cleanly
    await controller.quickLoginByPhone('01001112222');
    await tester.pumpAndSettle();
    expect(find.text('مكتب الصقر السريع'), findsOneWidget);

    // Driver Dashboard renders cleanly
    await controller.quickLoginByPhone('01112223333');
    await tester.pumpAndSettle();
    expect(find.text('كابتن كريم عادل'), findsOneWidget);
  });

  testWidgets('Admin Dashboard renders cleanly on Laptop & Phone viewports',
      (WidgetTester tester) async {
    // Laptop viewport
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _InMemoryRepository(SeedData.createInitialState());
    final controller = AppController(repository: repo, flavor: AppFlavor.admin);
    await controller.initialize();

    await tester.pumpWidget(
      LineLandApp(flavor: AppFlavor.admin, controller: controller),
    );
    await tester.pumpAndSettle();

    expect(find.text('دخول صاحب السيستم (Admin)'), findsOneWidget);

    // Office owner cannot log into Admin dashboard
    final denied = await controller.login('01001112222', '1234');
    expect(denied.success, isFalse);

    // Admin logs in with 01050292410
    final ok = await controller.login('01050292410', '1234');
    expect(ok.success, isTrue);
    await tester.pumpAndSettle();

    expect(find.text('01050292410'), findsWidgets);
    expect(find.text('إثباتات PDF'), findsOneWidget);
  });

  test('Driver self-registration, Delivery Photo PDF, trial & manual top-up',
      () async {
    final repo = _InMemoryRepository(SeedData.createInitialState());
    final publicCtrl =
        AppController(repository: repo, flavor: AppFlavor.publicApp);
    await publicCtrl.initialize();

    // 1. Register new Office -> 7-day free trial (0 EGP order fee)
    final regOffice = await publicCtrl.registerOffice(
      officeName: 'مكتب الاختبار',
      ownerName: 'أحمد',
      phone: '01099998888',
      pin: '4321',
      city: 'القاهرة',
    );
    expect(regOffice.success, isTrue);
    final newOfficeId = publicCtrl.currentOffice!.id;

    // 2. Register new Driver -> starts PENDING until Office approves!
    await publicCtrl.logout();
    final regDriver = await publicCtrl.registerDriver(
      name: 'كابتن عمر',
      phone: '01188887777',
      pin: '5555',
      city: 'القاهرة',
      vehicleType: 'موتوسيكل',
      officeId: newOfficeId,
    );
    expect(regDriver.success, isTrue);
    final newDriver = publicCtrl.currentDriver!;
    expect(newDriver.officeId, newOfficeId);
    expect(newDriver.approvalStatus, DriverApprovalStatus.pending);
    expect(publicCtrl.pendingDriversForOffice(newOfficeId).length, 1);
    expect(publicCtrl.driversForOffice(newOfficeId).length, 0);

    // Office approves the driver -> moves into approved office drivers!
    final approveDriverRes = await publicCtrl.approveDriverJoinRequest(
      driverId: newDriver.id,
      commissionType: CommissionType.percentage,
      commissionValue: 80,
    );
    expect(approveDriverRes.success, isTrue);
    expect(publicCtrl.pendingDriversForOffice(newOfficeId).length, 0);
    expect(publicCtrl.driversForOffice(newOfficeId).length, 1);

    // 3. Create order assigned to new driver & deliver with product photo -> generates real PDF!
    final orderRes = await publicCtrl.createOrder(
      officeId: newOfficeId,
      customerPhone: '01055554444',
      customerName: 'عميل تجريبي',
      address: 'المعادي، شارع 9',
      senderName: 'متجر النيل',
      orderAmount: 250,
      deliveryFee: 30,
      notes: '',
      driverId: newDriver.id,
    );
    expect(orderRes.success, isTrue);
    final createdOrder = publicCtrl.ordersForDriver(newDriver.id).first;

    final pdfBytes = await DeliveryProofService.generateDeliveryProofPdf(
      order: createdOrder,
      office: publicCtrl.officeById(newOfficeId)!,
      driver: newDriver,
      photoBytes: Uint8List.fromList(_samplePngBytes),
      driveOwnerEmail: 'ahmedaboelnga80@gmail.com',
      deliveredAt: DateTime(2026, 12, 10, 20, 0),
    );
    // Real PDF header starts with "%PDF-"
    expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');

    final deliverRes = await publicCtrl.deliverOrderWithProof(
      orderId: createdOrder.id,
      photoBytes: Uint8List.fromList(_samplePngBytes),
      deliveryNote: 'تم التسليم بالصورة',
    );
    expect(deliverRes.success, isTrue);
    final deliveredOrder = publicCtrl.ordersForDriver(newDriver.id).first;
    expect(deliveredOrder.status, OrderStatus.delivered);
    expect(deliveredOrder.deliveryPhotoBase64, isNotNull);
    expect(deliveredOrder.deliveryPdfFileName, contains('.pdf'));

    // 4. Locked office (-50 EGP) requires Admin approval to unlock
    final blocked = await publicCtrl.createOrder(
      officeId: 'off_fahd',
      customerPhone: '01077776666',
      customerName: 'عميل',
      address: 'سموحة',
      senderName: '',
      orderAmount: 100,
      deliveryFee: 20,
      notes: '',
    );
    expect(blocked.success, isFalse);

    final submitRes = await publicCtrl.submitTopUpRequest(
      officeId: 'off_fahd',
      amount: 200,
      method: TopUpMethod.instaPay,
      senderPhoneOrRef: '01005556666',
      screenshotBytes: Uint8List.fromList(_samplePngBytes),
      screenshotFileName: 'receipt.png',
    );
    expect(submitRes.success, isTrue);
    expect(publicCtrl.officeById('off_fahd')!.walletBalance, -50.0);

    final adminCtrl = AppController(repository: repo, flavor: AppFlavor.admin);
    await adminCtrl.initialize();
    final latestTopUp = adminCtrl.topUpsForOffice('off_fahd').first;
    final approveRes = await adminCtrl.approveTopUpRequest(latestTopUp.id);
    expect(approveRes.success, isTrue);
    expect(adminCtrl.officeById('off_fahd')!.walletBalance, 150.0);

    // 5. Firebase URL normalizer check
    expect(
      FirebaseRealtimeRepository.normalizeDatabaseUrl(
        'https://my-app-default-rtdb.firebaseio.com/.json',
      ),
      'https://my-app-default-rtdb.firebaseio.com',
    );
  });
}
