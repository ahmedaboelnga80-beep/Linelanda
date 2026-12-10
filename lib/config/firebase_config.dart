/// LINE LAND Firebase Realtime Database Configuration.
///
/// To pre-bind all compiled APKs and Web Dashboards directly to your Firebase
/// project automatically (with zero manual setup on user devices):
/// 1. Open https://console.firebase.google.com -> Create/Open your project.
/// 2. Go to Build -> Realtime Database -> Create Database.
/// 3. Copy the Database URL (e.g. `https://line-land-xxxx-default-rtdb.firebaseio.com`)
///    and paste it into [defaultDatabaseUrl] below, then rebuild.
///
/// Users and Admin can ALSO enter or update the Firebase URL directly inside
/// the app via the "ربط Firebase" button without rebuilding.
class FirebaseConfig {
  /// Paste your Firebase Realtime Database URL here to make every APK connect
  /// automatically out of the box. Leave empty to start in local mode until
  /// configured in-app.
  static const String defaultDatabaseUrl = '';

  /// Optional Firebase database secret / auth token (leave empty if using
  /// Realtime Database rules).
  static const String defaultAuthToken = '';

  /// Default official InstaPay & Vodafone Cash collection number.
  static const String defaultPaymentPhone = '01050292410';

  /// Live Google Drive Apps Script Web App URL for auto-uploading Delivery
  /// Proof PDFs to `ahmedaboelnga80@gmail.com`.
  static const String defaultDriveWebhookUrl =
      'https://script.google.com/macros/s/AKfycbyBIPylQDakzFW1lUTBC0OftBXSvmc0xnyYoPZk3oac8iHFs7dQbLR91nOMURXtM0Vk/exec';
}
