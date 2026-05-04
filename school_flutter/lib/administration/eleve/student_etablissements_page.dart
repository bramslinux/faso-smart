import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/screens/student/dashboard/student_dashboard_screen.dart';

class StudentEtablissementPage extends StatefulWidget {
  const StudentEtablissementPage({Key? key}) : super(key: key);

  @override
  _StudentEtablissementPageState createState() => _StudentEtablissementPageState();
}

class _StudentEtablissementPageState extends State<StudentEtablissementPage> {
  bool _isLoading = true;
  List<dynamic> etablissements = [];

  final String baseUrl = "${ApiConfig.baseUrl}/api/scolarite/";

  @override
  void initState() {
    super.initState();
    _fetchEtablissements();
  }

  Future<void> _fetchEtablissements() async {
    try {
      final response = await http.get(
        Uri.parse("${baseUrl}inscriptions/etablissements-eleve/"),
        headers: AuthService.authHeaders,
      );

      if (response.statusCode == 200) {
        setState(() {
          etablissements = json.decode(response.body);
          _isLoading = false;
        });
      } else {
        throw Exception("Erreur serveur : ${response.statusCode}");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur réseau : $e")),
      );
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mes établissements"),
        backgroundColor: const Color.fromARGB(255, 67, 115, 255),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : etablissements.isEmpty
              ? const Center(
                  child: Text(
                    "Aucun établissement trouvé.",
                    style: TextStyle(fontSize: 16, color: Colors.black54),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: etablissements.length,
                  itemBuilder: (context, index) {
                    final etab = etablissements[index];
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: CircleAvatar(
                          backgroundColor: const Color.fromARGB(255, 67, 115, 255),
                          child: Text(
                            etab['nom'] != null && etab['nom'].isNotEmpty
                                ? etab['nom'][0].toUpperCase()
                                : '?',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(
                          etab['nom'] ?? "Nom non disponible",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        subtitle: Text(
                          etab['adresse'] ?? "Adresse non renseignée",
                          style: const TextStyle(color: Colors.black54),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, color: Colors.grey),
                        onTap: () {
                          // 🧭 Redirige vers la page d’inscription liée à l’établissement
                         if (mounted) {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const StudentDashboard(),
                                  ),
                                );
  }
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
