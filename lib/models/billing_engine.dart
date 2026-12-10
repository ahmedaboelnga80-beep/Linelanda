import 'app_models.dart';

enum OfficeWalletHealth {
  freeTrial,
  healthy,
  lowBalance,
  inGraceZone,
  lockedGraceExceeded,
  manuallySuspended,
}

class OrderBillingDecision {
  final bool allowed;
  final double feeToCharge;
  final bool isFreeTrial;
  final double projectedBalance;
  final String? blockReason;

  const OrderBillingDecision({
    required this.allowed,
    required this.feeToCharge,
    required this.isFreeTrial,
    required this.projectedBalance,
    this.blockReason,
  });
}

class DriverCustodySummary {
  final Driver driver;
  final List<DeliveryOrder> unsettledDeliveredOrders;
  final List<DeliveryOrder> unsettledReturnedOrders;
  final int activeOrdersCount;
  final double totalOrderAmount;
  final double totalDeliveryFees;
  final double totalCashCollected;
  final double grossDriverCommission;
  final double driverSystemContribution;
  final double netDriverEarnings;
  final double netDueToOffice;
  final double officeNetProfit;

  const DriverCustodySummary({
    required this.driver,
    required this.unsettledDeliveredOrders,
    required this.unsettledReturnedOrders,
    required this.activeOrdersCount,
    required this.totalOrderAmount,
    required this.totalDeliveryFees,
    required this.totalCashCollected,
    required this.grossDriverCommission,
    required this.driverSystemContribution,
    required this.netDriverEarnings,
    required this.netDueToOffice,
    required this.officeNetProfit,
  });

  int get deliveredCount => unsettledDeliveredOrders.length;
  int get returnedCount => unsettledReturnedOrders.length;
  bool get hasUnsettledActivity => deliveredCount > 0 || returnedCount > 0;
}

class BillingEngine {
  static bool isInFreeTrial(DeliveryOffice office, DateTime now) {
    return now.isBefore(office.trialEndsAt);
  }

  static int remainingTrialDays(DeliveryOffice office, DateTime now) {
    if (!isInFreeTrial(office, now)) return 0;
    final diff = office.trialEndsAt.difference(now);
    final days = (diff.inHours / 24).ceil();
    return days < 1 ? 1 : days;
  }

  static double minAllowedBalance(SystemSettings settings) {
    return -settings.graceLimitEgp.abs();
  }

  static int remainingOrdersBeforeLock(
    DeliveryOffice office,
    SystemSettings settings,
    DateTime now,
  ) {
    if (office.isManuallySuspended) return 0;
    if (isInFreeTrial(office, now)) return 999999;
    if (settings.orderFeeEgp <= 0) return 999999;
    final availableHeadroom =
        office.walletBalance + settings.graceLimitEgp.abs();
    if (availableHeadroom < settings.orderFeeEgp) return 0;
    return (availableHeadroom / settings.orderFeeEgp).floor();
  }

  static OfficeWalletHealth evaluateWalletHealth(
    DeliveryOffice office,
    SystemSettings settings,
    DateTime now,
  ) {
    if (office.isManuallySuspended) {
      return OfficeWalletHealth.manuallySuspended;
    }
    if (isInFreeTrial(office, now)) {
      return OfficeWalletHealth.freeTrial;
    }
    final minAllowed = minAllowedBalance(settings);
    if (office.walletBalance - settings.orderFeeEgp < minAllowed) {
      return OfficeWalletHealth.lockedGraceExceeded;
    }
    if (office.walletBalance < 0) {
      return OfficeWalletHealth.inGraceZone;
    }
    if (office.walletBalance <= settings.lowBalanceThresholdEgp) {
      return OfficeWalletHealth.lowBalance;
    }
    return OfficeWalletHealth.healthy;
  }

