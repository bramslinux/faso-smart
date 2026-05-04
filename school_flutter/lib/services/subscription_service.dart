// lib/services/subscription_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';

class SubscriptionService {
  static const String _subscriptionCodeKey = 'validated_subscription_code';
  static const String _subscriptionExpirationKey = 'subscription_expiration';

  /// Vérifie si le chef a une souscription active
  static Future<Map<String, dynamic>> checkChefSubscription() async {
    try {
      await AuthService.loadTokens();
      
      if (!AuthService.isLoggedIn) {
        return {
          'has_subscription': false,
          'is_active': false,
          'message': 'Non authentifié'
        };
      }

      final token = AuthService.accessToken;
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/administration/souscriptions/check-chef-subscription/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // Sauvegarder le code si la souscription est active
        if (data['is_active'] == true) {
          await _saveSubscriptionCode(
            data['code_souscription'],
            data['expires_at'],
          );
        } else {
          await _clearSubscriptionCode();
        }
        
        return data;
      } else {
        return {
          'has_subscription': false,
          'is_active': false,
          'message': 'Erreur serveur'
        };
      }
    } catch (e) {
      return {
        'has_subscription': false,
        'is_active': false,
        'message': 'Erreur: ${e.toString()}'
      };
    }
  }

  /// Vérifie un code de souscription manuellement
  static Future<Map<String, dynamic>> verifySubscriptionCode(String code) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/administration/souscriptions/verify-code/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'code_souscription': code}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true) {
          // Sauvegarder le code validé
          await _saveSubscriptionCode(
            code,
            data['data']['expires_at'],
          );
        }
        
        return data;
      } else {
        return {
          'success': false,
          'message': 'Erreur de connexion au serveur'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}'
      };
    }
  }

  /// Sauvegarde le code de souscription validé
  static Future<void> _saveSubscriptionCode(String code, String? expiration) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_subscriptionCodeKey, code);
    if (expiration != null) {
      await prefs.setString(_subscriptionExpirationKey, expiration);
    }
  }

  /// Récupère le code de souscription sauvegardé
  static Future<String?> getSavedSubscriptionCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_subscriptionCodeKey);
  }

  /// Efface le code de souscription sauvegardé
  static Future<void> _clearSubscriptionCode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_subscriptionCodeKey);
    await prefs.remove(_subscriptionExpirationKey);
  }
}