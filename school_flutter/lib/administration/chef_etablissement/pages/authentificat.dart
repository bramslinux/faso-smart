import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';



class AuthService {
  static String? _accessToken;
  static String? _refreshToken;
  static Map<String, dynamic>? _userInfo;

  // Getters
  static String? get accessToken => _accessToken;
  static String? get refreshToken => _refreshToken;
  static Map<String, dynamic>? get userInfo => _userInfo;

  // Sauvegarder les tokens après connexion
  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    Map<String, dynamic>? userInfo,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _userInfo = userInfo;
    await prefs.setString('access_token', accessToken);
    await prefs.setString('refresh_token', refreshToken);
    if (userInfo != null) {
      await prefs.setString('user_info', jsonEncode(userInfo));
    }
  }

  // Charger les tokens au démarrage de l'app
  static Future<void> loadTokens() async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = prefs.getString('access_token');
    _refreshToken = prefs.getString('refresh_token');
    final userInfoString = prefs.getString('user_info');
    if (userInfoString != null) {
      _userInfo = jsonDecode(userInfoString);
    }
  }

  // Supprimer les tokens (déconnexion)
  static Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = null;
    _refreshToken = null;
    _userInfo = null;
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user_info');
  }

  // Vérifier si l'utilisateur est connecté
  static bool get isLoggedIn => _accessToken != null;

  // Headers avec authentification
  static Map<String, String> get authHeaders => {
        'Content-Type': 'application/json','ngrok-skip-browser-warning': 'true',
    'User-Agent': 'Flutter-App',
        if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
      };

  // Headers pour multipart avec authentification
  static Map<String, String> get authHeadersMultipart => {
        if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
      };
}