  /// Evaluates whether an office can register a new order right now.
  /// Business rules:
  /// 1. First 7 days (trial) = free (0 EGP).
  /// 2. After trial = 2 EGP deducted IMMEDIATELY when creating each new order.
  /// 3. Grace limit = -50 EGP. If balance - fee < -50 EGP, block order creation
  ///    until Super Admin approves a top-up transfer.
  static OrderBillingDecision evaluateOrderCreation(
    DeliveryOffice office,
    SystemSettings settings,
    DateTime now,
  ) {
    if (office.isManuallySuspended) {
      return OrderBillingDecision(
        allowed: false,
        feeToCharge: 0,
        isFreeTrial: false,
        projectedBalance: office.walletBalance,
        blockReason:
            'حساب المكتب موقوف مؤقتاً من إدارة ${settings.brandName}. تواصل على ${settings.paymentPhone}.',
      );
    }

    if (isInFreeTrial(office, now)) {
      return OrderBillingDecision(
        allowed: true,
        feeToCharge: 0,
        isFreeTrial: true,
        projectedBalance: office.walletBalance,
      );
    }

    final fee = settings.orderFeeEgp;
    final projected = office.walletBalance - fee;
    final minAllowed = minAllowedBalance(settings);

    if (projected < minAllowed - 1e-9) {
      return OrderBillingDecision(
        allowed: false,
        feeToCharge: fee,
        isFreeTrial: false,
        projectedBalance: projected,
        blockReason:
            'تم الوصول لحد السماح (${minAllowed.toStringAsFixed(0)} ج.م). حوّل رصيد على ${settings.paymentPhone} (إنستاباي / فودافون كاش) وارفع صورة السكرين شوت لتفعيل المحفظة.',
      );
    }

    return OrderBillingDecision(
      allowed: true,
      feeToCharge: fee,
      isFreeTrial: false,
      projectedBalance: projected,
    );
  }

  static DriverCustodySummary calculateDriverCustody({
    required DeliveryOffice office,
    required Driver driver,
    required List<DeliveryOrder> officeOrders,
  }) {
    final driverOrders =
        officeOrders.where((o) => o.driverId == driver.id).toList();

    final unsettledDelivered = driverOrders
        .where((o) => o.status == OrderStatus.delivered && !o.isSettled)
        .toList();
    final unsettledReturned = driverOrders
        .where((o) => o.status == OrderStatus.returned && !o.isSettled)
        .toList();
    final activeCount = driverOrders.where((o) => o.status.isActive).length;

    double totalOrderAmount = 0;
    double totalDeliveryFees = 0;
    double grossCommission = 0;

    for (final order in unsettledDelivered) {
      totalOrderAmount += order.orderAmount;
      totalDeliveryFees += order.deliveryFee;
      if (driver.commissionType == CommissionType.percentage) {
        grossCommission += order.deliveryFee * (driver.commissionValue / 100.0);
      } else {
        grossCommission += driver.commissionValue;
      }
    }

    final totalCashCollected = totalOrderAmount + totalDeliveryFees;
    final contribution = office.driverContributionEnabled
        ? unsettledDelivered.length * office.driverContributionEgp
        : 0.0;
    final netDriverEarnings =
        (grossCommission - contribution).clamp(0.0, double.infinity);
    final netDueToOffice = totalCashCollected - netDriverEarnings;
    final officeNetProfit = totalDeliveryFees - netDriverEarnings;

    return DriverCustodySummary(
      driver: driver,
      unsettledDeliveredOrders: unsettledDelivered,
      unsettledReturnedOrders: unsettledReturned,
      activeOrdersCount: activeCount,
      totalOrderAmount: totalOrderAmount,
      totalDeliveryFees: totalDeliveryFees,
      totalCashCollected: totalCashCollected,
      grossDriverCommission: grossCommission,
      driverSystemContribution: contribution,
      netDriverEarnings: netDriverEarnings,
      netDueToOffice: netDueToOffice,
      officeNetProfit: officeNetProfit,
    );
  }
}
