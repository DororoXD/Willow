/// Where the Flask API is running.
///
/// * Android emulator  -> http://10.0.2.2:5000/api   (10.0.2.2 = your laptop)
/// * iOS simulator     -> http://localhost:5000/api
/// * Physical phone    -> http://<your-laptop-Wi-Fi-IP>:5000/api  (same Wi-Fi)
///
/// Override without editing code:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:5000/api
class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://willow-ci18.onrender.com/api',
  );

  static const requestTimeout = Duration(seconds: 90);

  static const focusMinutes = 25;
  static const breakMinutes = 5;
}