import 'package:flutter/material.dart';

import '../../data/app_controller.dart';
import '../../models/app_models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand_logo.dart';
import 'server_settings_dialog.dart';

class AdminLoginScreen extends StatefulWidget {
  final AppController controller;

  const AdminLoginScreen({super.key, required this.controller});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _phoneCtrl = TextEditingController(text: '01050292410');
  final _pinCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() => _submitting = true);
    final res = await widget.controller.login(
      _phoneCtrl.text,
      _pinCtrl.text,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!res.success) {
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
    final isWide = MediaQuery.of(context).size.width >= 850;
    final pendingTopUps = widget.controller.state.topUpRequests
        .where((r) => r.status == TopUpStatus.pending)
        .length;
    final officesCount = widget.controller.state.offices.length;

    final loginCard = Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.purpleSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: AppColors.purple,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'دخول صاحب السيستم (Admin)',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.navy,
                        ),
                      ),
                      Text(
                        'داشبورد الإدارة للاب توب والسمارت فون',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'رقم موبايل الإدارة',
                prefixIcon: Icon(Icons.shield_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              onSubmitted: (_) => _handleLogin(),
              decoration: const InputDecoration(
                labelText: 'الرقم السري للإدارة (PIN)',
                hintText: 'الافتراضي 1234 (قابل للتغيير من الإعدادات)',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: _submitting ? null : _handleLogin,
              icon: const Icon(Icons.dashboard_rounded),
              label: Text(
                  _submitting ? 'جاري التحقق...' : 'فتح داشبورد الإدارة'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                final admin = widget.controller.state.users
                    .where((u) => u.role == UserRole.superAdmin)
                    .toList();
                if (admin.isNotEmpty) {
                  widget.controller.quickLoginByPhone(admin.first.phone);
                }
              },
              icon: const Icon(Icons.bolt_rounded, size: 18),
              label: const Text('دخول سريع للداشبورد (تجريبي)'),
            ),
          ],
        ),
      ),
    );

    final heroPanel = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: BrandLogo(size: 52, lightText: true)),
            IconButton(
              tooltip: 'إعدادات السيرفر',
              onPressed: () =>
                  showServerSettingsDialog(context, widget.controller),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                foregroundColor: Colors.white,
              ),
              icon: Icon(
                widget.controller.isRemoteMode
                    ? Icons.cloud_done_rounded
                    : Icons.settings_ethernet_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'مركز تحكم LINE LAND',
          style: TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'تابع جميع مكاتب الدليفري، راجع صور تحويلات إنستاباي وفودافون كاش على 01050292410، وتابع ملفات PDF لإثباتات التسليم على Google Drive من اللاب توب أو الموبايل.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 13.5,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _InfoBadge(
              icon: Icons.store_rounded,
              label: '$officesCount مكتب مسجّل',
            ),
            _InfoBadge(
              icon: Icons.receipt_long_rounded,
              label: '$pendingTopUps طلب شحن معلّق',
              highlight: pendingTopUps > 0,
            ),
            _InfoBadge(
              icon: widget.controller.isRemoteMode
                  ? Icons.cloud_done_rounded
                  : Icons.storage_rounded,
              label: widget.controller.connectionLabel,
            ),
          ],
        ),
      ],
    );

    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isWide ? 980 : 460),
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(flex: 5, child: heroPanel),
                        const SizedBox(width: 36),
                        Expanded(flex: 4, child: loginCard),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heroPanel,
                        const SizedBox(height: 22),
                        loginCard,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const _InfoBadge({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.amber.withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight
              ? AppColors.amber
              : Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: highlight ? AppColors.amberSoft : AppColors.emeraldBright,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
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
