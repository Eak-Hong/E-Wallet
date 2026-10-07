import 'dart:js_interop';

@JS('setOneSignalExternalId')
external void setOneSignalExternalId(String userId);

class OneSignalWebService {
  static Future<void> login(String userId) async {
    if (userId.isEmpty) {
      return;
    }

    setOneSignalExternalId(userId);
  }
}