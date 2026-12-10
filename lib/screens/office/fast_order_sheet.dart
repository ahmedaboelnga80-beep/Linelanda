import 'package:flutter/material.dart';

import '../../data/app_controller.dart';
import '../../models/app_models.dart';
import '../../models/billing_engine.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badges.dart';

class FastOrderSheet extends StatefulWidget {
  final AppController controller;
  final DeliveryOffice office;
  final VoidCallback onGoToWallet;

  const FastOrderSheet({
    super.key,
    required this.controller,
    required this.office,
    required this.onGoToWallet,
  });

  @override
  State<FastOrderSheet> createState() => _FastOrderSheetState();
}

class _FastOrderSheetState extends State<FastOrderSheet> {
  final _phoneCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _senderCtrl = TextEditingController();
  final _amountCtrl = TextEditingController(text: '0');
  final _deliveryFeeCtrl = TextEditingController(text: '30');
  final _notesCtrl = TextEditingController();

  String? _selectedDriverId;
  Customer? _matchedCustomer;
  List<Customer> _suggestions = const [];
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final drivers = _sortedDrivers();
    final firstAvailable =
        drivers.where((d) => d.status == DriverStatus.available).toList();
    if (firstAvailable.isNotEmpty) {
      _selectedDriverId = firstAvailable.first.id;
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _senderCtrl.dispose();
    _amountCtrl.dispose();
    _deliveryFeeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  List<Driver> _sortedDrivers() {
    final drivers = widget.controller.driversForOffice(widget.office.id);
    drivers.sort((a, b) {
      int score(DriverStatus s) => switch (s) {
            DriverStatus.available => 0,
            DriverStatus.busy => 1,
            DriverStatus.offDuty => 2,
          };
      return score(a.status).compareTo(score(b.status));
    });
    return drivers;
  }

  void _onPhoneChanged(String val) {
    final exact =
        widget.controller.findCustomerByPhone(widget.office.id, val);
    final sug = val.trim().length >= 3
        ? widget.controller.searchCustomers(widget.office.id, val)
        : const <Customer>[];

    setState(() {
      _suggestions = exact != null ? const [] : sug;
      if (exact != null && _matchedCustomer?.id != exact.id) {
        _matchedCustomer = exact;
        _nameCtrl.text = exact.name;
        _addressCtrl.text = exact.address;
      } else if (exact == null) {
        _matchedCustomer = null;
      }
    });
  }

  void _applyCustomer(Customer c) {
    setState(() {
      _matchedCustomer = c;
      _suggestions = const [];
      _phoneCtrl.text = c.phone;
      _nameCtrl.text = c.name;
      _addressCtrl.text = c.address;
    });
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final res = await widget.controller.createOrder(
      officeId: widget.office.id,
      customerPhone: _phoneCtrl.text,
      customerName: _nameCtrl.text,
      address: _addressCtrl.text,
      senderName: _senderCtrl.text,
      orderAmount: double.tryParse(_amountCtrl.text.trim()) ?? 0,
      deliveryFee: double.tryParse(_deliveryFeeCtrl.text.trim()) ?? 0,
      notes: _notesCtrl.text,
      driverId: _selectedDriverId,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (res.success) {
      Navigator.of(context).pop(res.message);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final decision = BillingEngine.evaluateOrderCreation(
      widget.office,
      widget.controller.settings,
      DateTime.now(),
    );

    if (!decision.allowed) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.redSoft,
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.lock_rounded, color: AppColors.red, size: 38),
            ),
            const SizedBox(height: 14),
            const Text(
              'لا يمكن تسجيل أوردر جديد حالياً',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              decision.blockReason ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('إغلاق'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onGoToWallet();
                    },
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red),
                    icon: const Icon(Icons.add_card_rounded),
                    label: const Text('اشحن المحفظة الآن'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final drivers = _sortedDrivers();
    final officeOrders = widget.controller.ordersForOffice(widget.office.id);
    final orderVal = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    final delivVal = double.tryParse(_deliveryFeeCtrl.text.trim()) ?? 0;
    final totalCollect = orderVal + delivVal;

    return Padding(
      padding: EdgeInsets.only(
        left: 18,
        right: 18,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.flash_on_rounded,
                    color: AppColors.emerald, size: 24),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'تسجيل أوردر سريع (أقل من 15 ثانية)',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: decision.isFreeTrial
                    ? AppColors.emeraldSoft
                    : (decision.projectedBalance < 0
                        ? AppColors.orangeSoft
                        : AppColors.blueSoft),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                decision.isFreeTrial
                    ? 'الأوردر مجاني بالكامل (ضمن فترة الأسبوع المجاني)'
                    : 'سيتم خصم ${formatEgp(decision.feeToCharge)} فور التسجيل • الرصيد بعد التسجيل: ${formatEgp(decision.projectedBalance)}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: decision.isFreeTrial
                      ? AppColors.emerald
                      : (decision.projectedBalance < 0
                          ? AppColors.orange
                          : AppColors.blue),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _phoneCtrl,
              autofocus: true,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              onChanged: _onPhoneChanged,
              decoration: InputDecoration(
                labelText: 'رقم تليفون العميل (يكمل الاسم والعنوان تلقائياً)',
                hintText: '01xxxxxxxxx',
                prefixIcon: const Icon(Icons.phone_rounded),
                suffixIcon: _matchedCustomer != null
                    ? const Icon(Icons.verified_rounded,
                        color: AppColors.emerald)
                    : null,
              ),
            ),
            if (_matchedCustomer != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  StatusPill(
                    label:
                        'عميل مسجّل سابقاً ✓ (${_matchedCustomer!.ordersCount} أوردرات)',
                    color: AppColors.emerald,
                    backgroundColor: AppColors.emeraldSoft,
                  ),
                ],
              ),
            ],
            if (_suggestions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _suggestions
                    .map((c) => ActionChip(
                          avatar: const Icon(Icons.history_rounded, size: 16),
                          label: Text('${c.name} (${c.phone})'),
                          onPressed: () => _applyCustomer(c),
                        ))
                    .toList(),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم العميل',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _senderCtrl,
                    decoration: const InputDecoration(
                      labelText: 'المحل / المطعم (اختياري)',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'العنوان بالتفصيل',
                hintText: 'المنطقة، الشارع، العمارة، الدور',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amountCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'قيمة الأوردر / COD (ج.م)',
                      prefixIcon: Icon(Icons.shopping_bag_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _deliveryFeeCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'رسوم التوصيل (ج.م)',
                      prefixIcon: Icon(Icons.two_wheeler_outlined),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'ملاحظات للطيار (اختياري)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'اختيار الطيار (بضغطة واحدة):',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('بدون طيار الآن'),
                  selected: _selectedDriverId == null,
                  onSelected: (_) => setState(() => _selectedDriverId = null),
                ),
                ...drivers.map((d) {
                  final activeCount = officeOrders
                      .where((o) => o.driverId == d.id && o.status.isActive)
                      .length;
                  final dotColor = switch (d.status) {
                    DriverStatus.available => AppColors.emerald,
                    DriverStatus.busy => AppColors.blue,
                    DriverStatus.offDuty => AppColors.textMuted,
                  };
                  return ChoiceChip(
                    avatar: CircleAvatar(
                      radius: 5,
                      backgroundColor: dotColor,
                    ),
                    label: Text(
                      '${d.name} (${d.status.arabicLabel}${activeCount > 0 ? ' • $activeCount' : ''})',
                    ),
                    selected: _selectedDriverId == d.id,
                    onSelected: (_) => setState(() => _selectedDriverId = d.id),
                  );
                }),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'المطلوب تحصيله من العميل:',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  Text(
                    formatEgp(totalCollect),
                    style: const TextStyle(
                      color: AppColors.emeraldBright,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: const Icon(Icons.send_rounded),
              label: Text(
                  _submitting ? 'جاري التسجيل...' : 'تسجيل وإرسال الأوردر'),
            ),
          ],
        ),
      ),
    );
  }
}
