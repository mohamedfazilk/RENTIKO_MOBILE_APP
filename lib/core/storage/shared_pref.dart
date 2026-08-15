import 'package:shared_preferences/shared_preferences.dart';

class SharedPref {
  static const String _tokenKey = 'user_key';
  static const String _userNameKey = 'user_name';
  static const String _userEmailKey = 'user_email';
  static const String _userIdKey = 'user_id';
  static const String _userMobileKey = 'user_mobile';
  static const String _userOrgRoleKey = 'user_org_role';
  static const String _userPlaceKey = 'user_place';

  // ── Token ──────────────────────────────────────────────────────────────────
  static Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // ── User Info ──────────────────────────────────────────────────────────────
  static Future<void> setUserInfo({
    required String name,
    required String email,
    required String id,
    String? mobile,
    String? orgRole,
    String? place,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, name);
    await prefs.setString(_userEmailKey, email);
    await prefs.setString(_userIdKey, id);
    if (mobile != null) await prefs.setString(_userMobileKey, mobile);
    if (orgRole != null) await prefs.setString(_userOrgRoleKey, orgRole);
    if (place != null) await prefs.setString(_userPlaceKey, place);
  }

  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  static Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey);
  }

  static Future<String?> getUserMobile() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userMobileKey);
  }

  static Future<String?> getUserOrgRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userOrgRoleKey);
  }

  static Future<String?> getUserPlace() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userPlaceKey);
  }


  // ── Generic ────────────────────────────────────────────────────────────────
  static Future<String?> getValue(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  static Future<void> setValue(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  // ── Clear ──────────────────────────────────────────────────────────────────
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
