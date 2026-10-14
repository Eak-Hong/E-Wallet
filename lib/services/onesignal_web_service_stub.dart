class OneSignalWebService {
  static Future<void> login(String userId) async {
    // Do nothing on Android/iOS/desktop.
  }
  static Future<void> logout() async {
  // No web identity to detach on native platforms.
}
}