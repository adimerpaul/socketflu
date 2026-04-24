import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AndroidBackgroundPermissionService {
  static const MethodChannel _channel =
      MethodChannel('socketflu/background_permission');

  Future<void> requestBackgroundPermissions() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    await _channel.invokeMethod<void>('requestIgnoreBatteryOptimizations');
  }
}
