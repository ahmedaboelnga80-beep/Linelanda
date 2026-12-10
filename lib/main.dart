import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/app_controller.dart';
import 'models/app_flavor.dart';
import 'models/app_models.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth/admin_login_screen.dart';
import 'screens/auth/public_auth_screen.dart';
import 'screens/driver/driver_shell.dart';
import 'screens/office/office_shell.dart';
import 'theme/app_theme.dart';
import 'widgets/brand_logo.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LineLandApp(flavor: AppFlavor.publicApp));
}

class LineLandApp extends StatefulWidget {
  final AppFlavor flavor;
  final AppController? controller;

  const LineLandApp({
    super.key,
    this.flavor = AppFlavor.publicApp,
    this.controller,
  });

  @override
  State<LineLandApp> createState() => _LineLandAppState();
}

class _LineLandAppState extends State<LineLandApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = AppController(flavor: widget.flavor);
      _ownsController = true;
    }
    if (!_controller.isInitialized) {
      _controller.initialize();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: widget.flavor.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [
        Locale('ar', 'EG'),
        Locale('ar'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (!_controller.isInitialized) {
            return const Scaffold(
              backgroundColor: AppColors.navy,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BrandLogo(size: 64, lightText: true),
                    SizedBox(height: 20),
                    CircularProgressIndicator(color: AppColors.emeraldBright),
                  ],
                ),
              ),
            );
          }

          final user = _controller.currentUser;
          if (user == null) {
            return widget.flavor == AppFlavor.admin
                ? AdminLoginScreen(controller: _controller)
                : PublicAuthScreen(controller: _controller);
          }

          return switch (user.role) {
            UserRole.superAdmin => AdminShell(controller: _controller),
            UserRole.officeOwner => OfficeShell(controller: _controller),
            UserRole.driver => DriverShell(controller: _controller),
          };
        },
      ),
    );
  }
}
