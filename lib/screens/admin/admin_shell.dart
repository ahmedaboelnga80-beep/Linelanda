import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/app_controller.dart';
import '../../models/app_models.dart';
import '../../models/billing_engine.dart';
import '../../services/delivery_proof_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/receipt_viewer.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badges.dart';
import '../auth/server_settings_dialog.dart';

class AdminShell extends StatefulWidget {
  final AppController controller;

  const AdminShell({super.key, required this.controller});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;
  TopUpStatus? _topUpFilter;

  late final TextEditingController _phoneCtrl;
  late final TextEditingController _instaCtrl;
  late final TextEditingController _feeCtrl;
  late final TextEditingController _trialDaysCtrl;
  late final TextEditingController _graceCtrl;
  late final TextEditingController _lowThresholdCtrl;
  late final TextEditingController _driveEmailCtrl;
  late final TextEditingController _driveWebhookCtrl;
  late final TextEditingController _adminPhoneCtrl;
  final _adminNewPinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final s = widget.controller.settings;
    _phoneCtrl = TextEditingController(text: s.paymentPhone);
    _instaCtrl = TextEditingController(text: s.instaPayHandle);
    _feeCtrl = TextEditingController(text: s.orderFeeEgp.toStringAsFixed(0));
    _trialDaysCtrl = TextEditingController(text: s.trialDays.toString());
    _graceCtrl =
        TextEditingController(text: s.graceLimitEgp.toStringAsFixed(0));
    _lowThresholdCtrl = TextEditingController(
        text: s.lowBalanceThresholdEgp.toStringAsFixed(0));
    _driveEmailCtrl = TextEditingController(text: s.driveOwnerEmail);
    _driveWebhookCtrl = TextEditingController(text: s.driveWebhookUrl);
    _adminPhoneCtrl = TextEditingController(
      text: widget.controller.currentUser?.phone ?? s.paymentPhone,
    );
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _instaCtrl.dispose();
    _feeCtrl.dispose();
    _trialDaysCtrl.dispose();
    _graceCtrl.dispose();
    _lowThresholdCtrl.dispose();
    _driveEmailCtrl.dispose();
    _driveWebhookCtrl.dispose();
    _adminPhoneCtrl.dispose();
    _adminNewPinCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.red : AppColors.emerald,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;
    final pendingTopUpsCount = widget.controller.state.topUpRequests
        .where((r) => r.status == TopUpStatus.pending)
        .length;
    final proofCount = widget.controller.state.orders
        .where((o) =>
            o.deliveryPhotoBase64 != null && o.deliveryPhotoBase64!.isNotEmpty)
        .length;

