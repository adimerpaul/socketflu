import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';

class AppConfig {
  static late final String apiBaseUrl;
  static late final String socketBaseUrl;
  static late final String? firebaseApiKey;
  static late final String? firebaseAppIdAndroid;
  static late final String? firebaseMessagingSenderId;
  static late final String? firebaseProjectId;
  static late final String? firebaseStorageBucket;

  static Future<void> init() async {
    const env = String.fromEnvironment('ENV', defaultValue: 'dev');
    final envFile = env == 'production' ? '.env.production' : '.env';
    await dotenv.load(fileName: envFile);

    apiBaseUrl = dotenv.get('API_BASE_URL');
    socketBaseUrl = dotenv.get('SOCKET_BASE_URL');
    firebaseApiKey = _clean(dotenv.maybeGet('FIREBASE_API_KEY'));
    firebaseAppIdAndroid = _clean(dotenv.maybeGet('FIREBASE_APP_ID_ANDROID'));
    firebaseMessagingSenderId =
        _clean(dotenv.maybeGet('FIREBASE_MESSAGING_SENDER_ID'));
    firebaseProjectId = _clean(dotenv.maybeGet('FIREBASE_PROJECT_ID'));
    firebaseStorageBucket = _clean(dotenv.maybeGet('FIREBASE_STORAGE_BUCKET'));
  }

  static FirebaseOptions? get firebaseOptions {
    if (firebaseApiKey == null ||
        firebaseAppIdAndroid == null ||
        firebaseMessagingSenderId == null ||
        firebaseProjectId == null) {
      return null;
    }
    return FirebaseOptions(
      apiKey: firebaseApiKey!,
      appId: firebaseAppIdAndroid!,
      messagingSenderId: firebaseMessagingSenderId!,
      projectId: firebaseProjectId!,
      storageBucket: firebaseStorageBucket,
    );
  }

  static String? _clean(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
