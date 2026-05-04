import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';

class StatistiquesService {
  // 🔹 Méthode pour récupérer toutes les stats depuis l'API Django
  static Future<Map<String, int>> fetchStats() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/utilisateurs/stats/overview/'),
        headers: {
          ...AuthService.authHeaders,
          'ngrok-skip-browser-warning': 'true',
          'User-Agent': 'Flutter-App',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Erreur API: ${response.statusCode}');
      }

      final Map<String, dynamic> data = jsonDecode(response.body);

      // Transformer les valeurs dynamiques en int
      return {
        'total': data['total_users'] ?? 0,
        'eleves': data['total_eleves'] ?? 0,
        'enseignants': data['total_enseignants'] ?? 0,
        'caissiers': data['total_caissier'] ?? 0,
        'censeurs': data['total_censeur'] ?? 0,
        'chefsEtablissement': data['total_chef'] ?? 0,
        'parents': data['total_parent'] ?? 0,
        'administrateurs': data['total_administrateur'] ?? 0,
      };
    } catch (e) {
      print("⚠️ [StatistiquesService] Erreur fetchStats : $e");
      return {
        'total': 0,
        'eleves': 0,
        'enseignants': 0,
        'caissiers': 0,
        'censeurs': 0,
        'chefsEtablissement': 0,
        'parents': 0,
        'administrateurs': 0,
      };
    }
  }
}
