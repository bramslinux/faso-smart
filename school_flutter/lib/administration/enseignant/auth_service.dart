import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:school_flutter/config/api_config.dart';

class AuthService {
  static String? _accessToken;
  static String? _refreshToken;
  static Map<String, dynamic>? _userInfo;

  // URL de ton backend Django
  static const String baseUrl = "${ApiConfig.baseUrl}/api";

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

  // Headers avec authentification pour toutes les requêtes
  static Map<String, String> get authHeaders => {
        'Content-Type': 'application/json','ngrok-skip-browser-warning': 'true',
    'User-Agent': 'Flutter-App',
        if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
      };

  // 🔄 Rafraîchir le token d'accès
  static Future<bool> refreshAccessToken() async {
    if (_refreshToken == null) return false;

    try {
      final url = Uri.parse("$baseUrl/token/refresh/");
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json','ngrok-skip-browser-warning': 'true',
    'User-Agent': 'Flutter-App',},
        body: jsonEncode({'refresh': _refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final newAccess = data['access'];
        if (newAccess != null) {
          _accessToken = newAccess;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('access_token', newAccess);
          return true;
        }
      }
    } catch (e) {
      print('Error refreshing token: $e');
    }
    return false;
  }
}
