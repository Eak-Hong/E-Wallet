class UserService {
  static String currentUserId = '';

  static String currentUserName = '';

  static String currentUserEmail = '';

  static String currentUserPassword = '';

  static String currentUserPhone = '';

  static void setCurrentUser({
    required String userId,
    required String userName,
    required String email,
    required String phone,
    String? password,
  }) {
    currentUserId = userId;
    currentUserName = userName;
    currentUserEmail = email;
    currentUserPhone = phone;

    if (password != null) {
      currentUserPassword = password;
    }
  }

  static bool verifyPassword(String password) {
    return password == currentUserPassword;
  }
}