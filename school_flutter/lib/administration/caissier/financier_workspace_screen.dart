import 'package:flutter/material.dart';
import 'registration_sessions_screen.dart';
import 'dashboard_screen.dart';
import 'package:school_flutter/administration/chef_etablissement/template_chef.dart';
import 'package:http/http.dart' as http;
import 'package:school_flutter/administration/authservice.dart';
import 'dart:convert';
import 'package:school_flutter/config/api_config.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';
import 'package:school_flutter/administration/caissier/caissier_profile_update_page.dart';

class RegistrationRequestsScreen extends StatefulWidget {
  const RegistrationRequestsScreen({super.key});

  @override
  State<RegistrationRequestsScreen> createState() =>
      _RegistrationRequestsScreenState();
}

class _RegistrationRequestsScreenState
    extends State<RegistrationRequestsScreen> {
  List<dynamic> demandes = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchDemandes();
  }

  Future<void> fetchDemandes() async {
    await AuthService.loadTokens();
    try {
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/scolarite/demandes/"),
        headers: AuthService.authHeaders,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          demandes = data;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
        print("Erreur ${response.statusCode} : ${response.body}");
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      print("Erreur lors de la récupération des demandes : $e");
    }
  }

  Future<void> validerDemande(int demandeId) async {
    try {
      final response = await http.post(
        Uri.parse(
            "${ApiConfig.baseUrl}/api/scolarite/demandes/$demandeId/valider/"),
        headers: AuthService.authHeaders,
      );

      if (response.statusCode == 200) {
        setState(() {
          demandes
              .firstWhere((d) => d['id'] == demandeId)['statut'] = 'acceptee';
        });
      } else {
        print("Erreur lors de la validation: ${response.statusCode}");
      }
    } catch (e) {
      print("Erreur: $e");
    }
  }

  Future<void> rejeterDemande(int demandeId) async {
    try {
      final response = await http.post(
        Uri.parse(
            "${ApiConfig.baseUrl}/api/scolarite/demandes/$demandeId/rejeter/"),
        headers: AuthService.authHeaders,
      );

      if (response.statusCode == 200) {
        setState(() {
          demandes
              .firstWhere((d) => d['id'] == demandeId)['statut'] = 'refusee';
        });
      } else {
        print("Erreur lors du rejet: ${response.statusCode}");
      }
    } catch (e) {
      print("Erreur: $e");
    }
  }

  Future<void> telechargerDocument(String? url, String nomDocument) async {
    // Debug: Afficher l'URL reçue
    print('🔍 URL reçue pour $nomDocument: $url');
    
    if (url == null || url.isEmpty || url == 'null') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$nomDocument non disponible'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      // Construire l'URL complète si nécessaire
      String fullUrl;
      if (url.startsWith('http://') || url.startsWith('https://')) {
        fullUrl = url;
      } else {
        // Retirer le "/" au début si présent
        String cleanUrl = url.startsWith('/') ? url.substring(1) : url;
        fullUrl = "${ApiConfig.baseUrl}/$cleanUrl";
      }
      
      print('🌐 URL complète: $fullUrl');

      final uri = Uri.parse(fullUrl);
      
      // Afficher un message avant de tenter le téléchargement
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ouverture de $nomDocument...'),
          backgroundColor: Colors.blue,
          duration: const Duration(seconds: 1),
        ),
      );
      
      bool launched = await launchUrl(
        uri, 
        mode: LaunchMode.externalApplication,
      );
      
      if (launched) {
        print('✅ Document ouvert avec succès');
      } else {
        throw 'Impossible d\'ouvrir le document';
      }
    } catch (e) {
      print('❌ Erreur: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void afficherDocuments(Map<String, dynamic> demande) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Documents de la demande'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Élève: ${demande['eleve_nom']}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 16),
              
              // Bulletin
              _buildDocumentButton(
                icon: Icons.description,
                label: 'Bulletin',
                url: demande['bulletin'],
                available: demande['bulletin'] != null && demande['bulletin'].toString().isNotEmpty,
              ),
              const SizedBox(height: 8),
              
              // Dernier diplôme
              _buildDocumentButton(
                icon: Icons.school,
                label: 'Dernier diplôme',
                url: demande['dernier_diplome'],
                available: demande['dernier_diplome'] != null && demande['dernier_diplome'].toString().isNotEmpty,
              ),
              const SizedBox(height: 8),
              
              // Photo
              _buildDocumentButton(
                icon: Icons.photo,
                label: 'Photo',
                url: demande['photo'],
                available: demande['photo'] != null && demande['photo'].toString().isNotEmpty,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentButton({
    required IconData icon,
    required String label,
    required dynamic url,
    required bool available,
  }) {
    return ElevatedButton.icon(
      onPressed: available
          ? () => telechargerDocument(url?.toString(), label)
          : null,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: available
            ? const Color.fromARGB(255, 67, 115, 255)
            : Colors.grey,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
        disabledBackgroundColor: Colors.grey.shade300,
        disabledForegroundColor: Colors.grey.shade600,
      ),
    );
  }

  Color getStatutColor(String? statut) {
    switch (statut?.toLowerCase()) {
      case 'acceptee':
        return Colors.green;
      case 'refusee':
        return Colors.red;
      case 'en_attente':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String getStatutLabel(String? statut) {
    switch (statut?.toLowerCase()) {
      case 'acceptee':
        return 'Acceptée';
      case 'refusee':
        return 'Refusée';
      case 'en_attente':
        return 'En attente';
      default:
        return statut ?? 'N/A';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (demandes.isEmpty) {
      return const Center(child: Text("Aucune demande trouvée."));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: demandes.length,
      itemBuilder: (context, index) {
        final demande = demandes[index];
        final statutColor = getStatutColor(demande['statut']);

        return Card(
          elevation: 3,
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            title: Text(
              demande['eleve_nom'] ?? 'Élève non disponible',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text('Niveau: ${demande['niveau'] ?? 'N/A'}'),
                Text('Établissement: ${demande['etablissement_nom'] ?? 'N/A'}'),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Text('Statut: '),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: statutColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        getStatutLabel(demande['statut']),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                Text('Date: ${demande['date_demande'] ?? 'N/A'}'),
              ],
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'valider') {
                  await validerDemande(demande['id']);
                } else if (value == 'refuser') {
                  await rejeterDemande(demande['id']);
                } else if (value == 'detail') {
                  afficherDocuments(demande);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'valider',
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 8),
                      Text('Valider'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'refuser',
                  child: Row(
                    children: [
                      Icon(Icons.cancel, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Rejeter'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'detail',
                  child: Row(
                    children: [
                      Icon(Icons.download, color: Colors.blue),
                      SizedBox(width: 8),
                      Text('Télécharger documents'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}



class FinancierWorkspaceScreen extends StatefulWidget {
  const FinancierWorkspaceScreen({super.key});

  @override
  State<FinancierWorkspaceScreen> createState() =>
      _FinancierWorkspaceScreenState();
}

class _FinancierWorkspaceScreenState extends State<FinancierWorkspaceScreen> {
  int _selectedIndex = 0;

  late final List<Widget> _pages;

  final String _userName = "caissier";
  final String _userEmail = "";

  @override
  void initState() {
    super.initState();
    _pages = const [
      DashboardScreen(),
      RegistrationRequestsScreen(),
      RegistrationSessionsScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Responsable Financier'),
        backgroundColor: const Color.fromARGB(255, 67, 115, 255),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              // TODO: Implémenter les notifications
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(_userName),
              accountEmail: Text(_userEmail),
              currentAccountPicture: const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(
                  Icons.person,
                  color: Color.fromARGB(255, 67, 115, 255),
                  size: 50,
                ),
              ),
              decoration: const BoxDecoration(
                color: Color.fromARGB(255, 67, 115, 255),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('Tableau de bord'),
              selected: _selectedIndex == 0,
              onTap: () {
                setState(() {
                  _selectedIndex = 0;
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: const Text('Demandes d\'inscription'),
              selected: _selectedIndex == 1,
              onTap: () {
                setState(() {
                  _selectedIndex = 1;
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month),
              title: const Text('Sessions d\'inscription'),
              selected: _selectedIndex == 2,
              onTap: () {
                setState(() {
                  _selectedIndex = 2;
                });
                Navigator.pop(context);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Paramètres'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.help),
              title: const Text('Aide'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            const Divider(),
            // Dans votre Drawer ou menu
ListTile(
  leading: const Icon(Icons.account_circle),
  title: const Text('Mon Profil'),
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CaissierProfileUpdatePage(),
      ),
    );
  },
),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'Déconnexion',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Déconnexion'),
                    content:
                        const Text('Voulez-vous vraiment vous déconnecter ?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Annuler'),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          await AuthService.clearTokens();
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const TemplateChefLogin(),
                            ),
                            (route) => false,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Déconnexion'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
      body: _pages[_selectedIndex],
    );
  }
}