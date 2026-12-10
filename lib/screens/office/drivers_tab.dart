import 'package:flutter/material.dart';

import '../../data/app_controller.dart';
import '../../models/app_models.dart';
import '../../models/billing_engine.dart';
import '../../theme/app_theme.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badges.dart';

class DriversTab extends StatelessWidget {
  final AppController controller;
  final DeliveryOffice office;

  const DriversTab({
    super.key,
    required this.controller,
    required this.office,
  });

  void _openAddDriverDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final pinCtrl = TextEditingController(text: '1234');
    final commCtrl = TextEditingController(text: '80');
    var commType = CommissionType.percentage;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة طيار / مندوب جديد'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الطيار',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم الموبايل (للدخول للتطبيق)',
                    hintText: '01xxxxxxxxx',
                    prefixIcon: Icon(Icons.phone_android_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'الرقم السري للمندوب (PIN)',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<CommissionType>(
                  initialValue: commType,
                  decoration: const InputDecoration(
                    labelText: 'نظام عمولة الطيار',
                  ),
                  items: CommissionType.values
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.arabicLabel),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() {
                        commType = v;
                        commCtrl.text =
                            v == CommissionType.percentage ? '80' : '20';
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: commCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: commType == CommissionType.percentage
                        ? 'النسبة % من رسوم التوصيل'
                        : 'المبلغ الثابت للأوردر (ج.م)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                final res = await controller.addDriver(
                  officeId: office.id,
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
                  pin: pinCtrl.text,
                  commissionType: commType,
                  commissionValue: double.tryParse(commCtrl.text.trim()) ?? 80,
                );
                if (!ctx.mounted) return;
                if (res.success) {
                  Navigator.of(ctx).pop();
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res.message),
                    backgroundColor:
                        res.success ? AppColors.emerald : AppColors.red,
                  ),
                );
              },
              child: const Text('إضافة الطيار'),
            ),
          ],
        ),
      ),
    );
  }

  void _openLinkExistingDriverDialog(BuildContext context) {
    final phoneCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ربط مندوب مسجّل بالفعل'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'لو المندوب عمل حساب لنفسه من بوابة المندوب، اكتب رقم موبايله لربطه بمكتبك فوراً:',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'رقم موبايل المندوب',
                hintText: '01xxxxxxxxx',
                prefixIcon: Icon(Icons.phone_android_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () async {
              final res = await controller.linkDriverByPhoneToOffice(
                officeId: office.id,
                driverPhone: phoneCtrl.text,
              );
              if (!ctx.mounted) return;
              if (res.success) Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(res.message),
                  backgroundColor:
                      res.success ? AppColors.emerald : AppColors.red,
                ),
              );
            },
            child: const Text('ربط بالمكتب'),
          ),
        ],
      ),
    );
  }

  void _openApproveDriverDialog(BuildContext context, Driver driver) {
    final commCtrl =
        TextEditingController(text: driver.commissionValue.toStringAsFixed(0));
    var commType = driver.commissionType;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('قبول المندوب ${driver.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الموبايل: ${driver.phone} • ${driver.vehicleType} • ${driver.city}',
                style:
                    const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<CommissionType>(
                initialValue: commType,
                decoration: const InputDecoration(
                  labelText: 'تحديد نظام عمولة المندوب',
                ),
                items: CommissionType.values
                    .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(t.arabicLabel),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setDialogState(() {
                      commType = v;
                      commCtrl.text =
                          v == CommissionType.percentage ? '80' : '20';
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: commCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: commType == CommissionType.percentage
                      ? 'النسبة % من التوصيل'
                      : 'مبلغ ثابت للأوردر (ج.م)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(ctx).pop();
                final res = await controller.approveDriverJoinRequest(
                  driverId: driver.id,
                  commissionType: commType,
                  commissionValue: double.tryParse(commCtrl.text.trim()) ?? 80,
                );
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(res.message),
                    backgroundColor: AppColors.emerald,
                  ),
                );
              },
              icon: const Icon(Icons.verified_rounded, size: 18),
              label: const Text('تأكيد وقبول المندوب'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final drivers = controller.driversForOffice(office.id);
    final pendingDrivers = controller.pendingDriversForOffice(office.id);
    final orders = controller.ordersForOffice(office.id);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        if (pendingDrivers.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.amberSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.amber, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_add_alt_rounded,
                        color: AppColors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'طلبات انضمام مناديب جدد بانتظار موافقتك (${pendingDrivers.length})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...pendingDrivers.map((pd) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pd.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                            color: AppColors.navy,
                                          ),
                                        ),
                                        Text(
                                          '${pd.phone} • ${pd.vehicleType} • ${pd.city}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const StatusPill(
                                    label: 'طلب جديد',
                                    color: AppColors.amber,
                                    backgroundColor: AppColors.amberSoft,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: FilledButton.icon(
                                      onPressed: () =>
                                          _openApproveDriverDialog(context, pd),
                                      icon: const Icon(Icons.check_rounded,
                                          size: 18),
                                      label: const Text('قبول المندوب'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.red,
                                        side: const BorderSide(
                                            color: AppColors.red),
                                      ),
                                      onPressed: () async {
                                        final messenger =
                                            ScaffoldMessenger.of(context);
                                        final res = await controller
                                            .rejectDriverJoinRequest(pd.id);
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(res.message),
                                            backgroundColor: AppColors.red,
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.close_rounded,
                                          size: 17),
                                      label: const Text('رفض'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'إدارة الطيارين وحالاتهم',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                Text(
                  'شاهد مين متاح ومين في أوردر، وأضف أو اربط أي مندوب.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _openLinkExistingDriverDialog(context),
                  icon: const Icon(Icons.link_rounded, size: 18),
                  label: const Text('ربط مندوب مسجّل'),
                ),
                FilledButton.icon(
                  onPressed: () => _openAddDriverDialog(context),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text('إضافة طيار'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (drivers.isEmpty)
          EmptyStateCard(
            icon: Icons.two_wheeler_outlined,
            title: 'لا يوجد طيارين مسجلين بعد',
            subtitle:
                'أضف طيارين مكتبك عشان تقدر تبعتلهم الأوردرات بضغطة زر وتقفل عُهدتهم آخر اليوم.',
            action: FilledButton.icon(
              onPressed: () => _openAddDriverDialog(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('إضافة أول طيار'),
            ),
          )
        else
          ...drivers.map((driver) {
            final custody = BillingEngine.calculateDriverCustody(
              office: office,
              driver: driver,
              officeOrders: orders,
            );
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.navy,
                            foregroundColor: Colors.white,
                            child: Text(
                              driver.name.isNotEmpty
                                  ? driver.name.characters.first
                                  : 'ط',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  driver.name,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                                Text(
                                  'دخول المندوب: ${driver.phone} • PIN: ${driver.pin}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DriverStatusBadge(status: driver.status),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          StatusPill(
                            label:
                                'عمولة: ${driver.commissionType == CommissionType.percentage ? '${driver.commissionValue.toStringAsFixed(0)}%' : formatEgp(driver.commissionValue)}',
                            color: AppColors.navy,
                            backgroundColor: AppColors.background,
                          ),
                          StatusPill(
                            label: 'شغال الآن: ${custody.activeOrdersCount}',
                            color: AppColors.blue,
                            backgroundColor: AppColors.blueSoft,
                          ),
                          StatusPill(
                            label:
                                'عُهدة في إيده: ${formatEgp(custody.totalCashCollected)}',
                            color: AppColors.emerald,
                            backgroundColor: AppColors.emeraldSoft,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<DriverStatus>(
                        segments: const [
                          ButtonSegment(
                              value: DriverStatus.available,
                              label: Text('متاح')),
                          ButtonSegment(
                              value: DriverStatus.busy,
                              label: Text('في أوردر')),
                          ButtonSegment(
                              value: DriverStatus.offDuty,
                              label: Text('إجازة')),
                        ],
                        selected: {driver.status},
                        onSelectionChanged: (selected) async {
                          await controller.updateDriverStatus(
                              driver.id, selected.first);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
