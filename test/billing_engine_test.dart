import 'package:flutter_test/flutter_test.dart';
import 'package:line_land/models/app_models.dart';
import 'package:line_land/models/billing_engine.dart';

void main() {
  const settings = SystemSettings(
    brandName: 'LINE LAND',
    paymentPhone: '01050292410',
    instaPayHandle: '01050292410',
    orderFeeEgp: 2.0,
    trialDays: 7,
    graceLimitEgp: 50.0,
    lowBalanceThresholdEgp: 50.0,
    driveOwnerEmail: 'ahmedaboelnga80@gmail.com',
  );

  final now = DateTime(2026, 12, 10, 12, 0);

  DeliveryOffice makeOffice({
    required DateTime trialEndsAt,
    required double balance,
    bool suspended = false,
    bool contributionEnabled = false,
  }) {
    return DeliveryOffice(
      id: 'off_test',
      name: 'مكتب تجريبي',
      ownerName: 'أحمد',
      phone: '01000000000',
      city: 'القاهرة',
      createdAt: now.subtract(const Duration(days: 10)),
      trialEndsAt: trialEndsAt,
      walletBalance: balance,
      isManuallySuspended: suspended,
      driverContributionEnabled: contributionEnabled,
      driverContributionEgp: 1.0,
    );
  }

  group('BillingEngine - Trial, 2 EGP immediate fee & -50 EGP grace limit', () {
    test('allows free orders (0 EGP) during 7-day trial', () {
      final office = makeOffice(
        trialEndsAt: now.add(const Duration(days: 4)),
        balance: 0,
      );

      final decision =
          BillingEngine.evaluateOrderCreation(office, settings, now);

      expect(decision.allowed, isTrue);
      expect(decision.isFreeTrial, isTrue);
      expect(decision.feeToCharge, 0);
      expect(decision.projectedBalance, 0);
      expect(BillingEngine.remainingTrialDays(office, now), 4);
    });

    test('deducts 2 EGP immediately on order creation after trial ends', () {
      final office = makeOffice(
        trialEndsAt: now.subtract(const Duration(days: 1)),
        balance: 14,
      );

      final decision =
          BillingEngine.evaluateOrderCreation(office, settings, now);

      expect(decision.allowed, isTrue);
      expect(decision.isFreeTrial, isFalse);
      expect(decision.feeToCharge, 2.0);
      expect(decision.projectedBalance, 12.0);
    });

    test('allows negative balance up to exactly -50 EGP grace limit', () {
      final officeAtMinus48 = makeOffice(
        trialEndsAt: now.subtract(const Duration(days: 5)),
        balance: -48,
      );

      final decision =
          BillingEngine.evaluateOrderCreation(officeAtMinus48, settings, now);

      expect(decision.allowed, isTrue);
      expect(decision.feeToCharge, 2.0);
      expect(decision.projectedBalance, -50.0);
      expect(
        BillingEngine.remainingOrdersBeforeLock(officeAtMinus48, settings, now),
        1,
      );
    });

    test('blocks order creation once balance would drop below -50 EGP', () {
      final officeAtMinus50 = makeOffice(
        trialEndsAt: now.subtract(const Duration(days: 5)),
        balance: -50,
      );

      final decision =
          BillingEngine.evaluateOrderCreation(officeAtMinus50, settings, now);

      expect(decision.allowed, isFalse);
      expect(decision.blockReason, contains('01050292410'));
      expect(
        BillingEngine.evaluateWalletHealth(officeAtMinus50, settings, now),
        OfficeWalletHealth.lockedGraceExceeded,
      );
      expect(
        BillingEngine.remainingOrdersBeforeLock(officeAtMinus50, settings, now),
        0,
      );
    });

    test('blocks order creation when office is manually suspended', () {
      final office = makeOffice(
        trialEndsAt: now.add(const Duration(days: 5)),
        balance: 500,
        suspended: true,
      );

      final decision =
          BillingEngine.evaluateOrderCreation(office, settings, now);

      expect(decision.allowed, isFalse);
      expect(
        BillingEngine.evaluateWalletHealth(office, settings, now),
        OfficeWalletHealth.manuallySuspended,
      );
    });
  });

  group('BillingEngine - Daily Driver Custody Settlement', () {
    const driver = Driver(
      id: 'drv_1',
      officeId: 'off_test',
      name: 'كابتن كريم',
      phone: '01112223333',
      pin: '1234',
      commissionType: CommissionType.percentage,
      commissionValue: 80,
    );

    final orders = [
      DeliveryOrder(
        id: 'o1',
        code: 'LL-1',
        officeId: 'off_test',
        customerPhone: '0101',
        customerName: 'عميل 1',
        address: 'مدينة نصر',
        orderAmount: 200,
        deliveryFee: 30,
        systemFeeCharged: 2,
        wasFreeTrial: false,
        driverId: 'drv_1',
        status: OrderStatus.delivered,
        createdAt: now,
        updatedAt: now,
      ),
      DeliveryOrder(
        id: 'o2',
        code: 'LL-2',
        officeId: 'off_test',
        customerPhone: '0102',
        customerName: 'عميل 2',
        address: 'المعادي',
        orderAmount: 100,
        deliveryFee: 20,
        systemFeeCharged: 2,
        wasFreeTrial: false,
        driverId: 'drv_1',
        status: OrderStatus.delivered,
        createdAt: now,
        updatedAt: now,
      ),
      DeliveryOrder(
        id: 'o3',
        code: 'LL-3',
        officeId: 'off_test',
        customerPhone: '0103',
        customerName: 'عميل 3',
        address: 'الزمالك',
        orderAmount: 150,
        deliveryFee: 25,
        systemFeeCharged: 2,
        wasFreeTrial: false,
        driverId: 'drv_1',
        status: OrderStatus.returned,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    test('computes cash collected, commission, and net due without contribution',
        () {
      final office = makeOffice(
        trialEndsAt: now.subtract(const Duration(days: 1)),
        balance: 100,
        contributionEnabled: false,
      );

      final summary = BillingEngine.calculateDriverCustody(
        office: office,
        driver: driver,
        officeOrders: orders,
      );

      expect(summary.deliveredCount, 2);
      expect(summary.returnedCount, 1);
      expect(summary.totalOrderAmount, 300);
      expect(summary.totalDeliveryFees, 50);
      expect(summary.totalCashCollected, 350);
      expect(summary.grossDriverCommission, 40); // 80% of 50
      expect(summary.driverSystemContribution, 0);
      expect(summary.netDriverEarnings, 40);
      expect(summary.netDueToOffice, 310); // 350 - 40
      expect(summary.officeNetProfit, 10); // 50 - 40
    });

    test('deducts optional 1 EGP/order driver contribution when enabled', () {
      final office = makeOffice(
        trialEndsAt: now.subtract(const Duration(days: 1)),
        balance: 100,
        contributionEnabled: true,
      );

      final summary = BillingEngine.calculateDriverCustody(
        office: office,
        driver: driver,
        officeOrders: orders,
      );

      expect(summary.driverSystemContribution, 2); // 1 EGP x 2 delivered
      expect(summary.netDriverEarnings, 38); // 40 - 2
      expect(summary.netDueToOffice, 312); // 350 - 38
      expect(summary.officeNetProfit, 12); // 50 - 38
    });
  });
}
