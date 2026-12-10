import 'package:flutter/material.dart';

import '../../data/app_controller.dart';
import '../../models/app_models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/status_badges.dart';
import 'server_settings_dialog.dart';

enum _AuthTrack { office, driver }

class PublicAuthScreen extends StatefulWidget {
  final AppController controller;

  const PublicAuthScreen({super.key, required this.controller});

  @override
  State<PublicAuthScreen> createState() => _PublicAuthScreenState();
}

class _PublicAuthScreenState extends State<PublicAuthScreen> {
  _AuthTrack _track = _AuthTrack.office;
  bool _isRegisterMode = false;
  bool _submitting = false;

  // Office controllers
  final _officeLoginPhoneCtrl = TextEditingController();
  final _officeLoginPinCtrl = TextEditingController();
  final _regOfficeNameCtrl = TextEditingController();
  final _regOwnerNameCtrl = TextEditingController();
  final _regOfficeCityCtrl = TextEditingController(text: 'القاهرة');
  final _regOfficePhoneCtrl = TextEditingController();
  final _regOfficePinCtrl = TextEditingController();

  // Driver controllers
  final _driverLoginPhoneCtrl = TextEditingController();
  final _driverLoginPinCtrl = TextEditingController();
  final _regDriverNameCtrl = TextEditingController();
  final _regDriverPhoneCtrl = TextEditingController();
  final _regDriverPinCtrl = TextEditingController();
  final _regDriverCityCtrl = TextEditingController(text: 'القاهرة');
  String _selectedVehicle = 'موتوسيكل';
  String _selectedOfficeId = '';

  @override
  void initState() {
    super.initState();
    final offices = widget.controller.state.offices;
    if (offices.isNotEmpty) {
      _selectedOfficeId = offices.first.id;
    }
  }

