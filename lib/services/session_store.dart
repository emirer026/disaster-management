import 'package:shared_preferences/shared_preferences.dart';

/// "Beni hatırla" için telefonda saklanan bilgiler.
/// Şifre ASLA saklanmaz; sunucunun verdiği oturum anahtarı (token) saklanır.
class SessionStore {
  static const _token = 'session_token';
  static const _phone = 'last_phone';
  static const _remember = 'remember_me';

  static Future<String?> token() async =>
      (await SharedPreferences.getInstance()).getString(_token);

  /// Giriş ekranında telefon kutusunu doldurmak için son kullanılan numara.
  static Future<String?> lastPhone() async =>
      (await SharedPreferences.getInstance()).getString(_phone);

  static Future<bool> remember() async =>
      (await SharedPreferences.getInstance()).getBool(_remember) ?? true;

  static Future<void> save({required String phone, required bool remember, String? token}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_remember, remember);
    if (remember) {
      await prefs.setString(_phone, phone);
      if (token != null) await prefs.setString(_token, token);
    } else {
      await prefs.remove(_phone);
      await prefs.remove(_token);
    }
  }

  static Future<void> clearToken() async {
    await (await SharedPreferences.getInstance()).remove(_token);
  }
}
