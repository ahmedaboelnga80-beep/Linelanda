import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/app_controller.dart';
import '../../models/app_models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badges.dart';

class OrdersTab extends StatefulWidget {
  final AppController controller;
  final DeliveryOffice office;
  final VoidCallback onAddOrderTap;
  final VoidCallback onGoToWallet;

  const OrdersTab({
    super.key,
    required this.controller,
    required this.office,
    required this.onAddOrderTap,
    required this.onGoToWallet,
  });

  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab> {
  String _search = '';
  String _filter = 'all';

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp(String phone, DeliveryOrder order) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final intlPhone = cleaned.startsWith('0') ? '2$cleaned' : cleaned;
    final msg = Uri.encodeComponent(
      'أهلاً ${order.customerName}، أوردرك رقم ${order.code} من ${widget.office.name} في الطريق إليك. المطلوب تحصيله: ${formatEgp(order.totalToCollect)}.',
    );
    final uri = Uri.parse('https://wa.me/$intlPhone?text=$msg');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _openAssignDriverDialog(DeliveryOrder order) {
    final drivers = widget.controller.driversForOffice(widget.office.id);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تعيين طيار للأوردر ${order.code}'),
        content: drivers.isEmpty
            ? const Text('أضف طياراً من تبويب "الطيارين" أولاً.')
            : SizedBox(
                width: 360,
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: drivers.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (_, i) {
                    final d = drivers[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(d.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(d.phone),
                      trailing: DriverStatusBadge(status: d.status),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        final res = await widget.controller
                            .assignDriverToOrder(order.id, d.id);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(res.message),
                            backgroundColor: AppColors.emerald,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = widget.controller.ordersForOffice(widget.office.id);
    final drivers = widget.controller.driversForOffice(widget.office.id);
    final pendingTopUps = widget.controller
        .topUpsForOffice(widget.office.id)
        .where((t) => t.status == TopUpStatus.pending)
        .length;

    final activeCount = orders.where((o) => o.status.isActive).length;
    final deliveredCount =
        orders.where((o) => o.status == OrderStatus.delivered).length;
    final returnedCount =
        orders.where((o) => o.status == OrderStatus.returned).length;
    final availableDrivers =
        drivers.where((d) => d.status == DriverStatus.available).length;

    final filtered = orders.where((o) {
      final matchesFilter = switch (_filter) {
        'active' => o.status.isActive,
        'pending' => o.status == OrderStatus.pending,
        'assigned' =>
            o.status == OrderStatus.assigned || o.status == OrderStatus.pickedUp,
        'delivered' => o.status == OrderStatus.delivered,
        'returned' => o.status == OrderStatus.returned,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (_search.trim().isEmpty) return true;
      final q = _search.trim().toLowerCase();
      return o.customerPhone.contains(q) ||
          o.customerName.toLowerCase().contains(q) ||
          o.code.toLowerCase().contains(q) ||
          o.senderName.toLowerCase().contains(q) ||
          o.address.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
      children: [
        OfficeWalletBanner(
          office: widget.office,
          settings: widget.controller.settings,
          onChargeTap: widget.onGoToWallet,
          pendingTopUpsCount: pendingTopUps,
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 700 ? 4 : 2;
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: cols == 4 ? 1.75 : 1.55,
              children: [
                StatCard(
                  title: 'أوردرات شغالة',
                  value: '$activeCount',
                  icon: Icons.local_shipping_rounded,
                  accent: AppColors.blue,
                ),
                StatCard(
                  title: 'تم التسليم',
                  value: '$deliveredCount',
                  icon: Icons.check_circle_rounded,
                  accent: AppColors.emerald,
                ),
                StatCard(
                  title: 'مرتجعات',
                  value: '$returnedCount',
                  icon: Icons.keyboard_return_rounded,
                  accent: AppColors.red,
                ),
                StatCard(
                  title: 'طيارين متاحين',
                  value: '$availableDrivers / ${drivers.length}',
                  icon: Icons.two_wheeler_rounded,
                  accent: AppColors.purple,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        TextField(
          onChanged: (v) => setState(() => _search = v),
          decoration: const InputDecoration(
            hintText: 'ابحث برقم العميل، الاسم، كود الأوردر أو المحل...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip('الكل (${orders.length})', 'all'),
              _buildFilterChip('شغالة ($activeCount)', 'active'),
              _buildFilterChip('جديد', 'pending'),
              _buildFilterChip('مع الطيار', 'assigned'),
              _buildFilterChip('تم التسليم ($deliveredCount)', 'delivered'),
              _buildFilterChip('مرتجع ($returnedCount)', 'returned'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          EmptyStateCard(
            icon: Icons.inventory_2_outlined,
            title: 'لا توجد أوردرات مطابقة',
            subtitle:
                'اضغط "أوردر جديد" لتسجيل أوردر في أقل من 15 ثانية وإرساله للطيار فوراً.',
            action: FilledButton.icon(
              onPressed: widget.onAddOrderTap,
              icon: const Icon(Icons.add_rounded),
              label: const Text('تسجيل أوردر جديد'),
            ),
          )
        else
          ...filtered.map((order) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildOrderCard(order),
              )),
      ],
    );
  }

  Widget _buildFilterChip(String label, String key) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _filter == key,
        onSelected: (_) => setState(() => _filter = key),
      ),
    );
  }

  Widget _buildOrderCard(DeliveryOrder order) {
    final driver = widget.controller.driverById(order.driverId);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '#${order.code}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: AppColors.navy,
                        ),
                      ),
                      OrderStatusBadge(status: order.status),
                      StatusPill(
                        label: order.wasFreeTrial
                            ? 'مجاني'
                            : '-${order.systemFeeCharged.toStringAsFixed(0)} ج.م',
                        color: order.wasFreeTrial
                            ? AppColors.emerald
                            : AppColors.textSecondary,
                        backgroundColor: order.wasFreeTrial
                            ? AppColors.emeraldSoft
                            : AppColors.background,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<OrderStatus>(
                  tooltip: 'تغيير الحالة',
                  icon: const Icon(Icons.more_vert_rounded, size: 20),
                  onSelected: (status) async {
                    final res = await widget.controller.updateOrderStatus(
                      orderId: order.id,
                      status: status,
                      returnReason:
                          status == OrderStatus.returned ? 'تم التحديث من المكتب' : null,
                    );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(res.message),
                        backgroundColor: AppColors.emerald,
                      ),
                    );
                  },
                  itemBuilder: (_) => OrderStatus.values
                      .map((s) => PopupMenuItem(
                            value: s,
                            child: Text('تعيين كـ: ${s.arabicLabel}'),
                          ))
                      .toList(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.customerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        order.customerPhone,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'اتصال بالعميل',
                  onPressed: () => _callPhone(order.customerPhone),
                  icon: const Icon(Icons.call_rounded, color: AppColors.emerald),
                ),
                IconButton(
                  tooltip: 'واتساب العميل',
                  onPressed: () => _openWhatsApp(order.customerPhone, order),
                  icon: const Icon(Icons.chat_rounded, color: AppColors.blue),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 16, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    order.address,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
            if (order.senderName.isNotEmpty || order.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (order.senderName.isNotEmpty)
                    StatusPill(
                      label: 'المرسل: ${order.senderName}',
                      color: AppColors.navy,
                      backgroundColor: AppColors.background,
                      icon: Icons.storefront_outlined,
                    ),
                  if (order.notes.isNotEmpty)
                    Text(
                      'ملاحظة: ${order.notes}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ],
            if (order.status == OrderStatus.returned &&
                order.returnReason != null &&
                order.returnReason!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'سبب المرتجع: ${order.returnReason}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.red,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (order.deliveryPhotoBase64 != null &&
                order.deliveryPhotoBase64!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.photo_camera_back_rounded,
                        size: 16, color: AppColors.emerald),
                    label: const Text('عرض صورة تسليم المنتج'),
                    onPressed: () {
                      final bytes = base64Decode(order.deliveryPhotoBase64!);
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => Dialog(
                          backgroundColor: AppColors.navy,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'صورة تسليم أوردر #${order.code}',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => Navigator.of(ctx).pop(),
                                      icon: const Icon(Icons.close_rounded,
                                          color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                              Flexible(
                                child: InteractiveViewer(
                                  child: Image.memory(bytes, fit: BoxFit.contain),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  if (order.deliveryPdfUrl != null &&
                      order.deliveryPdfUrl!.isNotEmpty)
                    ActionChip(
                      avatar: const Icon(Icons.picture_as_pdf_rounded,
                          size: 16, color: AppColors.red),
                      label: const Text('فتح PDF على Google Drive'),
                      onPressed: () async {
                        final uri = Uri.tryParse(order.deliveryPdfUrl!);
                        if (uri != null && await canLaunchUrl(uri)) {
                          await launchUrl(uri,
                              mode: LaunchMode.externalApplication);
                        }
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تحصيل: ${formatEgp(order.totalToCollect)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                          color: AppColors.navy,
                        ),
                      ),
                      Text(
                        'أوردر ${formatEgp(order.orderAmount)} + توصيل ${formatEgp(order.deliveryFee)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _openAssignDriverDialog(order),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: driver == null
                          ? AppColors.amberSoft
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: driver == null
                            ? AppColors.amber
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.delivery_dining_rounded,
                          size: 16,
                          color: driver == null
                              ? AppColors.amber
                              : AppColors.navy,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          driver?.name ?? 'تعيين طيار',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: driver == null
                                ? AppColors.amber
                                : AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