  @override
  void dispose() {
    _officeLoginPhoneCtrl.dispose();
    _officeLoginPinCtrl.dispose();
    _regOfficeNameCtrl.dispose();
    _regOwnerNameCtrl.dispose();
    _regOfficeCityCtrl.dispose();
    _regOfficePhoneCtrl.dispose();
    _regOfficePinCtrl.dispose();
    _driverLoginPhoneCtrl.dispose();
    _driverLoginPinCtrl.dispose();
    _regDriverNameCtrl.dispose();
    _regDriverPhoneCtrl.dispose();
    _regDriverPinCtrl.dispose();
    _regDriverCityCtrl.dispose();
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

  Future<void> _submitOfficeLogin() async {
    setState(() => _submitting = true);
    final res = await widget.controller.login(
      _officeLoginPhoneCtrl.text,
      _officeLoginPinCtrl.text,
      expectedRole: UserRole.officeOwner,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!res.success) _showSnack(res.message, isError: true);
  }

  Future<void> _submitOfficeRegister() async {
    setState(() => _submitting = true);
    final res = await widget.controller.registerOffice(
      officeName: _regOfficeNameCtrl.text,
      ownerName: _regOwnerNameCtrl.text,
      phone: _regOfficePhoneCtrl.text,
      pin: _regOfficePinCtrl.text,
      city: _regOfficeCityCtrl.text,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    _showSnack(res.message, isError: !res.success);
  }

  Future<void> _submitDriverLogin() async {
    setState(() => _submitting = true);
    final res = await widget.controller.login(
      _driverLoginPhoneCtrl.text,
      _driverLoginPinCtrl.text,
      expectedRole: UserRole.driver,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!res.success) _showSnack(res.message, isError: true);
  }

  Future<void> _submitDriverRegister() async {
    setState(() => _submitting = true);
    final res = await widget.controller.registerDriver(
      name: _regDriverNameCtrl.text,
      phone: _regDriverPhoneCtrl.text,
      pin: _regDriverPinCtrl.text,
      city: _regDriverCityCtrl.text,
      vehicleType: _selectedVehicle,
      officeId: _selectedOfficeId,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    _showSnack(res.message, isError: !res.success);
  }

  @override
  Widget build(BuildContext context) {
    final isDriverTrack = _track == _AuthTrack.driver;
    final settings = widget.controller.settings;

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDriverTrack
                ? [const Color(0xFF064E3B), AppColors.navy]
                : [AppColors.navy, const Color(0xFF1E293B)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header with Brand & Firebase Connection Button
                    Row(
                      children: [
                        const Expanded(
                          child: BrandLogo(size: 46, lightText: true),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: () => showServerSettingsDialog(
                              context, widget.controller),
                          style: FilledButton.styleFrom(
                            backgroundColor: widget.controller.isFirebaseConnected
                                ? AppColors.emerald
                                : Colors.white.withValues(alpha: 0.14),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                          ),
                          icon: Icon(
                            widget.controller.isFirebaseConnected
                                ? Icons.local_fire_department_rounded
                                : Icons.cloud_sync_rounded,
                            size: 17,
                          ),
                          label: Text(
                            widget.controller.isFirebaseConnected
                                ? 'Firebase متصل'
                                : 'ربط Firebase',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Crystal-Clear 2-Track Selector: Office vs Delivery Driver
                    const Text(
                      'اختر واجهة الدخول أو التسجيل:',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _TrackSelectorCard(
                            title: 'مكتب دليفري',
                            subtitle: 'دسباتشر + عُهدة + محفظة',
                            icon: Icons.storefront_rounded,
                            selected: !isDriverTrack,
                            accent: AppColors.blue,
                            onTap: () => setState(() {
                              _track = _AuthTrack.office;
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TrackSelectorCard(
                            title: 'مندوب / دليفري',
                            subtitle: 'استلام وتوصيل الأوردرات',
                            icon: Icons.delivery_dining_rounded,
                            selected: isDriverTrack,
                            accent: AppColors.emeraldBright,
                            onTap: () => setState(() {
                              _track = _AuthTrack.driver;
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Track Context Banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (isDriverTrack
                                  ? AppColors.emeraldBright
                                  : AppColors.blue)
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isDriverTrack
                                ? Icons.two_wheeler_rounded
                                : Icons.card_giftcard_rounded,
                            color: isDriverTrack
                                ? AppColors.emeraldBright
                                : const Color(0xFF93C5FD),
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isDriverTrack
                                  ? 'واجهة المندوب المستقلة: سجّل بياناتك كمندوب في قاعدة البيانات واربط نفسك بمكتبك لتستلم الأوردرات وتتابع عُهدتك.'
                                  : 'واجهة مكتب الدليفري: أول ${settings.trialDays} أيام مجاناً بالكامل — بعدها ${formatEgp(settings.orderFeeEgp)} للأوردر • شحن على ${settings.paymentPhone}.',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Main Auth Card (Login / Register for chosen track)
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SegmentedButton<bool>(
                              segments: [
                                ButtonSegment(
                                  value: false,
                                  icon: const Icon(Icons.login_rounded, size: 17),
                                  label: Text(
                                    isDriverTrack
                                        ? 'دخول مندوب'
                                        : 'دخول مكتب',
                                  ),
                                ),
                                ButtonSegment(
                                  value: true,
                                  icon: const Icon(Icons.person_add_rounded,
                                      size: 17),
                                  label: Text(
                                    isDriverTrack
                                        ? 'تسجيل مندوب جديد'
                                        : 'تسجيل مكتب جديد',
                                  ),
                                ),
                              ],
                              selected: {_isRegisterMode},
                              onSelectionChanged: (s) =>
                                  setState(() => _isRegisterMode = s.first),
                            ),
                            const SizedBox(height: 18),
                            if (!isDriverTrack && !_isRegisterMode)
                              _buildOfficeLoginForm()
                            else if (!isDriverTrack && _isRegisterMode)
                              _buildOfficeRegisterForm(settings)
                            else if (isDriverTrack && !_isRegisterMode)
                              _buildDriverLoginForm()
                            else
                              _buildDriverRegisterForm(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Track-Specific Demo Accounts Bar (No Admin leaked!)
                    _buildQuickDemoStrip(isDriverTrack),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(
                        'قاعدة البيانات: ${widget.controller.connectionLabel}',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 11.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOfficeLoginForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _officeLoginPhoneCtrl,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
            labelText: 'رقم موبايل المكتب',
            hintText: '01xxxxxxxxx',
            prefixIcon: Icon(Icons.store_rounded),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _officeLoginPinCtrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          onSubmitted: (_) => _submitOfficeLogin(),
          decoration: const InputDecoration(
            labelText: 'الرقم السري (PIN)',
            hintText: '****',
            prefixIcon: Icon(Icons.lock_outline_rounded),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy),
          onPressed: _submitting ? null : _submitOfficeLogin,
          icon: const Icon(Icons.login_rounded),
          label: Text(_submitting ? 'جاري الدخول...' : 'دخول إلى لوحة المكتب'),
        ),
      ],
    );
  }

  Widget _buildOfficeRegisterForm(SystemSettings settings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.emeraldSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.verified_rounded,
                  color: AppColors.emerald, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'سيتم حفظ بياناتك كمكتب في قاعدة البيانات وتفعيل أول ${settings.trialDays} أيام مجاناً.',
                  style: const TextStyle(
                    color: AppColors.emerald,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regOfficeNameCtrl,
          decoration: const InputDecoration(
            labelText: 'اسم مكتب الدليفري',
            hintText: 'مثال: مكتب الأمل السريع',
            prefixIcon: Icon(Icons.store_rounded),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _regOwnerNameCtrl,
          decoration: const InputDecoration(
            labelText: 'اسم صاحب المكتب',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _regOfficeCityCtrl,
          decoration: const InputDecoration(
            labelText: 'المحافظة / المنطقة',
            prefixIcon: Icon(Icons.location_city_rounded),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _regOfficePhoneCtrl,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'رقم الموبايل',
                  hintText: '01xxxxxxxxx',
                  prefixIcon: Icon(Icons.phone_rounded),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _regOfficePinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'رقم سري (PIN)',
                  hintText: '1234',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy),
          onPressed: _submitting ? null : _submitOfficeRegister,
          icon: const Icon(Icons.rocket_launch_rounded),
          label: Text(_submitting
              ? 'جاري إنشاء حساب المكتب...'
              : 'تسجيل كمكتب (أول أسبوع مجاناً)'),
        ),
      ],
    );
  }

  Widget _buildDriverLoginForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _driverLoginPhoneCtrl,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
            labelText: 'رقم موبايل المندوب',
            hintText: '01xxxxxxxxx',
            prefixIcon: Icon(Icons.two_wheeler_rounded),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _driverLoginPinCtrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          onSubmitted: (_) => _submitDriverLogin(),
          decoration: const InputDecoration(
            labelText: 'الرقم السري (PIN)',
            hintText: '****',
            prefixIcon: Icon(Icons.lock_outline_rounded),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _submitting ? null : _submitDriverLogin,
          icon: const Icon(Icons.delivery_dining_rounded),
          label: Text(_submitting
              ? 'جاري الدخول...'
              : 'دخول إلى واجهة المندوب / الدليفري'),
        ),
      ],
    );
  }

  Widget _buildDriverRegisterForm() {
    final offices = widget.controller.state.offices;
    final officeItems = <DropdownMenuItem<String>>[
      const DropdownMenuItem(
        value: '',
        child: Text('سأختار مكتب الدليفري لاحقاً'),
      ),
      ...offices.map((o) => DropdownMenuItem(
            value: o.id,
            child: Text('${o.name} (${o.city})'),
          )),
    ];

    final validOfficeValue =
        officeItems.any((item) => item.value == _selectedOfficeId)
            ? _selectedOfficeId
            : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.emeraldSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Row(
            children: [
              Icon(Icons.delivery_dining_rounded,
                  color: AppColors.emerald, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تسجيل حساب مندوب جديد في قاعدة البيانات — يفتح لك واجهة الدليفري مباشرةً.',
                  style: TextStyle(
                    color: AppColors.emerald,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regDriverNameCtrl,
          decoration: const InputDecoration(
            labelText: 'اسم المندوب بالكامل',
            hintText: 'مثال: كابتن محمود علي',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _regDriverPhoneCtrl,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'رقم موبايل المندوب',
                  hintText: '01xxxxxxxxx',
                  prefixIcon: Icon(Icons.phone_android_rounded),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _regDriverPinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'رقم سري (PIN)',
                  hintText: '1234',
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
                controller: _regDriverCityCtrl,
                decoration: const InputDecoration(
                  labelText: 'المنطقة / المحافظة',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _selectedVehicle,
                decoration: const InputDecoration(
                  labelText: 'وسيلة التوصيل',
                ),
                items: const ['موتوسيكل', 'سكوتر', 'سيارة', 'دراجة']
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedVehicle = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: validOfficeValue,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'مكتب الدليفري التابع له',
            prefixIcon: Icon(Icons.storefront_outlined),
          ),
          items: officeItems,
          onChanged: (v) => setState(() => _selectedOfficeId = v ?? ''),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _submitting ? null : _submitDriverRegister,
          icon: const Icon(Icons.two_wheeler_rounded),
          label: Text(_submitting
              ? 'جاري تسجيل المندوب...'
              : 'إنشاء حساب مندوب والدخول الآن'),
        ),
      ],
    );
  }

  Widget _buildQuickDemoStrip(bool isDriverTrack) {
    if (isDriverTrack) {
      final drivers = widget.controller.state.drivers.take(3).toList();
      if (drivers.isEmpty) return const SizedBox.shrink();
      return _DemoBox(
        title: 'دخول سريع لتجربة واجهة المندوب (PIN: 1234):',
        children: drivers
            .map((d) => ActionChip(
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  side:
                      BorderSide(color: Colors.white.withValues(alpha: 0.22)),
                  avatar: const Icon(Icons.delivery_dining_rounded,
                      size: 16, color: AppColors.emeraldBright),
                  label: Text(
                    d.name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700),
                  ),
                  onPressed: () =>
                      widget.controller.quickLoginByPhone(d.phone),
                ))
            .toList(),
      );
    }

    final offices = widget.controller.state.offices.take(3).toList();
    if (offices.isEmpty) return const SizedBox.shrink();
    return _DemoBox(
      title: 'دخول سريع لتجربة واجهة المكتب (PIN: 1234):',
      children: offices
          .map((o) => ActionChip(
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                avatar: const Icon(Icons.storefront_rounded,
                    size: 16, color: Color(0xFF93C5FD)),
                label: Text(
                  o.name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
                onPressed: () => widget.controller.quickLoginByPhone(o.phone),
              ))
          .toList(),
    );
  }
}

class _TrackSelectorCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _TrackSelectorCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? Colors.white
          : Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : Colors.white.withValues(alpha: 0.14),
              width: selected ? 2.2 : 1,
            ),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor:
                    selected ? accent.withValues(alpha: 0.16) : Colors.white12,
                child: Icon(
                  icon,
                  color: selected ? accent : Colors.white70,
                  size: 24,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: selected ? AppColors.navy : Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: selected ? AppColors.textSecondary : Colors.white60,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoBox extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _DemoBox({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: children,
          ),
        ],
      ),
    );
  }
}