    final destinations = [
      const NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard_rounded),
        label: 'نظرة عامة',
      ),
      NavigationDestination(
        icon: Badge(
          isLabelVisible: pendingTopUpsCount > 0,
          label: Text('$pendingTopUpsCount'),
          child: const Icon(Icons.receipt_long_outlined),
        ),
        selectedIcon: Badge(
          isLabelVisible: pendingTopUpsCount > 0,
          label: Text('$pendingTopUpsCount'),
          child: const Icon(Icons.receipt_long_rounded),
        ),
        label: 'طلبات الشحن',
      ),
      const NavigationDestination(
        icon: Icon(Icons.store_outlined),
        selectedIcon: Icon(Icons.store_rounded),
        label: 'المكاتب',
      ),
      NavigationDestination(
        icon: Badge(
          isLabelVisible: proofCount > 0,
          label: Text('$proofCount'),
          child: const Icon(Icons.picture_as_pdf_outlined),
        ),
        selectedIcon: Badge(
          isLabelVisible: proofCount > 0,
          label: Text('$proofCount'),
          child: const Icon(Icons.picture_as_pdf_rounded),
        ),
        label: 'إثباتات PDF',
      ),
      const NavigationDestination(
        icon: Icon(Icons.tune_outlined),
        selectedIcon: Icon(Icons.tune_rounded),
        label: 'الإعدادات',
      ),
    ];

    final body = switch (_selectedIndex) {
      0 => _buildOverviewTab(pendingTopUpsCount, proofCount),
      1 => _buildTopUpsTab(),
      2 => _buildOfficesTab(),
      3 => _buildDeliveryProofsTab(),
      _ => _buildSettingsTab(),
    };

    return Scaffold(
      appBar: AppBar(
        title: const BrandLogo(size: 34, lightText: true),
        actions: [
          IconButton(
            tooltip: 'ربط Firebase وقاعدة البيانات',
            onPressed: () =>
                showServerSettingsDialog(context, widget.controller),
            icon: Icon(
              widget.controller.isFirebaseConnected
                  ? Icons.local_fire_department_rounded
                  : Icons.cloud_sync_rounded,
              color: widget.controller.isFirebaseConnected
                  ? AppColors.emeraldBright
                  : Colors.white,
            ),
          ),
          if (widget.controller.isRemoteMode)
            IconButton(
              tooltip: 'تحديث الآن',
              onPressed: () async {
                final res = await widget.controller.refreshState();
                if (!mounted) return;
                _showSnack(res.message, isError: !res.success);
              },
              icon: const Icon(Icons.sync_rounded),
            ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => widget.controller.logout(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: Colors.white,
                  destinations: destinations
                      .map((d) => NavigationRailDestination(
                            icon: d.icon,
                            selectedIcon: d.selectedIcon,
                            label: Text(d.label),
                          ))
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: destinations,
            ),
    );
  }

  Widget _buildOverviewTab(int pendingTopUpsCount, int proofCount) {
    final now = DateTime.now();
    final state = widget.controller.state;
    final settings = state.settings;
    final offices = state.offices;

    final trialOffices =
        offices.where((o) => BillingEngine.isInFreeTrial(o, now)).length;
    final lockedOffices = offices
        .where((o) =>
            BillingEngine.evaluateWalletHealth(o, settings, now) ==
            OfficeWalletHealth.lockedGraceExceeded)
        .length;
    final totalOrders = state.orders.length;
    final totalOrderFeesEarned = state.orders.fold<double>(
      0,
      (sum, o) => sum + o.systemFeeCharged,
    );
    final totalApprovedTopUps = state.topUpRequests
        .where((r) => r.status == TopUpStatus.approved)
        .fold<double>(0, (sum, r) => sum + r.amount);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Live Firebase & Google Drive Status Strip
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusPill(
                      label: widget.controller.connectionLabel,
                      color: widget.controller.isFirebaseConnected
                          ? AppColors.emerald
                          : AppColors.blue,
                      backgroundColor: widget.controller.isFirebaseConnected
                          ? AppColors.emeraldSoft
                          : AppColors.blueSoft,
                      icon: widget.controller.isFirebaseConnected
                          ? Icons.local_fire_department_rounded
                          : Icons.storage_rounded,
                    ),
                    StatusPill(
                      label: settings.driveWebhookUrl.isNotEmpty
                          ? 'Google Drive متصل ✓ (${settings.driveOwnerEmail})'
                          : 'Drive: ${settings.driveOwnerEmail} (أضف رابط Script)',
                      color: settings.driveWebhookUrl.isNotEmpty
                          ? AppColors.emerald
                          : AppColors.amber,
                      backgroundColor: settings.driveWebhookUrl.isNotEmpty
                          ? AppColors.emeraldSoft
                          : AppColors.amberSoft,
                      icon: Icons.add_to_drive_rounded,
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      showServerSettingsDialog(context, widget.controller),
                  icon: const Icon(Icons.cloud_sync_rounded, size: 17),
                  label: const Text('إعداد Firebase'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (pendingTopUpsCount > 0) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.amberSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.amber),
            ),
            child: Row(
              children: [
                const Icon(Icons.notifications_active_rounded,
                    color: AppColors.amber, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'يوجد $pendingTopUpsCount طلب شحن بانتظار المراجعة',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: AppColors.navy,
                        ),
                      ),
                      Text(
                        'راجع صور التحويل على ${settings.paymentPhone} واضغط تأكيد لإضافة الرصيد.',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: () => setState(() => _selectedIndex = 1),
                  child: const Text('مراجعة الآن'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.navy, AppColors.navyLight],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'حساب استقبال التحويلات المعتمد (إنستاباي / فودافون كاش)',
                style: TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      settings.paymentPhone,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: AppColors.emeraldBright,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                          ClipboardData(text: settings.paymentPhone));
                      _showSnack('تم نسخ الرقم ${settings.paymentPhone}');
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('نسخ'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  const _MiniDarkChip('إنستاباي + فودافون كاش'),
                  _MiniDarkChip(
                      '${formatEgp(settings.orderFeeEgp)} / أوردر عند التسجيل'),
                  _MiniDarkChip('أول ${settings.trialDays} أيام مجاناً'),
                  _MiniDarkChip(
                      'حد سماح -${settings.graceLimitEgp.toStringAsFixed(0)} ج.م'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxis = constraints.maxWidth >= 750 ? 3 : 2;
            return GridView.count(
              crossAxisCount: crossAxis,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: crossAxis == 3 ? 1.85 : 1.32,
              children: [
                StatCard(
                  title: 'إجمالي المكاتب',
                  value: '${offices.length}',
                  subtitle: '$trialOffices في الأسبوع المجاني',
                  icon: Icons.store_rounded,
                  accent: AppColors.navy,
                  onTap: () => setState(() => _selectedIndex = 2),
                ),
                StatCard(
                  title: 'طلبات شحن معلّقة',
                  value: '$pendingTopUpsCount',
                  subtitle: 'بانتظار مراجعة السكرين شوت',
                  icon: Icons.hourglass_top_rounded,
                  accent: AppColors.amber,
                  onTap: () => setState(() => _selectedIndex = 1),
                ),
                StatCard(
                  title: 'إيرادات الأوردرات',
                  value: formatEgp(totalOrderFeesEarned),
                  subtitle: 'من إجمالي $totalOrders أوردر',
                  icon: Icons.payments_rounded,
                  accent: AppColors.emerald,
                ),
                StatCard(
                  title: 'إجمالي الشحن المؤكد',
                  value: formatEgp(totalApprovedTopUps),
                  subtitle: 'إنستاباي + فودافون كاش',
                  icon: Icons.account_balance_wallet_rounded,
                  accent: AppColors.blue,
                ),
                StatCard(
                  title: 'مكاتب موقوفة (-50)',
                  value: '$lockedOffices',
                  subtitle: 'تحتاج شحن محفظة',
                  icon: Icons.lock_rounded,
                  accent: AppColors.red,
                  onTap: () => setState(() => _selectedIndex = 2),
                ),
                StatCard(
                  title: 'إثباتات التسليم PDF',
                  value: '$proofCount',
                  subtitle: '${state.drivers.length} مندوب مسجّل',
                  icon: Icons.picture_as_pdf_rounded,
                  accent: AppColors.purple,
                  onTap: () => setState(() => _selectedIndex = 3),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildTopUpsTab() {
    final all = widget.controller.allTopUpRequests;
    final filtered = _topUpFilter == null
        ? all
        : all.where((r) => r.status == _topUpFilter).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text('الكل (${all.length})'),
              selected: _topUpFilter == null,
              onSelected: (_) => setState(() => _topUpFilter = null),
            ),
            ChoiceChip(
              label: Text(
                  'قيد المراجعة (${all.where((r) => r.status == TopUpStatus.pending).length})'),
              selected: _topUpFilter == TopUpStatus.pending,
              onSelected: (_) =>
                  setState(() => _topUpFilter = TopUpStatus.pending),
            ),
            ChoiceChip(
              label: const Text('تم التأكيد'),
              selected: _topUpFilter == TopUpStatus.approved,
              onSelected: (_) =>
                  setState(() => _topUpFilter = TopUpStatus.approved),
            ),
            ChoiceChip(
              label: const Text('مرفوض'),
              selected: _topUpFilter == TopUpStatus.rejected,
              onSelected: (_) =>
                  setState(() => _topUpFilter = TopUpStatus.rejected),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          EmptyStateCard(
            icon: Icons.receipt_long_outlined,
            title: 'لا توجد طلبات شحن في هذا القسم',
            subtitle:
                'عندما يرفع أي مكتب صورة تحويل إنستاباي أو فودافون كاش على ${widget.controller.settings.paymentPhone} ستظهر هنا فوراً للمراجعة.',
          )
        else
          ...filtered.map((req) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildTopUpCard(req),
              )),
      ],
    );
  }

  Widget _buildTopUpCard(TopUpRequest req) {
    final office = widget.controller.officeById(req.officeId);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        req.officeName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${req.method.arabicLabel} • ${formatArabicDateTime(req.createdAt)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TopUpStatusBadge(status: req.status),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('المبلغ المحوّل',
                          style: TextStyle(
                              fontSize: 11.5, color: AppColors.textSecondary)),
                      Text(
                        formatEgp(req.amount),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.emerald,
                        ),
                      ),
                    ],
                  ),
                  if (office != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('رصيد المكتب الحالي',
                            style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary)),
                        Text(
                          formatEgp(office.walletBalance),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: office.walletBalance < 0
                                ? AppColors.red
                                : AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            if (req.senderPhoneOrRef.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'رقم المحوّل / المرجع: ${req.senderPhoneOrRef}',
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 12),
            ReceiptPreviewWidget(
              request: req,
              recipientPhone: widget.controller.settings.paymentPhone,
              height: 180,
            ),
            if (req.adminNote != null && req.adminNote!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'ملاحظة الإدارة: ${req.adminNote}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (req.status == TopUpStatus.pending) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () => _confirmApproveTopUp(req),
                      icon: const Icon(Icons.verified_rounded),
                      label: const Text('تأكيد وإضافة الرصيد'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmRejectTopUp(req),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.red,
                        side: const BorderSide(color: AppColors.red),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('رفض'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _confirmApproveTopUp(TopUpRequest req) {
    final noteCtrl = TextEditingController(
        text: 'تم تأكيد الاستلام على ${widget.controller.settings.paymentPhone}');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد شحن الرصيد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'سيتم إضافة ${formatEgp(req.amount)} إلى محفظة "${req.officeName}" فوراً.',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'ملاحظة التأكيد (اختياري)',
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
              Navigator.of(ctx).pop();
              final res = await widget.controller.approveTopUpRequest(
                req.id,
                adminNote: noteCtrl.text,
              );
              if (!mounted) return;
              _showSnack(res.message, isError: !res.success);
            },
            child: const Text('تأكيد وإضافة'),
          ),
        ],
      ),
    );
  }

  void _confirmRejectTopUp(TopUpRequest req) {
    final reasonCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رفض طلب الشحن'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'سبب الرفض (يظهر لصاحب المكتب)',
            hintText: 'مثال: صورة التحويل غير واضحة أو لم يصل المبلغ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final res = await widget.controller.rejectTopUpRequest(
                req.id,
                reason: reasonCtrl.text,
              );
              if (!mounted) return;
              _showSnack(res.message, isError: !res.success);
            },
            child: const Text('تأكيد الرفض'),
          ),
        ],
      ),
    );
  }

  Widget _buildOfficesTab() {
    final offices = widget.controller.state.offices;
    final settings = widget.controller.settings;
    final now = DateTime.now();

    if (offices.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: EmptyStateCard(
          icon: Icons.store_outlined,
          title: 'لا توجد مكاتب مسجلة بعد',
          subtitle: 'أي مكتب جديد يسجّل في تطبيق LINE LAND سيظهر هنا تلقائياً.',
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: offices.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final office = offices[index];
        final health =
            BillingEngine.evaluateWalletHealth(office, settings, now);
        final ordersCount =
            widget.controller.ordersForOffice(office.id).length;
        final driversCount =
            widget.controller.driversForOffice(office.id).length;
        final trialDaysLeft = BillingEngine.remainingTrialDays(office, now);

        final (statusText, statusColor, statusBg) = switch (health) {
          OfficeWalletHealth.freeTrial => (
              'أسبوع مجاني (باقي $trialDaysLeft يوم)',
              AppColors.emerald,
              AppColors.emeraldSoft
            ),
          OfficeWalletHealth.healthy => (
              'نشط',
              AppColors.emerald,
              AppColors.emeraldSoft
            ),
          OfficeWalletHealth.lowBalance => (
              'رصيد منخفض',
              AppColors.amber,
              AppColors.amberSoft
            ),
          OfficeWalletHealth.inGraceZone => (
              'داخل حد السماح',
              AppColors.orange,
              AppColors.orangeSoft
            ),
          OfficeWalletHealth.lockedGraceExceeded => (
              'موقوف (-50 ج.م)',
              AppColors.red,
              AppColors.redSoft
            ),
          OfficeWalletHealth.manuallySuspended => (
              'موقوف إدارياً',
              AppColors.red,
              AppColors.redSoft
            ),
        };

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            office.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          Text(
                            '${office.ownerName} • ${office.phone} • ${office.city}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusPill(
                      label: statusText,
                      color: statusColor,
                      backgroundColor: statusBg,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _OfficeMiniMetric(
                        label: 'رصيد المحفظة',
                        value: formatEgp(office.walletBalance),
                        valueColor: office.walletBalance < 0
                            ? AppColors.red
                            : AppColors.emerald,
                      ),
                    ),
                    Expanded(
                      child: _OfficeMiniMetric(
                        label: 'الأوردرات',
                        value: '$ordersCount',
                      ),
                    ),
                    Expanded(
                      child: _OfficeMiniMetric(
                        label: 'المناديب',
                        value: '$driversCount',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _openBalanceAdjustDialog(office),
                      icon: const Icon(Icons.account_balance_wallet_outlined,
                          size: 17),
                      label: const Text('تعديل الرصيد'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res =
                            await widget.controller.adminExtendTrial(office.id, 7);
                        if (!mounted) return;
                        _showSnack(res.message);
                      },
                      icon: const Icon(Icons.card_giftcard_rounded, size: 17),
                      label: const Text('+7 أيام مجاناً'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res = await widget.controller
                            .adminToggleOfficeSuspension(
                                office.id, !office.isManuallySuspended);
                        if (!mounted) return;
                        _showSnack(res.message);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: office.isManuallySuspended
                            ? AppColors.emerald
                            : AppColors.red,
                      ),
                      icon: Icon(
                        office.isManuallySuspended
                            ? Icons.play_circle_outline_rounded
                            : Icons.pause_circle_outline_rounded,
                        size: 17,
                      ),
                      label: Text(
                          office.isManuallySuspended ? 'تفعيل المكتب' : 'إيقاف'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDeliveryProofsTab() {
    final ordersWithProof = widget.controller.state.orders
        .where((o) =>
            o.deliveryPhotoBase64 != null && o.deliveryPhotoBase64!.isNotEmpty)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: AppColors.navy,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'أرشيف إثباتات التسليم (PDF + صور المنتجات)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'حساب Google Drive المستلم: ${widget.controller.settings.driveOwnerEmail}',
                  style: const TextStyle(
                    color: AppColors.emeraldBright,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (ordersWithProof.isEmpty)
          EmptyStateCard(
            icon: Icons.picture_as_pdf_outlined,
            title: 'لا توجد صور تسليم مسجّلة حتى الآن',
            subtitle:
                'عندما يصور أي مندوب المنتج أثناء التسليم سيتم إنشاء ملف PDF تلقائياً ورفعه على Google Drive (${widget.controller.settings.driveOwnerEmail}) وسيظهر هنا فوراً.',
          )
        else
          ...ordersWithProof.map((order) {
            final office = widget.controller.officeById(order.officeId);
            final driver = widget.controller.driverById(order.driverId);
            final bytes = base64Decode(order.deliveryPhotoBase64!);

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
                          Expanded(
                            child: Text(
                              '#${order.code} • ${office?.name ?? ''} • ${driver?.name ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          StatusPill(
                            label: order.deliveryPdfUploaded
                                ? 'مرفوع على Drive ✓'
                                : 'محفوظ محلياً',
                            color: order.deliveryPdfUploaded
                                ? AppColors.emerald
                                : AppColors.amber,
                            backgroundColor: order.deliveryPdfUploaded
                                ? AppColors.emeraldSoft
                                : AppColors.amberSoft,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'العميل: ${order.customerName} (${order.customerPhone}) • التحصيل: ${formatEgp(order.totalToCollect)}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          bytes,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (order.deliveryPdfUrl != null &&
                              order.deliveryPdfUrl!.isNotEmpty)
                            FilledButton.icon(
                              onPressed: () async {
                                final uri = Uri.tryParse(order.deliveryPdfUrl!);
                                if (uri != null && await canLaunchUrl(uri)) {
                                  await launchUrl(uri,
                                      mode: LaunchMode.externalApplication);
                                }
                              },
                              icon: const Icon(Icons.picture_as_pdf_rounded,
                                  size: 17),
                              label: const Text('فتح PDF على Google Drive'),
                            )
                          else
                            OutlinedButton.icon(
                              onPressed: () async {
                                final res = await widget.controller
                                    .retryUploadDeliveryProofPdf(order.id);
                                if (!mounted) return;
                                _showSnack(res.message, isError: !res.success);
                              },
                              icon: const Icon(Icons.cloud_upload_rounded,
                                  size: 17),
                              label: const Text('رفع ملف PDF إلى Drive الآن'),
                            ),
                        ],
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

  void _openBalanceAdjustDialog(DeliveryOffice office) {
    final amountCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    var isAdd = true;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('تعديل رصيد ${office.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('إضافة (+)')),
                  ButtonSegment(value: false, label: Text('خصم (-)')),
                ],
                selected: {isAdd},
                onSelectionChanged: (s) =>
                    setDialogState(() => isAdd = s.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'المبلغ (ج.م)',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'السبب / الملاحظة',
                  hintText: 'مثال: شحن يدوي كاش أو بونص',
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
                final val = double.tryParse(amountCtrl.text.trim());
                if (val == null || val <= 0) return;
                Navigator.of(ctx).pop();
                final res = await widget.controller.adminAdjustOfficeBalance(
                  officeId: office.id,
                  delta: isAdd ? val : -val,
                  reason: reasonCtrl.text,
                );
                if (!mounted) return;
                _showSnack(res.message);
              },
              child: const Text('تنفيذ'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Payment & Pricing Settings
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'إعدادات الدفع والتسعير (LINE LAND)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'أي تعديل هنا يتزامن فوراً لجميع مكاتب الدليفري في شاشة المحفظة.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم محفظة فودافون كاش / التحويل',
                    prefixIcon: Icon(Icons.phone_android_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _instaCtrl,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم أو عنوان إنستاباي (InstaPay)',
                    prefixIcon: Icon(Icons.account_balance_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _feeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'سعر الأوردر (ج.م)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _trialDaysCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'أيام التجربة المجانية',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _graceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'حد السماح بالسالب (ج.م)',
                          helperText: '50 تعني الحد الأقصى -50 ج.م',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _lowThresholdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'تنبيه انخفاض الرصيد (ج.م)',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 2. Google Drive PDF Auto-Upload Settings
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.add_to_drive_rounded, color: AppColors.emerald),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'إعدادات رفع PDF إثبات التسليم على Google Drive',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    '1) افتح script.google.com بحساب ahmedaboelnga80@gmail.com\n'
                    '2) اضغط "نسخ كود Google Drive Script" بالأسفل والصقه في مشروع جديد\n'
                    '3) اضغط Deploy -> New deployment -> Web app (Execute as: Me / Access: Anyone)\n'
                    '4) الصق الرابط (ينتهي بـ /exec) هنا واضغط حفظ!',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.navy,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _driveEmailCtrl,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'حساب Google Drive المستلم',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _driveWebhookCtrl,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رابط Google Drive Script (Web App URL)',
                    hintText: 'https://script.google.com/macros/s/.../exec',
                    prefixIcon: Icon(Icons.link_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(const ClipboardData(
                      text: DeliveryProofService.googleAppsScriptTemplate,
                    ));
                    _showSnack(
                        'تم نسخ كود Google Drive Script! الصقه في script.google.com');
                  },
                  icon: const Icon(Icons.copy_all_rounded, size: 18),
                  label: const Text('نسخ كود Google Drive Script'),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () async {
                    final next = widget.controller.settings.copyWith(
                      paymentPhone: _phoneCtrl.text.trim().isEmpty
                          ? '01050292410'
                          : _phoneCtrl.text.trim(),
                      instaPayHandle: _instaCtrl.text.trim().isEmpty
                          ? '01050292410'
                          : _instaCtrl.text.trim(),
                      orderFeeEgp: double.tryParse(_feeCtrl.text.trim()) ?? 2.0,
                      trialDays: int.tryParse(_trialDaysCtrl.text.trim()) ?? 7,
                      graceLimitEgp:
                          double.tryParse(_graceCtrl.text.trim()) ?? 50.0,
                      lowBalanceThresholdEgp:
                          double.tryParse(_lowThresholdCtrl.text.trim()) ??
                              50.0,
                      driveOwnerEmail: _driveEmailCtrl.text.trim().isEmpty
                          ? 'ahmedaboelnga80@gmail.com'
                          : _driveEmailCtrl.text.trim(),
                      driveWebhookUrl: _driveWebhookCtrl.text.trim(),
                    );
                    final res =
                        await widget.controller.updateSystemSettings(next);
                    if (!mounted) return;
                    _showSnack(res.message);
                  },
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('حفظ جميع إعدادات السيستم و Drive'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 3. Admin Security & Production Clean Reset
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'أمان حساب الإدارة والتشغيل الفعلي',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _adminPhoneCtrl,
                        textDirection: TextDirection.ltr,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'رقم موبايل الأدمن',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _adminNewPinCtrl,
                        textDirection: TextDirection.ltr,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'PIN جديد',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final res = await widget.controller.updateAdminCredentials(
                      phone: _adminPhoneCtrl.text,
                      newPin: _adminNewPinCtrl.text,
                    );
                    if (!mounted) return;
                    _showSnack(res.message, isError: !res.success);
                  },
                  icon: const Icon(Icons.lock_reset_rounded, size: 18),
                  label: const Text('تحديث بيانات دخول الأدمن'),
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.red,
                    side: const BorderSide(color: AppColors.red),
                  ),
                  onPressed: () async {
                    final res =
                        await widget.controller.clearDemoDataForProduction();
                    if (!mounted) return;
                    _showSnack(res.message);
                  },
                  icon: const Icon(Icons.cleaning_services_rounded, size: 18),
                  label: const Text('مسح بيانات التجربة والبدء الفعلي النظيف'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniDarkChip extends StatelessWidget {
  final String text;
  const _MiniDarkChip(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _OfficeMiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _OfficeMiniMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: valueColor ?? AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}
