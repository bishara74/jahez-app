/// Build-time settings. Override with --dart-define, for example:
///   flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080
///   flutter build web --dart-define=API_BASE_URL=https://your-api.onrender.com
///   flutter run -d chrome --dart-define=DEMO_MODE=true   (no backend at all)
class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8080');
  static const forceDemo = bool.fromEnvironment('DEMO_MODE');
  static const customerId = 'demo';

  /// Sentry project DSN for error reports. Empty = off.
  static const sentryDsn = String.fromEnvironment('SENTRY_DSN');

  /// Street map images. OpenStreetMap's own server needs no key and is fine for a demo's traffic;
  /// a busy app needs a provider with a plan.
  static const mapTiles = String.fromEnvironment(
    'MAP_TILES',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );
}
