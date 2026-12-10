import 'package:flutter/material.dart';

import '../../data/app_controller.dart';
import '../../models/app_flavor.dart';
import '../../theme/app_theme.dart';

Future<void> showServerSettingsDialog(
  BuildContext context,
  AppController controller,
) async {
  var selectedMode = controller.backendMode;
  final fbUrlCtrl = TextEditingController(text: controller.firebaseUrl);
  final fbTokenCtrl = TextEditingController(text: controller.firebaseToken);
  final lanUrlCtrl = TextEditingController(text: controller.serverUrl);
  var testing = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.cloud_sync_rounded, color: AppColors.emerald),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'ربط Firebase وقاعدة البيانات',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<BackendMode>(
                  segments: const [
                    ButtonSegment(
                      value: BackendMode.firebase,
                      icon: Icon(Icons.local_fire_department_rounded, size: 17),
                      label: Text('Firebase'),
                    ),
                    ButtonSegment(
                      value: BackendMode.localServer,
                      icon: Icon(Icons.dns_rounded, size: 17),
                      label: Text('سيرفر LAN'),
                    ),
                    ButtonSegment(
                      value: BackendMode.localOnly,
                      icon: Icon(Icons.phone_android_rounded, size: 17),
                      label: Text('محلي'),
                    ),
                  ],
                  selected: {selectedMode},
                  onSelectionChanged: (s) =>
                      setDialogState(() => selectedMode = s.first),
                ),
                const SizedBox(height: 14),
                if (selectedMode == BackendMode.firebase) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'من Firebase Console افتح Realtime Database وانسخ الرابط هنا لربط المكاتب والمناديب وداشبورد الإدارة لحظياً عبر الإنترنت.',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.navy,
                          fontWeight: FontWeight.w600,
                          height: 1.4),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: fbUrlCtrl,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'رابط Firebase Realtime Database',
                      hintText:
                          'https://line-land-xxxx-default-rtdb.firebaseio.com',
                      prefixIcon: Icon(Icons.link_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: fbTokenCtrl,
                    textDirection: TextDirection.ltr,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'مفتاح أمان Auth Token (اختياري)',
                      hintText: 'اتركه فارغاً لو القواعد مفتوحة للتجربة',
                      prefixIcon: Icon(Icons.vpn_key_outlined),
                    ),
                  ),
                ] else if (selectedMode == BackendMode.localServer) ...[
                  TextField(
                    controller: lanUrlCtrl,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'رابط السيرفر المحلي (LAN)',
                      hintText: 'http://192.168.1.10:8080',
                      prefixIcon: Icon(Icons.dns_rounded),
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'وضع التخزين المحلي يعمل بدون إنترنت ويحفظ كل البيانات على هذا الجهاز فقط للتجربة السريعة.',
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.textSecondary),
                    ),
                  ),
                ],
                if (controller.flavor == AppFlavor.admin) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  TextButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      final res = await controller.resetDemoData();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(res.message),
                          backgroundColor: AppColors.emerald,
                        ),
                      );
                    },
                    icon: const Icon(Icons.restart_alt_rounded,
                        color: AppColors.amber),
                    label: const Text(
                      'إعادة تعيين البيانات التجريبية',
                      style: TextStyle(color: AppColors.amber),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: testing ? null : () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton.icon(
            onPressed: testing
                ? null
                : () async {
                    setDialogState(() => testing = true);
                    final ActionResult res;
                    if (selectedMode == BackendMode.firebase) {
                      res = await controller.configureFirebase(
                        databaseUrl: fbUrlCtrl.text,
                        authToken: fbTokenCtrl.text,
                      );
                    } else if (selectedMode == BackendMode.localServer) {
                      res = await controller.configureLocalServer(
                        url: lanUrlCtrl.text,
                      );
                    } else {
                      res = await controller.useLocalOnlyMode();
                    }
                    if (!ctx.mounted) return;
                    setDialogState(() => testing = false);
                    if (res.success) {
                      Navigator.of(ctx).pop();
                    }
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(res.message),
                        backgroundColor:
                            res.success ? AppColors.emerald : AppColors.red,
                      ),
                    );
                  },
            icon: testing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_rounded, size: 18),
            label: Text(testing ? 'جاري الفحص...' : 'حفظ وربط'),
          ),
        ],
      ),
    ),
  );
}
