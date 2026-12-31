/// Runtime configuration for MealMatrx authentication backends.
///
/// Provide a real Firebase Web API key at build/run time using:
/// `flutter run --dart-define=FIREBASE_API_KEY=your_web_api_key`
abstract final class AppConfig {
  static const String appName = 'MealMatrx';
  static const String firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static bool get hasFirebaseConfig => firebaseApiKey.trim().isNotEmpty;

  static const Duration sessionLifetime = Duration(hours: 24);
  static const Duration verificationCodeTtl = Duration(minutes: 15);
  static const Duration resetCodeTtl = Duration(minutes: 15);
  static const int resendCooldownSeconds = 30;
}
