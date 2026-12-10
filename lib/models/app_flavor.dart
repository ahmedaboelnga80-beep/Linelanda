import 'app_models.dart';

enum AppFlavor {
  /// Unified public app for Delivery Offices & Delivery Drivers
  /// with two clearly separated tracks & interfaces (no Admin panel).
  publicApp,

  /// Private Super Admin Dashboard for Laptop (Web) & Smartphone (Admin APK).
  admin;

  String get appTitle => switch (this) {
        AppFlavor.publicApp => 'LINE LAND',
        AppFlavor.admin => 'LINE LAND Admin — لوحة الإدارة',
      };

  bool allowsRole(UserRole role) => switch (this) {
        AppFlavor.publicApp =>
          role == UserRole.officeOwner || role == UserRole.driver,
        AppFlavor.admin => role == UserRole.superAdmin,
      };
}

