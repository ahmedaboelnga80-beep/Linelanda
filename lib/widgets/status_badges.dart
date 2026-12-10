import 'package:flutter/material.dart';

import '../models/app_models.dart';
import '../models/billing_engine.dart';
import '../theme/app_theme.dart';

String formatEgp(double value, {bool showSign = false}) {
  final isWhole = (value - value.roundToDouble()).abs() < 0.005;
  final formatted =
      isWhole ? value.round().toString() : value.toStringAsFixed(2);
  if (showSign && value > 0) {
    return '+$formatted ج.م';
  }
  return '$formatted ج.م';
}

String formatArabicDateTime(DateTime dt) {
  final day = dt.day.toString().padLeft(2, '0');
  final month = dt.month.toString().padLeft(2, '0');
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour >= 12 ? 'م' : 'ص';
  return '$day/$month  $hour12:$minute $period';
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;
  final IconData? icon;

  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OrderStatusBadge extends StatelessWidget {
  final OrderStatus status;

  const OrderStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, bg, icon) = switch (status) {
      OrderStatus.pending => (
          AppColors.amber,
          AppColors.amberSoft,
          Icons.schedule_rounded
        ),
      OrderStatus.assigned => (
          AppColors.blue,
          AppColors.blueSoft,
          Icons.delivery_dining_rounded
        ),
      OrderStatus.pickedUp => (
          AppColors.purple,
          AppColors.purpleSoft,
          Icons.near_me_rounded
        ),
      OrderStatus.delivered => (
          AppColors.emerald,
          AppColors.emeraldSoft,
          Icons.check_circle_rounded
        ),
      OrderStatus.returned => (
          AppColors.red,
          AppColors.redSoft,
          Icons.keyboard_return_rounded
        ),
      OrderStatus.cancelled => (
          AppColors.textSecondary,
          const Color(0xFFE2E8F0),
          Icons.cancel_rounded
        ),
    };

    return StatusPill(
      label: status.arabicLabel,
      color: color,
      backgroundColor: bg,
      icon: icon,
    );
  }
}

class DriverStatusBadge extends StatelessWidget {
  final DriverStatus status;

  const DriverStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, bg, icon) = switch (status) {
      DriverStatus.available => (
          AppColors.emerald,
          AppColors.emeraldSoft,
          Icons.check_circle_outline_rounded
        ),
      DriverStatus.busy => (
          AppColors.blue,
          AppColors.blueSoft,
          Icons.two_wheeler_rounded
        ),
      DriverStatus.offDuty => (
          AppColors.textSecondary,
          const Color(0xFFE2E8F0),
          Icons.bedtime_outlined
        ),
    };

    return StatusPill(
      label: status.arabicLabel,
      color: color,
      backgroundColor: bg,
      icon: icon,
    );
  }
}

class TopUpStatusBadge extends StatelessWidget {
  final TopUpStatus status;

  const TopUpStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, bg, icon) = switch (status) {
      TopUpStatus.pending => (
          AppColors.amber,
          AppColors.amberSoft,
          Icons.hourglass_top_rounded
        ),
      TopUpStatus.approved => (
          AppColors.emerald,
          AppColors.emeraldSoft,
          Icons.verified_rounded
        ),
      TopUpStatus.rejected => (
          AppColors.red,
          AppColors.redSoft,
          Icons.block_rounded
        ),
    };

    return StatusPill(
      label: status.arabicLabel,
      color: color,
      backgroundColor: bg,
      icon: icon,
    );
  }
}

class OfficeWalletBanner extends StatelessWidget {
  final DeliveryOffice office;
  final SystemSettings settings;
  final VoidCallback onChargeTap;
  final int pendingTopUpsCount;

  const OfficeWalletBanner({
    super.key,
    required this.office,
    required this.settings,
    required this.onChargeTap,
    this.pendingTopUpsCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final health = BillingEngine.evaluateWalletHealth(office, settings, now);
    final remainingOrders =
        BillingEngine.remainingOrdersBeforeLock(office, settings, now);
    final trialDaysLeft = BillingEngine.remainingTrialDays(office, now);

    final (bg, border, accent, icon, title, subtitle, showChargeBtn) =
        switch (health) {
      OfficeWalletHealth.freeTrial => (
          AppColors.emeraldSoft,
          AppColors.emeraldBright,
          AppColors.emerald,
          Icons.card_giftcard_rounded,
          'فترة تجريبية مجانية — متبقي $trialDaysLeft أيام',
          'تسجيل الأوردرات مجاناً بالكامل خلال الأسبوع الأول. بعدها ${formatEgp(settings.orderFeeEgp)} لكل أوردر.',
          false,
        ),
      OfficeWalletHealth.healthy => (
          Colors.white,
          AppColors.border,
          AppColors.emerald,
          Icons.account_balance_wallet_rounded,
          'رصيد المحفظة: ${formatEgp(office.walletBalance)}',
          'سعر تسجيل الأوردر ${formatEgp(settings.orderFeeEgp)} • حد السماح -${settings.graceLimitEgp.toStringAsFixed(0)} ج.م',
          true,
        ),
      OfficeWalletHealth.lowBalance => (
          AppColors.amberSoft,
          AppColors.amber,
          AppColors.amber,
          Icons.warning_amber_rounded,
          'الرصيد منخفض: ${formatEgp(office.walletBalance)}',
          'اشحن محفظتك على ${settings.paymentPhone} (إنستاباي / فودافون كاش) لتفادي الوصول لحد السماح.',
          true,
        ),
      OfficeWalletHealth.inGraceZone => (
          AppColors.orangeSoft,
          AppColors.orange,
          AppColors.orange,
          Icons.priority_high_rounded,
          'أنت داخل حد السماح — الرصيد: ${formatEgp(office.walletBalance)}',
          'متبقي $remainingOrders أوردر فقط قبل توقف تسجيل الأوردرات (الحد الأقصى -${settings.graceLimitEgp.toStringAsFixed(0)} ج.م).',
          true,
        ),
      OfficeWalletHealth.lockedGraceExceeded => (
          AppColors.redSoft,
          AppColors.red,
          AppColors.red,
          Icons.lock_rounded,
          'تم إيقاف تسجيل الأوردرات الجديدة (الرصيد: ${formatEgp(office.walletBalance)})',
          'وصلت لحد السماح (-${settings.graceLimitEgp.toStringAsFixed(0)} ج.م). حوّل على ${settings.paymentPhone} وارفع السكرين شوت لتأكيد الإدارة.',
          true,
        ),
      OfficeWalletHealth.manuallySuspended => (
          AppColors.redSoft,
          AppColors.red,
          AppColors.red,
          Icons.gpp_bad_rounded,
          'الحساب موقوف مؤقتاً من الإدارة',
          'تواصل مع إدارة ${settings.brandName} على ${settings.paymentPhone} لإعادة التفعيل.',
          false,
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border.withValues(alpha: 0.7), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: health == OfficeWalletHealth.healthy
                        ? AppColors.navy
                        : accent,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                if (pendingTopUpsCount > 0) ...[
                  const SizedBox(height: 5),
                  Text(
                    '• يوجد $pendingTopUpsCount طلب شحن قيد مراجعة الإدارة حالياً',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.blue,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showChargeBtn) ...[
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: onChargeTap,
              style: FilledButton.styleFrom(
                backgroundColor:
                    health == OfficeWalletHealth.lockedGraceExceeded
                        ? AppColors.red
                        : AppColors.navy,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              icon: const Icon(Icons.add_card_rounded, size: 18),
              label: const Text('شحن'),
            ),
          ],
        ],
      ),
    );
  }
}
