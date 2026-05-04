import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'teacher_workspace_screen.dart'; // écran pour un établissement
import 'package:school_flutter/administration/chef_etablissement/template_chef.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/administration/enseignant/enseignant_profile_update_page.dart';

class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  int _selectedIndex = 0;
  List<dynamic> _etablissements = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchEtablissements();
  }

  Future<void> _fetchEtablissements() async {
    try {
      final token = AuthService.accessToken;

      final url = Uri.parse("${ApiConfig.baseUrl}/api/utilisateurs/profilEnseignant/mes_etablissements/");

      final response = await http.get(
        url,
        headers: {"Authorization": "Bearer $token",'ngrok-skip-browser-warning': 'true',
    'User-Agent': 'Flutter-App',},
      );

      if (response.statusCode == 200) {
        setState(() {
          _etablissements = jsonDecode(response.body);
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _logout() async {
    await AuthService.clearTokens();
    if (mounted) {
      Navigator.pushReplacement(
  context,
  MaterialPageRoute(builder: (context) => const TemplateChefLogin()),
);
    }
  }

  Widget _buildPageContent() {
    if (_selectedIndex == 0) {
      // Page Accueil
      return const Center(
        child: Text(
          "Bienvenue dans l’espace enseignant ",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      );
    } else if (_selectedIndex == 1) {
      // Page Profil enseignant
      if (_loading) {
        return const Center(child: CircularProgressIndicator(color: Color.fromARGB(255, 67, 115, 255),));
      }
      if (_etablissements.isEmpty) {
        return const Center(
          child: Text("Aucun établissement trouvé."),
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _etablissements.length,
        itemBuilder: (context, index) {
          final etab = _etablissements[index];
          return Card(
            color: Colors.blue.shade50,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const Icon(Icons.school, color: Color.fromARGB(255, 67, 115, 255),),
              title: Text(
                etab["nom"], // nom de l’établissement (à adapter selon ton API)
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text("Ville : ${etab["ville"] ?? "Non précisé"}"),
              trailing: const Icon(Icons.arrow_forward_ios, color: Color.fromARGB(255, 67, 115, 255),),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        TeacherWorkspaceScreen(),
                  ),
                );
              },
            ),
          );
        },
      );
    } else {
      return const Center(child: Text("Sélectionnez une option."));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Espace Enseignant"),
        backgroundColor: Color.fromARGB(255, 67, 115, 255),
      ),
      drawer: Drawer(
        child: Container(
          color: Colors.blue.shade50,
          child: ListView(
            children: [
              DrawerHeader(
                decoration: const BoxDecoration(color: Color.fromARGB(255, 67, 115, 255),),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Icon(Icons.person, size: 60, color: Colors.white),
                    SizedBox(height: 8),
                    Text(
                      "Enseignant",
                      style: TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.home, color: Color.fromARGB(255, 67, 115, 255),),
                title: const Text("Accueil"),
                selected: _selectedIndex == 0,
                onTap: () {
                  setState(() => _selectedIndex = 0);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.person, color: Color.fromARGB(255, 67, 115, 255),),
                title: const Text("Établissements"),
                selected: _selectedIndex == 1,
                onTap: () {
                  setState(() => _selectedIndex = 1);
                  Navigator.pop(context);
                },
              ),
              const Divider(),
              ListTile(
  leading: const Icon(Icons.account_circle),
  title: const Text('Mon Profil'),
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const EnseignantProfileUpdatePage(),
      ),
    );
  },
),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text("Déconnexion"),
                onTap: _logout,
              ),
            ],
          ),
        ),
      ),
      body: _buildPageContent(),
    );
  }
}
