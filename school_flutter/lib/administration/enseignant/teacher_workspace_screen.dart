import 'package:flutter/material.dart';
import 'package:school_flutter/administration/enseignant/enseignant_profile_update_page.dart';
import 'class_detail_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:school_flutter/administration/chef_etablissement/template_chef.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/administration/enseignant/enseignant_profile_update_page.dart';

class TeacherWorkspaceScreen extends StatefulWidget {
  const TeacherWorkspaceScreen({super.key});

  @override
  State<TeacherWorkspaceScreen> createState() => _TeacherWorkspaceScreenState();
}

class _TeacherWorkspaceScreenState extends State<TeacherWorkspaceScreen> {
  int _selectedIndex = 0;

  // Pages pour la navigation
  late final List<Widget> _pages;

  // Données chargées depuis l'API
  Map<String, dynamic> _dashboardData = {};
  List<Map<String, dynamic>> _classes = [];
  bool _isLoading = true;

  // API endpoints used:
  // - GET /api/scolarite/stats/ -> returns dashboard summary
  // - GET /api/scolarite/classes/ -> returns list of classes
  final String baseUrl = '${ApiConfig.baseUrl}';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final headers = AuthService.authHeaders;
  // Backend provides general stats under scolarite and classes under scolarite
  final dashboardResp = await http.get(Uri.parse('$baseUrl/api/scolarite/stats/'), headers: headers);
  final classesResp = await http.get(Uri.parse('$baseUrl/api/administration/salles/'), headers: headers);

      // Debug logs to help diagnose missing UI updates / unexpected payloads
      // These print statements appear in the Flutter run console.
      try {
        print('DEBUG: stats status=${dashboardResp.statusCode} body=${dashboardResp.body}');
      } catch (e) {}
      try {
        print('DEBUG: classes status=${classesResp.statusCode} body=${classesResp.body}');
      } catch (e) {}

      if (dashboardResp.statusCode == 200) {
        _dashboardData = jsonDecode(dashboardResp.body) as Map<String, dynamic>;
      } else {
        _dashboardData = {};
      }

      if (classesResp.statusCode == 200) {
        final data = jsonDecode(classesResp.body);
        // Expecting a list of classes
        _classes = List<Map<String, dynamic>>.from(data is List ? data : data['results'] ?? []);

        // If the backend response doesn't include student counts, try to fetch class details
        // to obtain a reliable number of students. Do this in parallel to avoid blocking UI.
        final missingCount = _classes.where((c) {
          return (c['nombreEleves'] == null && c['eleves'] == null && c['eleves_count'] == null && c['students_count'] == null);
        }).toList();
        if (missingCount.isNotEmpty) {
          try {
            final futures = missingCount.map((c) async {
              try {
                final id = c['id'];
                if (id == null) return;
                final detailResp = await http.get(Uri.parse('$baseUrl/api/administration/salles/$id/'), headers: headers);
                if (detailResp.statusCode == 200) {
                  final detail = jsonDecode(detailResp.body);
                  // If detail has an 'eleves' list, use its length
                  if (detail is Map<String, dynamic>) {
                    if (detail['eleves'] is List) {
                      c['nombreEleves'] = (detail['eleves'] as List).length;
                    } else if (detail['eleves_count'] != null) {
                      c['nombreEleves'] = detail['eleves_count'];
                    } else if (detail['nombreEleves'] != null) {
                      c['nombreEleves'] = detail['nombreEleves'];
                    }
                    // merge some common fields if missing
                    c.addAll(detail);
                  }
                }
              } catch (e) {
                // ignore single class failure
              }
            });
            await Future.wait(futures);
          } catch (e) {
            // ignore
          }
        }
      } else {
        _classes = [];
      }
    } catch (e) {
      _dashboardData = {};
      _classes = [];
    } finally {
      setState(() => _isLoading = false);
      _pages = [
        DashboardPage(data: _dashboardData),
        ClassListPage(classes: _classes),
        NotificationsPage(activities: List<Map<String, dynamic>>.from(_dashboardData['recentActivity'] ?? [])),
      ];
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _deconnexion(BuildContext context) {
    Navigator.pushReplacement(
      context,
  MaterialPageRoute(builder: (context) => const TemplateChefLogin()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Enseignant'),
        backgroundColor: Color.fromARGB(255, 67, 115, 255),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Color.fromARGB(255, 67, 115, 255),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.school,
                      size: 40,
                      color: Color.fromARGB(255, 67, 115, 255),
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Enseignant',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Accueil'),
              selected: _selectedIndex == 0,
              onTap: () {
                _onItemTapped(0);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.class_),
              title: const Text(' classes'),
              selected: _selectedIndex == 1,
              onTap: () {
                _onItemTapped(1);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications),
              title: const Text('Notifications'),
              selected: _selectedIndex == 2,
              onTap: () {
                _onItemTapped(2);
                Navigator.pop(context);
              },
            ),
            const Divider(),
            // Dans votre Drawer ou menu

            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Déconnexion'),
              onTap: () => _deconnexion(context),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _pages[_selectedIndex],
    );
  }
}

class ClassListPage extends StatelessWidget {
  final List<Map<String, dynamic>> classes;

  const ClassListPage({super.key, this.classes = const []});

  // Helper to compute number of students from different possible backend keys
  String _resolveStudentCount(Map<String, dynamic> c) {
    try {
      if (c['nombreEleves'] != null) return c['nombreEleves'].toString();
      if (c['eleves_count'] != null) return c['eleves_count'].toString();
      if (c['students_count'] != null) return c['students_count'].toString();
      if (c['eleve'] is List) return (c['eleve'] as List).length.toString();
      if (c['students'] is List) return (c['students'] as List).length.toString();
      // Some backends return a 'students' numeric field
      if (c['students'] != null) return c['students'].toString();
    } catch (e) {
      // ignore and fallthrough
    }
    return '0';
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> displayClasses = classes;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mes Classes',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color.fromARGB(255, 67, 115, 255),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: displayClasses.length,
              itemBuilder: (context, index) {
                final classe = displayClasses[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                        title: Text(
                          classe['nom']?.toString() ?? classe['name']?.toString() ?? 'Classe',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                       
                        Text(
                          'Nombre d\'élèves: ${_resolveStudentCount(classe)}',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                    trailing: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ClassDetailScreen(
                                  classData: classe,
                                ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color.fromARGB(255, 67, 115, 255),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Accéder'),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  final Map<String, dynamic> data;

  const DashboardPage({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête avec statistiques
          Row(
            children: [
              _buildStatCard(
                'Classes',
                (data['total_classes'] ?? data['totalClasses'] ?? data['classes_count'] ?? 0).toString(),
                Icons.class_,
                Color.fromARGB(255, 67, 115, 255),
              ),
              const SizedBox(width: 16),
            ],
          ),
          const SizedBox(height: 24),

          // Prochain cours
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Prochain cours',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NotificationsPage extends StatelessWidget {
  final List activities;

  const NotificationsPage({super.key, required this.activities});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Notifications',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color.fromARGB(255, 67, 115, 255),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: activities.length,
              itemBuilder: (context, index) {
                final activity = activities[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: activity['type'] == 'Note' 
                          ? Color.fromARGB(255, 67, 115, 255).withOpacity(0.2)
                          : Colors.red.withOpacity(0.2),
                      child: Icon(
                        activity['type'] == 'Note' ? Icons.grade : Icons.event_busy,
                        color: activity['type'] == 'Note' ? Colors.blue : Colors.red,
                      ),
                    ),
                    title: Text(activity['class'] as String),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(activity['description'] as String),
                        Text(
                          activity['date'] as String,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
