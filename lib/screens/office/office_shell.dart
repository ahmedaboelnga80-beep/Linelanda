import 'package:flutter/material.dart';

import '../../data/app_controller.dart';
import '../../models/billing_engine.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/status_badges.dart';
import 'custody_tab.dart';
import 'drivers_tab.dart';
import 'fast_order_sheet.dart';
import 'orders_tab.dart';
import 'wallet_tab.dart';

class OfficeShell extends StatefulWidget {
  final AppController controller;

  const OfficeShell({super.key, required this.controller});

  @override
  State<OfficeShell> createState() => _OfficeShellState();
}

class _OfficeShellState extends State<OfficeShell> {
  int _selectedIndex = 0;

  Future<void> _openFastOrderSheet() async {
    final office = widget.controller.currentOffice;
    if (office == null) return;

    final resultMsg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => FastOrderSheet(
        controller: widget.controller,
        office: office,
        onGoToWallet: () => setState(() => _selectedIndex = 3),
      ),
    );

    if (resultMsg != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resultMsg),
          backgroundColor: AppColors.emerald,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final office = widget.controller.currentOffice;
    if (office == null) {
      return Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => widget.controller.logout(),
            child: const Text('العودة لتسجيل الدخول'),
          ),
        ),
      );
    }

    final isWide = MediaQuery.of(context).size.width >= 900;
    final now = DateTime.now();
    final isTrial = BillingEngine.isInFreeTrial(office, now);
    final pendingDriversCount =
        widget.controller.pendingDriversForOffice(office.id).length;

    final destinations = [
      const NavigationDestination(
        icon: Icon(Icons.list_alt_outlined),
        selectedIcon: Icon(Icons.list_alt_rounded),
        label: 'الأوردرات',
      ),
      NavigationDestination(
        icon: Badge(
          isLabelVisible: pendingDriversCount > 0,
          label: Text('$pendingDriversCount'),
          child: const Icon(Icons.two_wheeler_outlined),
        ),
        selectedIcon: Badge(
          isLabelVisible: pendingDriversCount > 0,
          label: Text('$pendingDriversCount'),
          child: const Icon(Icons.two_wheeler_rounded),
        ),
        label: 'الطيارين',
      ),
      const NavigationDestination(
        icon: Icon(Icons.calculate_outlined),
        selectedIcon: Icon(Icons.calculate_rounded),
        label: 'تقفيل العُهدة',
      ),
      const NavigationDestination(
        icon: Icon(Icons.account_balance_wallet_outlined),
        selectedIcon: Icon(Icons.account_balance_wallet_rounded),
        label: 'المحفظة',
      ),
    ];

    final body = switch (_selectedIndex) {
      0 => OrdersTab(
          controller: widget.controller,
          office: office,
          onAddOrderTap: _openFastOrderSheet,
          onGoToWallet: () => setState(() => _selectedIndex = 3),
        ),
      1 => DriversTab(controller: widget.controller, office: office),
      2 => CustodyTab(controller: widget.controller, office: office),
      _ => WalletTab(controller: widget.controller, office: office),
    };

    return Scaffold(
      appBar: AppBar(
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
                    office.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    isTrial
                        ? 'فترة مجانية • باقي ${BillingEngine.remainingTrialDays(office, now)} أيام'
                        : 'رصيدك: ${formatEgp(office.walletBalance)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: office.walletBalance < 0
                          ? const Color(0xFFFCA5A5)
                          : AppColors.emeraldBright,
                      fontWeight: FontWeight.w700,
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
              tooltip: 'مزامنة الآن',
              onPressed: () => widget.controller.refreshState(),
              icon: const Icon(Icons.sync_rounded),
            ),
          IconButton(
            tooltip: 'المحفظة والشحن',
            onPressed: () => setState(() => _selectedIndex = 3),
            icon: const Icon(Icons.account_balance_wallet_rounded),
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
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _openFastOrderSheet,
              backgroundColor: AppColors.emerald,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'أوردر سريع',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : null,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: destinations,
            ),
    );
  }
}
