import 'dart:async';
import 'dart:js_interop';

@JS('setOneSignalExternalId')
external JSPromise<JSAny?> _setOneSignalExternalId(JSString userId);

@JS('logoutOneSignal')
external JSPromise<JSAny?> _logoutOneSignal();

@JS('requestOneSignalPermission')
external JSPromise<JSBoolean> _requestOneSignalPermission();

@JS('setOneSignalPushEnabled')
external JSPromise<JSBoolean> _setOneSignalPushEnabled(
  JSBoolean enabled,
);

class OneSignalWebService {

static Future<void> login(String userId) async {
  if (userId.isEmpty) return;

  try {
    await _setOneSignalExternalId(userId.toJS)
        .toDart
        .timeout(const Duration(seconds: 5));

    print('[OneSignal] Web login completed');
  } on TimeoutException {
    print('[OneSignal] Web login timed out after 5 seconds');
  } catch (e) {
    print('[OneSignal] Web login failed: $e');
  }
}


  static Future<void> logout() async {
    try {
      await _logoutOneSignal().toDart;
    } catch (e) {
      print('OneSignal web logout error: $e');
      rethrow;
    }
  }

  static Future<bool> requestPermission() async {
    return (await _requestOneSignalPermission().toDart).toDart;
  }

  static Future<bool> setPushEnabled(bool enabled) async {
    return (await _setOneSignalPushEnabled(enabled.toJS).toDart).toDart;
  }
}
