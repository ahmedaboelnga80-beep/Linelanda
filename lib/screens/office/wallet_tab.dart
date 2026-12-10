import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/app_controller.dart';
import '../../models/app_models.dart';
import '../../models/billing_engine.dart';
import '../../theme/app_theme.dart';
import '../../widgets/receipt_viewer.dart';
import '../../widgets/status_badges.dart';

class WalletTab extends StatefulWidget {
  final AppController controller;
  final DeliveryOffice office;

  const WalletTab({
    super.key,
    required this.controller,
    required this.office,
  });

  @override
  State<WalletTab> createState() => _WalletTabState();
}

class _WalletTabState extends State<WalletTab> {
  final _amountCtrl = TextEditingController(text: '250');
  final _senderRefCtrl = TextEditingController();
  final _picker = ImagePicker();

  TopUpMethod _method = TopUpMethod.instaPay;
  Uint8List? _selectedImageBytes;
  String? _selectedFileName;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _senderRefCtrl.text = widget.office.phone;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _senderRefCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 65,
        maxWidth: 1200,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedImageBytes = bytes;
        _selectedFileName = file.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر اختيار الصورة: $e'),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  Future<void> _submitTopUp() async {
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    setState(() => _submitting = true);
    final res = await widget.controller.submitTopUpRequest(
      officeId: widget.office.id,
      amount: amount,
      method: _method,
      senderPhoneOrRef: _senderRefCtrl.text,
      screenshotBytes: _selectedImageBytes,
      screenshotFileName: _selectedFileName,
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (res.success) {
        _selectedImageBytes = null;
        _selectedFileName = null;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? AppColors.emerald : AppColors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final settings = widget.controller.settings;
    final isTrial = BillingEngine.isInFreeTrial(widget.office, now);
    final trialDaysLeft = BillingEngine.remainingTrialDays(widget.office, now);
    final remainingOrders =
        BillingEngine.remainingOrdersBeforeLock(widget.office, settings, now);
    final requests = widget.controller.topUpsForOffice(widget.office.id);
    final ledger = widget.controller.transactionsForOffice(widget.office.id);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        // Hero Wallet Balance Card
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'رصيد محفظة المكتب',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: StatusPill(
                      label: isTrial
                          ? 'أسبوع مجاني (باقي $trialDaysLeft يوم)'
                          : '${formatEgp(settings.orderFeeEgp)} / أوردر',
                      color: AppColors.emeraldBright,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                formatEgp(widget.office.walletBalance),
                style: TextStyle(
                  color: widget.office.walletBalance < 0
                      ? const Color(0xFFFCA5A5)
                      : Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isTrial
                    ? 'الأسبوع الأول مجاني بالكامل. بعد انتهائه يتم خصم ${formatEgp(settings.orderFeeEgp)} عند تسجيل كل أوردر.'
                    : 'حد السماح بالسالب: -${settings.graceLimitEgp.toStringAsFixed(0)} ج.م • متبقي لك $remainingOrders أوردر قبل توقف التسجيل.',
                style: const TextStyle(
                    color: Colors.white70, fontSize: 12.5, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Official Payment Destination Card (01553555992)
        Card(
          color: AppColors.emeraldSoft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.emeraldBright, width: 1.3),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.account_balance_rounded,
                        color: AppColors.emerald),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'بيانات الشحن — إنستاباي أو فودافون كاش',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'رقم التحويل (InstaPay / Vodafone Cash):',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary),
                            ),
                            Text(
                              settings.paymentPhone,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.4,
                                color: AppColors.navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                              ClipboardData(text: settings.paymentPhone));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('تم نسخ الرقم ${settings.paymentPhone}'),
                              backgroundColor: AppColors.emerald,
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: const Text('نسخ الرقم'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'ملاحظة: الرصيد يُضاف لمحفظتك بمجرد مراجعة الإدارة لصورة السكرين شوت وتأكيد استلام التحويل.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Top-up Submission Form
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'رفع صورة السكرين شوت لشحن المحفظة',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<TopUpMethod>(
                  segments: const [
                    ButtonSegment(
                      value: TopUpMethod.instaPay,
                      icon: Icon(Icons.account_balance_rounded, size: 18),
                      label: Text('إنستاباي'),
                    ),
                    ButtonSegment(
                      value: TopUpMethod.vodafoneCash,
                      icon: Icon(Icons.phone_android_rounded, size: 18),
                      label: Text('فودافون كاش'),
                    ),
                  ],
                  selected: {_method},
                  onSelectionChanged: (s) => setState(() => _method = s.first),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['100', '250', '500', '1000']
                      .map((preset) => ActionChip(
                            label: Text('$preset ج.م'),
                            onPressed: () =>
                                setState(() => _amountCtrl.text = preset),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _amountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'المبلغ المحوّل (ج.م)',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _senderRefCtrl,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'رقم المحوّل / المرجع',
                          prefixIcon: Icon(Icons.tag_rounded),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_selectedImageBytes != null) ...[
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          _selectedImageBytes!,
                          height: 180,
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
                          onPressed: () => setState(() {
                            _selectedImageBytes = null;
                            _selectedFileName = null;
                          }),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ] else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.add_photo_alternate_outlined,
                            size: 34, color: AppColors.textMuted),
                        const SizedBox(height: 6),
                        const Text(
                          'أرفق صورة السكرين شوت لإيصال التحويل',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _pickImage(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_outlined,
                                  size: 18),
                              label: const Text('من المعرض'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _pickImage(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt_outlined,
                                  size: 18),
                              label: const Text('الكاميرا'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _submitting ? null : _submitTopUp,
                  icon: const Icon(Icons.upload_rounded),
                  label: Text(_submitting
                      ? 'جاري إرسال الإيصال...'
                      : 'إرسال طلب الشحن للإدارة'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Top-up Requests List
        const Text(
          'طلبات الشحن المرسلة',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        if (requests.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'لم ترسل أي طلب شحن حتى الآن.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          ...requests.map((req) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${formatEgp(req.amount)} • ${req.method.arabicLabel}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                            TopUpStatusBadge(status: req.status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatArabicDateTime(req.createdAt),
                          style: const TextStyle(
                              fontSize: 11.5, color: AppColors.textMuted),
                        ),
                        if (req.adminNote != null &&
                            req.adminNote!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'رد الإدارة: ${req.adminNote}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: req.status == TopUpStatus.rejected
                                  ? AppColors.red
                                  : AppColors.emerald,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        ReceiptPreviewWidget(
                          request: req,
                          recipientPhone: settings.paymentPhone,
                          height: 120,
                        ),
                      ],
                    ),
                  ),
                ),
              )),
        const SizedBox(height: 14),

        // Ledger
        const Text(
          'كشف حساب المحفظة (الحركات المالية)',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        if (ledger.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'لا توجد حركات خصم أو شحن حتى الآن.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ledger.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (_, i) {
                final tx = ledger[i];
                final isPositive = tx.amount >= 0;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isPositive
                        ? AppColors.emeraldSoft
                        : AppColors.redSoft,
                    child: Icon(
                      isPositive
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      color: isPositive ? AppColors.emerald : AppColors.red,
                      size: 18,
                    ),
                  ),
                  title: Text(
                    tx.description,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(formatArabicDateTime(tx.createdAt),
                      style: const TextStyle(fontSize: 11.5)),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatEgp(tx.amount, showSign: true),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                          color:
                              isPositive ? AppColors.emerald : AppColors.red,
                        ),
                      ),
                      Text(
                        'الرصيد: ${formatEgp(tx.balanceAfter)}',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
