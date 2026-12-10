import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/app_controller.dart';
import '../../models/app_models.dart';
import '../../models/billing_engine.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badges.dart';

class DriverShell extends StatefulWidget {
  final AppController controller;

  const DriverShell({super.key, required this.controller});

  @override
  State<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends State<DriverShell> {
  int _tabIndex = 0;
  final _picker = ImagePicker();

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openDeliveryPhotoSheet(DeliveryOrder order) async {
    Uint8List? photoBytes;
    final noteCtrl = TextEditingController();
    var uploading = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> pick(ImageSource source) async {
            final messenger = ScaffoldMessenger.of(context);
            try {
              final file = await _picker.pickImage(
                source: source,
                imageQuality: 70,
                maxWidth: 1200,
              );
              if (file == null) return;
              final bytes = await file.readAsBytes();
              if (!ctx.mounted) return;
              setSheetState(() => photoBytes = bytes);
            } catch (e) {
              if (!mounted) return;
              messenger.showSnackBar(
                SnackBar(
                  content: Text('تعذر فتح الكاميرا/المعرض: $e'),
                  backgroundColor: AppColors.red,
                ),
              );
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.camera_enhance_rounded,
                          color: AppColors.emerald, size: 24),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'إثبات تسليم الأوردر #${order.code}',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: uploading ? null : () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'صوّر المنتج أثناء التسليم؛ سيتم تحويل الصورة تلقائياً إلى ملف PDF ورفعه على Google Drive (${widget.controller.settings.driveOwnerEmail}).',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (photoBytes != null) ...[
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            photoBytes!,
                            height: 220,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: IconButton(
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.red,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: uploading
                                ? null
                                : () => setSheetState(() => photoBytes = null),
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ),
                      ],
                    ),
                  ] else
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.add_a_photo_outlined,
                              size: 42, color: AppColors.emerald),
                          const SizedBox(height: 8),
                          const Text(
                            'التقط صورة واضحة للمنتج عند التسليم',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => pick(ImageSource.camera),
                                icon: const Icon(Icons.camera_alt_rounded,
                                    size: 18),
                                label: const Text('تصوير بالكاميرا'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => pick(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined,
                                    size: 18),
                                label: const Text('من المعرض'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظة تسليم (اختياري)',
                      hintText: 'مثال: تم التسليم للعميل شخصياً وتحصيل الكاش',
                      prefixIcon: Icon(Icons.note_add_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: (photoBytes == null || uploading)
                        ? null
                        : () async {
                            setSheetState(() => uploading = true);
                            final res = await widget.controller
                                .deliverOrderWithProof(
                              orderId: order.id,
                              photoBytes: photoBytes!,
                              deliveryNote: noteCtrl.text,
                            );
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(res.message),
                                backgroundColor: res.success
                                    ? AppColors.emerald
                                    : AppColors.red,
                                duration: const Duration(seconds: 4),
                              ),
                            );
                          },
                    icon: uploading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.picture_as_pdf_rounded),
                    label: Text(uploading
                        ? 'جاري إنشاء ملف PDF والرفع على Drive...'
                        : 'تأكيد التسليم ورفع PDF على Google Drive'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _callCustomer(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp(String phone, DeliveryOrder order) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final intl = cleaned.startsWith('0') ? '2$cleaned' : cleaned;
    final msg = Uri.encodeComponent(
      'السلام عليكم ${order.customerName}، أنا المندوب وفي طريقي لتسليم أوردر #${order.code}.',
    );
    final uri = Uri.parse('https://wa.me/$intl?text=$msg');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openMaps(String address) async {
    final query = Uri.encodeComponent(address);
    final uri =
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _markOrder(DeliveryOrder order, OrderStatus status,
      {String? reason}) async {
    final res = await widget.controller.updateOrderStatus(
      orderId: order.id,
      status: status,
      returnReason: reason,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: status == OrderStatus.returned
            ? AppColors.red
            : AppColors.emerald,
      ),
    );
  }

  void _openReturnDialog(DeliveryOrder order) {
    final reasons = [
      'العميل لم يرد على الهاتف',
      'العميل رفض استلام الأوردر',
      'العنوان غير صحيح',
      'العميل طلب تأجيل الموعد',
    ];
    String selected = reasons.first;
    final customCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('تسجيل مرتجع للأوردر #${order.code}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioGroup<String>(
                  groupValue: selected,
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selected = v);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: reasons
                        .map((r) => RadioListTile<String>(
                              contentPadding: EdgeInsets.zero,
                              title: Text(r, style: const TextStyle(fontSize: 13.5)),
                              value: r,
                            ))
                        .toList(),
                  ),
                ),
                TextField(
                  controller: customCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة إضافية (اختياري)',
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
              style: FilledButton.styleFrom(backgroundColor: AppColors.red),
              onPressed: () {
                final reason = customCtrl.text.trim().isNotEmpty
                    ? '$selected — ${customCtrl.text.trim()}'
                    : selected;
                Navigator.of(ctx).pop();
                _markOrder(order, OrderStatus.returned, reason: reason);
              },
              child: const Text('تأكيد المرتجع'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final driver = widget.controller.currentDriver;
    final office = widget.controller.currentOffice;

    if (driver == null) {
      return Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => widget.controller.logout(),
            child: const Text('العودة لتسجيل الدخول'),
          ),
        ),
      );
    }

    if (office == null || driver.approvalStatus != DriverApprovalStatus.approved) {
      final allOffices = widget.controller.state.offices;
      final isPending = office != null &&
          driver.approvalStatus == DriverApprovalStatus.pending;
      final isRejected = driver.approvalStatus == DriverApprovalStatus.rejected;

      return Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF064E3B),
          title: Text('أهلاً ${driver.name} — واجهة المندوب'),
          actions: [
            if (widget.controller.isRemoteMode)
              IconButton(
                tooltip: 'تحديث حالة الموافقة',
                onPressed: () => widget.controller.refreshState(),
                icon: const Icon(Icons.sync_rounded),
              ),
            IconButton(
              tooltip: 'تسجيل الخروج',
              onPressed: () => widget.controller.logout(),
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: isPending
                  ? AppColors.amberSoft
                  : (isRejected ? AppColors.redSoft : AppColors.emeraldSoft),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isPending
                              ? Icons.hourglass_top_rounded
                              : (isRejected
                                  ? Icons.block_rounded
                                  : Icons.verified_user_rounded),
                          color: isPending
                              ? AppColors.amber
                              : (isRejected
                                  ? AppColors.red
                                  : AppColors.emerald),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isPending
                                ? 'طلب انضمامك إلى "${office.name}" بانتظار موافقة المكتب'
                                : (isRejected
                                    ? 'تم رفض طلبك السابق — اختر مكتباً آخر للانضمام'
                                    : 'حسابك كمندوب مسجّل بنجاح في قاعدة البيانات!'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isPending
                          ? 'بمجرد أن يضغط صاحب المكتب على "قبول المندوب" ستفتح لك الأوردرات فوراً.\nرقمك: ${driver.phone} • ${driver.vehicleType} • ${driver.city}'
                          : 'رقمك: ${driver.phone} • وسيلة التوصيل: ${driver.vehicleType} • ${driver.city}\nاختر مكتب الدليفري لطلب الانضمام:',
                      style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.45),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (allOffices.isEmpty)
              const EmptyStateCard(
                icon: Icons.store_outlined,
                title: 'لا توجد مكاتب مسجلة حالياً',
                subtitle:
                    'عند تسجيل مكتبك في قاعدة البيانات سيظهر هنا، أو اعطِ رقمك لصاحب المكتب لربطك مباشرة.',
              )
            else ...[
              Text(
                isPending
                    ? 'أو غيّر طلبك لمكتب دليفري آخر:'
                    : 'اختر مكتب الدليفري لإرسال طلب الانضمام:',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              ...allOffices.map((o) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.navy,
                          child: Icon(Icons.storefront_rounded,
                              color: Colors.white),
                        ),
                        title: Text(o.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('${o.city} • ${o.phone}'),
                        trailing: FilledButton(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final res = await widget.controller
                                .joinOfficeAsDriver(
                                    driverId: driver.id, officeId: o.id);
                            if (!mounted) return;
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(res.message),
                                backgroundColor: AppColors.emerald,
                              ),
                            );
                          },
                          child: Text(
                              isPending && o.id == office.id ? 'قيد الطلب' : 'طلب انضمام'),
                        ),
                      ),
                    ),
                  )),
            ],
          ],
        ),
      );
    }

    final driverOrders = widget.controller.ordersForDriver(driver.id);
    final activeOrders =
        driverOrders.where((o) => o.status.isActive).toList();
    final finishedOrders =
        driverOrders.where((o) => !o.status.isActive).toList();
    final custody = BillingEngine.calculateDriverCustody(
      office: office,
      driver: driver,
      officeOrders: widget.controller.ordersForOffice(office.id),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF064E3B),
        title: Row(
          children: [
            const BrandLogo(size: 32, showText: false),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    driver.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    office.name,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.emeraldBright,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (widget.controller.isRemoteMode)
            IconButton(
              tooltip: 'تحديث الأوردرات',
              onPressed: () => widget.controller.refreshState(),
              icon: const Icon(Icons.sync_rounded),
            ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => widget.controller.logout(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: _tabIndex == 0
          ? _buildActiveTab(driver, activeOrders, custody)
          : _buildCustodyTab(driver, finishedOrders, custody),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: activeOrders.isNotEmpty,
              label: Text('${activeOrders.length}'),
              child: const Icon(Icons.delivery_dining_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: activeOrders.isNotEmpty,
              label: Text('${activeOrders.length}'),
              child: const Icon(Icons.delivery_dining_rounded),
            ),
            label: 'أوردراتي الحالية',
          ),
          const NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'عُهدتي وحسابي',
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTab(
    Driver driver,
    List<DeliveryOrder> activeOrders,
    DriverCustodySummary custody,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'حالتك الآن (تظهر فوراً للمكتب):',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<DriverStatus>(
                    segments: const [
                      ButtonSegment(
                          value: DriverStatus.available, label: Text('متاح')),
                      ButtonSegment(
                          value: DriverStatus.busy, label: Text('في أوردر')),
                      ButtonSegment(
                          value: DriverStatus.offDuty, label: Text('إجازة')),
                    ],
                    selected: {driver.status},
                    onSelectionChanged: (s) async {
                      await widget.controller
                          .updateDriverStatus(driver.id, s.first);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'مسلّم غير مقفل',
                value: '${custody.deliveredCount}',
                icon: Icons.check_circle_rounded,
                accent: AppColors.emerald,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                title: 'الكاش اللي معاك',
                value: formatEgp(custody.totalCashCollected),
                icon: Icons.payments_rounded,
                accent: AppColors.navy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'الأوردرات المطلوب توصيلها (${activeOrders.length})',
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 10),
        if (activeOrders.isEmpty)
          const EmptyStateCard(
            icon: Icons.check_circle_outline_rounded,
            title: 'مفيش أوردرات شغالة معاك حالياً',
            subtitle:
                'خلّي حالتك "متاح" عشان المكتب يبعتلك الأوردر الجاي فوراً.',
          )
        else
          ...activeOrders.map((order) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildDriverOrderCard(order),
              )),
      ],
    );
  }

  Widget _buildDriverOrderCard(DeliveryOrder order) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '#${order.code}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: AppColors.navy,
                  ),
                ),
                OrderStatusBadge(status: order.status),
                Text(
                  formatArabicDateTime(order.createdAt),
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'المطلوب تحصيله من العميل',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        Text(
                          '(قيمة الأوردر + التوصيل)',
                          style:
                              TextStyle(color: Colors.white54, fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatEgp(order.totalToCollect),
                    style: const TextStyle(
                      color: AppColors.emeraldBright,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (order.senderName.isNotEmpty) ...[
              StatusPill(
                label: 'الاستلام من: ${order.senderName}',
                color: AppColors.purple,
                backgroundColor: AppColors.purpleSoft,
                icon: Icons.storefront_rounded,
              ),
              const SizedBox(height: 8),
            ],
            Text(
              order.customerName,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_rounded,
                    color: AppColors.emerald, size: 18),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    order.address,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            if (order.notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'ملاحظة: ${order.notes}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _callCustomer(order.customerPhone),
                    icon: const Icon(Icons.call_rounded,
                        size: 18, color: AppColors.emerald),
                    label: const Text('اتصال'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openWhatsApp(order.customerPhone, order),
                    icon: const Icon(Icons.chat_rounded,
                        size: 18, color: AppColors.blue),
                    label: const Text('واتساب'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openMaps(order.address),
                    icon: const Icon(Icons.map_outlined,
                        size: 18, color: AppColors.purple),
                    label: const Text('الخريطة'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (order.status == OrderStatus.assigned) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.blue),
                  onPressed: () => _markOrder(order, OrderStatus.pickedUp),
                  icon: const Icon(Icons.near_me_rounded),
                  label: const Text('استلمت الأوردر (في الطريق للعميل)'),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () => _openDeliveryPhotoSheet(order),
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('تصوير وتسليم (PDF)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.red,
                      side: const BorderSide(color: AppColors.red),
                    ),
                    onPressed: () => _openReturnDialog(order),
                    icon: const Icon(Icons.keyboard_return_rounded, size: 18),
                    label: const Text('مرتجع'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustodyTab(
    Driver driver,
    List<DeliveryOrder> finishedOrders,
    DriverCustodySummary custody,
  ) {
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
                  'ملخص عُهدتك اليوم (قبل التقفيل)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _WhiteRow('أوردرات مسلّمة', '${custody.deliveredCount}'),
                _WhiteRow('أوردرات مرتجعة', '${custody.returnedCount}'),
                _WhiteRow('إجمالي الكاش اللي معاك',
                    formatEgp(custody.totalCashCollected)),
                _WhiteRow('صافي عمولتك', formatEgp(custody.netDriverEarnings),
                    highlight: true),
                const Divider(color: Colors.white24, height: 18),
                _WhiteRow(
                  'المطلوب توريده للمكتب',
                  formatEgp(custody.netDueToOffice),
                  highlight: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'سجل الأوردرات المنتهية (${finishedOrders.length})',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 10),
        if (finishedOrders.isEmpty)
          const EmptyStateCard(
            icon: Icons.history_rounded,
            title: 'لا توجد أوردرات منتهية بعد',
            subtitle: 'الأوردرات التي تسلمها أو ترجعها ستظهر هنا فوراً.',
          )
        else
          ...finishedOrders.map((o) => Padding(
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '#${o.code} • ${o.customerName}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14),
                                  ),
                                  Text(
                                    '${o.isSettled ? 'تم التقفيل ✓' : 'عُهدة مفتوحة'} • ${formatArabicDateTime(o.updatedAt)}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                OrderStatusBadge(status: o.status),
                                const SizedBox(height: 4),
                                Text(
                                  formatEgp(o.totalToCollect),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (o.deliveryPhotoBase64 != null &&
                            o.deliveryPhotoBase64!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              StatusPill(
                                label: o.deliveryPdfUploaded
                                    ? 'PDF مرفوع على Google Drive ✓'
                                    : 'صورة التسليم محفوظة (PDF جاهز)',
                                color: o.deliveryPdfUploaded
                                    ? AppColors.emerald
                                    : AppColors.blue,
                                backgroundColor: o.deliveryPdfUploaded
                                    ? AppColors.emeraldSoft
                                    : AppColors.blueSoft,
                                icon: Icons.picture_as_pdf_rounded,
                              ),
                              if (o.deliveryPdfUrl != null &&
                                  o.deliveryPdfUrl!.isNotEmpty)
                                ActionChip(
                                  avatar: const Icon(Icons.open_in_new_rounded,
                                      size: 15),
                                  label: const Text('فتح PDF على Drive'),
                                  onPressed: () => _openUrl(o.deliveryPdfUrl!),
                                )
                              else if (!o.deliveryPdfUploaded)
                                ActionChip(
                                  avatar: const Icon(Icons.cloud_upload_outlined,
                                      size: 15),
                                  label: const Text('رفع PDF على Drive'),
                                  onPressed: () async {
                                    final res = await widget.controller
                                        .retryUploadDeliveryProofPdf(o.id);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(res.message),
                                        backgroundColor: res.success
                                            ? AppColors.emerald
                                            : AppColors.red,
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              )),
      ],
    );
  }
}

class _WhiteRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _WhiteRow(this.label, this.value, {this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              color: highlight ? AppColors.emeraldBright : Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: highlight ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }
}
