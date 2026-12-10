import 'package:flutter/material.dart';

import '../../data/app_controller.dart';
import '../../models/app_models.dart';
import '../../models/billing_engine.dart';
import '../../theme/app_theme.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badges.dart';

class CustodyTab extends StatelessWidget {
  final AppController controller;
  final DeliveryOffice office;

  const CustodyTab({
    super.key,
    required this.controller,
    required this.office,
  });

  @override
  Widget build(BuildContext context) {
    final drivers = controller.driversForOffice(office.id);
    final orders = controller.ordersForOffice(office.id);
    final settlements = controller.settlementsForOffice(office.id);

    final summaries = drivers
        .map((d) => BillingEngine.calculateDriverCustody(
              office: office,
              driver: d,
              officeOrders: orders,
            ))
        .toList();

    final totalCashHeld =
        summaries.fold<double>(0, (s, e) => s + e.totalCashCollected);
    final totalDueToOffice =
        summaries.fold<double>(0, (s, e) => s + e.netDueToOffice);
    final totalOfficeProfit =
        summaries.fold<double>(0, (s, e) => s + e.officeNetProfit);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        Card(
          color: AppColors.navy,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'تقفيل العُهدة اليومية للمناديب',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'حساب تلقائي لكل طيار: سلّم كام، رجّع كام، عمولته كام، وعليه كام للمكتب بالظبط.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DarkMetric(
                          'كاش مع الطيارين', formatEgp(totalCashHeld)),
                    ),
                    Expanded(
                      child: _DarkMetric(
                          'توريد صافي للمكتب', formatEgp(totalDueToOffice),
                          highlight: true),
                    ),
                    Expanded(
                      child: _DarkMetric(
                          'صافي ربح التوصيل', formatEgp(totalOfficeProfit)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: SwitchListTile.adaptive(
            value: office.driverContributionEnabled,
            onChanged: (v) => controller.toggleDriverContribution(
              officeId: office.id,
              enabled: v,
              amount: 1.0,
            ),
            title: const Text(
              'ميزة اختيارية: مساهمة المندوب في السيستم (1 ج.م / أوردر)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            subtitle: const Text(
              'عند التفعيل، يتم خصم 1 ج.م عن كل أوردر مسلَّم من عمولة المندوب لصالح المكتب تلقائياً في شاشة التقفيل.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'حساب الطيارين المفتوح (غير مقفّل)',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 10),
        if (summaries.isEmpty)
          const EmptyStateCard(
            icon: Icons.calculate_outlined,
            title: 'لا يوجد طيارين للحساب',
            subtitle: 'أضف طيارين وسجّل أوردرات ليظهر حساب العُهدة هنا.',
          )
        else
          ...summaries.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildDriverCustodyCard(context, s),
              )),
        if (settlements.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'سجل التقفيلات السابقة',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          ...settlements.map((st) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.emeraldSoft,
                      child: Icon(Icons.task_alt_rounded,
                          color: AppColors.emerald),
                    ),
                    title: Text(
                      '${st.driverName} (${st.deliveredCount} مسلّم • ${st.returnedCount} مرتجع)',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    subtitle: Text(formatArabicDateTime(st.settledAt)),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatEgp(st.netDueToOffice),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.emerald,
                            fontSize: 14,
                          ),
                        ),
                        const Text('تم التوريد',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                ),
              )),
        ],
      ],
    );
  }

  Widget _buildDriverCustodyCard(
      BuildContext context, DriverCustodySummary summary) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    summary.driver.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                StatusPill(
                  label: 'مسلّم: ${summary.deliveredCount}',
                  color: AppColors.emerald,
                  backgroundColor: AppColors.emeraldSoft,
                ),
                const SizedBox(width: 6),
                StatusPill(
                  label: 'مرتجع: ${summary.returnedCount}',
                  color: AppColors.red,
                  backgroundColor: AppColors.redSoft,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _LineRow('قيمة الأوردرات (COD)', formatEgp(summary.totalOrderAmount)),
            _LineRow('رسوم التوصيل', formatEgp(summary.totalDeliveryFees)),
            _LineRow(
              'إجمالي التحصيل النقدي في إيد الطيار',
              formatEgp(summary.totalCashCollected),
              bold: true,
            ),
            const Divider(height: 16),
            _LineRow(
                'عمولة الطيار', formatEgp(summary.grossDriverCommission)),
            if (summary.driverSystemContribution > 0)
              _LineRow(
                'خصم مساهمة السيستم (1 ج.م × ${summary.deliveredCount})',
                '-${formatEgp(summary.driverSystemContribution)}',
                valueColor: AppColors.amber,
              ),
            _LineRow(
              'صافي مستحق للطيار',
              formatEgp(summary.netDriverEarnings),
              valueColor: AppColors.blue,
              bold: true,
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.emeraldSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'صافي المطلوب توريده للمكتب:',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatEgp(summary.netDueToOffice),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.emerald,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: summary.hasUnsettledActivity
                    ? () async {
                        final res = await controller.settleDriverCustody(
                            office.id, summary.driver.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(res.message),
                            backgroundColor: res.success
                                ? AppColors.emerald
                                : AppColors.red,
                          ),
                        );
                      }
                    : null,
                icon: const Icon(Icons.task_alt_rounded),
                label: Text(summary.hasUnsettledActivity
                    ? 'تأكيد استلام وتقفيل عُهدة ${summary.driver.name}'
                    : 'لا توجد عُهدة مفتوحة حالياً'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const _LineRow(
    this.label,
    this.value, {
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: bold ? AppColors.navy : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 14 : 13,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              color: valueColor ?? AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _DarkMetric(this.label, this.value, {this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: highlight ? AppColors.emeraldBright : Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
