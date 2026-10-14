import 'dart:js_interop';

@JS('setOneSignalExternalId')
external void setOneSignalExternalId(String userId);

@JS('logoutOneSignal')
external void logoutOneSignal();

class OneSignalWebService {
  static Future<void> login(String userId) async {
    if (userId.isEmpty) {
      return;
    }

    setOneSignalExternalId(userId);
  }

  static Future<void> logout() async {
    logoutOneSignal();
  }
}