import 'package:shared_preferences/shared_preferences.dart';

class SessionStorage {
  static const String _userIdKey = 'session_user_id';
  static const String _userRoleKey = 'session_user_role';
  static const String _prefeituraIdKey = 'session_prefeitura_id';
  static const String _cooperativaIdKey = 'session_cooperativa_id';
  static const String _cooperadoIdKey = 'session_cooperado_id';
  static const String _userNameKey = 'session_user_name';

  Future<void> saveSession({
    String? userId,
    String? role,
    String? prefeituraId,
    String? cooperativaId,
    String? cooperadoId,
    String? userName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (userId != null) await prefs.setString(_userIdKey, userId);
    if (role != null) await prefs.setString(_userRoleKey, role);
    if (prefeituraId != null) await prefs.setString(_prefeituraIdKey, prefeituraId);
    if (cooperativaId != null) await prefs.setString(_cooperativaIdKey, cooperativaId);
    if (cooperadoId != null) await prefs.setString(_cooperadoIdKey, cooperadoId);
    if (userName != null) await prefs.setString(_userNameKey, userName);
  }

  Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userRoleKey);
  }

  Future<String?> getPrefeituraId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefeituraIdKey);
  }

  Future<String?> getCooperativaId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cooperativaIdKey);
  }

  Future<String?> getCooperadoId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cooperadoIdKey);
  }

  Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
    await prefs.remove(_userRoleKey);
    await prefs.remove(_prefeituraIdKey);
    await prefs.remove(_cooperativaIdKey);
    await prefs.remove(_cooperadoIdKey);
    await prefs.remove(_userNameKey);
  }
}
