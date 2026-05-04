// AuthService mis à jour avec la méthode updateUserInfo
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../config/api_config.dart';

class AuthService {
  static String? _accessToken;
  static String? _refreshToken;
  static Map<String, dynamic>? _userInfo;

  // Getters
  static String? get accessToken => _accessToken;
  static String? get refreshToken => _refreshToken;
  static Map<String, dynamic>? get userInfo => _userInfo;
  static String? get token => _accessToken;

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

  // 🔹 Charger les tokens
  static Future<void> loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = prefs.getString('access_token');
    final userInfoStr = prefs.getString('user_info');
    if (userInfoStr != null) _userInfo = jsonDecode(userInfoStr);

    print("🔵 [AuthService] Chargement du token et de l'utilisateur...");
    if (_accessToken != null) {
      print("🔑 [AuthService] Token trouvé.");
      print("👤 [AuthService] Utilisateur: ${_userInfo?['username'] ?? 'Inconnu'}");
    } else {
      print("❌ [AuthService] Aucun token trouvé !");
    }
  }

  // ✨ NOUVELLE MÉTHODE: Mettre à jour les informations utilisateur
  static Future<void> updateUserInfo(Map<String, dynamic> newUserInfo) async {
    print('🔄 [AuthService] Mise à jour des informations utilisateur...');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Mettre à jour la variable locale
      _userInfo = newUserInfo;
      
      // Sauvegarder dans SharedPreferences
      await prefs.setString('user_info', jsonEncode(newUserInfo));
      
      print('✅ [AuthService] Informations utilisateur mises à jour avec succès');
      print('📋 [AuthService] Nouvelles infos: $_userInfo');
    } catch (e) {
      print('❌ [AuthService] Erreur lors de la mise à jour: $e');
      throw Exception('Erreur lors de la mise à jour des informations: $e');
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _accessToken = null;
    _refreshToken = null;
    _userInfo = null;
    print("🚪 [AuthService] Déconnexion effectuée.");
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
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
        'User-Agent': 'Flutter-App',
        if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
      };

  // Headers pour multipart avec authentification
  static Map<String, String> get authHeadersMultipart => {
        if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
      };

  // 🔹 Méthode pour rafraîchir le token
  static Future<bool> refreshAccesToken() async {
    if (_refreshToken == null) return false;

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/token/refresh/'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
          'User-Agent': 'Flutter-App'
        },
        body: jsonEncode({'refresh': _refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _accessToken = data['access'];
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('access_token', _accessToken!);
        print("🔄 [AuthService] Token rafraîchi avec succès.");
        return true;
      } else {
        print("❌ [AuthService] Impossible de rafraîchir le token.");
        await clearTokens();
        return false;
      }
    } catch (e) {
      print("⚠️ [AuthService] Erreur lors du refresh token : $e");
      return false;
    }
  }
}