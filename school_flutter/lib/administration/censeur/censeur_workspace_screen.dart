import 'package:flutter/material.dart';
import 'package:school_flutter/administration/chef_etablissement/template_chef.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:school_flutter/administration/censeur/censeur_profile_update_page.dart';
import 'package:school_flutter/administration/censeur/emploi_temps.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/administration/censeur/modifieDevoir.dart';

class CenseurWorkspaceScreen extends StatefulWidget {
  const CenseurWorkspaceScreen({super.key});

  @override
  State<CenseurWorkspaceScreen> createState() => _CenseurWorkspaceScreenState();
}

class _CenseurWorkspaceScreenState extends State<CenseurWorkspaceScreen> {
  int _selectedIndex = 0;
  int _previousIndex = 0;
  bool _isLoading = true;
  
  Map<String, dynamic> _dashboardData = {
    'totalTeachers': 0,
    'totalExams': 0,
    'upcomingExams': [],
    'recentActivities': [],
    'allExams': [],
    'allSessions': [],
  };

  List<Widget> _pages = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _onItemTapped(int index) {
    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });
    
    // Rafraîchir quand on revient au dashboard
    if (index == 0 && _previousIndex != 0) {
      print('🔄 Retour au dashboard, rechargement des données...');
      _loadData();
    }
  }

  Future<void> _loadData() async {
    // Ne pas afficher le spinner si c'est un rafraîchissement
    if (_dashboardData['totalTeachers'] == 0) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }

      final headers = AuthService.authHeaders;
      const duration = Duration(seconds: 30);

      print('Début du chargement depuis: ${ApiConfig.baseUrl}');

      final List<Future<http.Response>> futures = [
        // Count enseignants
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/utilisateurs/profilEnseignant/'),
          headers: headers,
        ).timeout(duration),
        // Count devoirs
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/utilisateurs/devoirs/count/'),
          headers: headers,
        ).timeout(duration),
        // Prochains devoirs
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/utilisateurs/devoirs/upcoming/'),
          headers: headers,
        ).timeout(duration),
        // Activités récentes
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/utilisateurs/activites/recentes/'),
          headers: headers,
        ).timeout(duration),
        // Tous les devoirs
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/devoirs/'),
          headers: headers,
        ).timeout(duration),
        // Toutes les séances
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/seances/'),
          headers: headers,
        ).timeout(duration),
      ];

      final responses = await Future.wait(futures);

      // 1️⃣ Total enseignants
      print('📊 Response[0] Status: ${responses[0].statusCode}');
      print('📊 Response[0] Body: ${responses[0].body}');
      
      if (responses[0].statusCode == 200) {
        try {
          final data = jsonDecode(responses[0].body);
          print('📊 Decoded data[0]: $data (type: ${data.runtimeType})');
          
          if (data is int) {
            _dashboardData['totalTeachers'] = data;
          } else if (data is Map && data.containsKey('count')) {
            _dashboardData['totalTeachers'] = data['count'];
          } else {
            print('⚠️ Format inattendu pour totalTeachers');
            _dashboardData['totalTeachers'] = 0;
          }
          
          print('✅ totalTeachers final: ${_dashboardData['totalTeachers']}');
        } catch (e) {
          print('❌ Erreur parsing totalTeachers: $e');
          _dashboardData['totalTeachers'] = 0;
        }
      } else {
        print('❌ Erreur HTTP totalTeachers: ${responses[0].statusCode}');
        _dashboardData['totalTeachers'] = 0;
      }

      // 2️⃣ Total devoirs
      print('📊 Response[1] Status: ${responses[1].statusCode}');
      print('📊 Response[1] Body: ${responses[1].body}');
      
      if (responses[1].statusCode == 200) {
        try {
          final data = jsonDecode(responses[1].body);
          print('📊 Decoded data[1]: $data (type: ${data.runtimeType})');
          
          if (data is int) {
            _dashboardData['totalExams'] = data;
          } else if (data is Map && data.containsKey('count')) {
            _dashboardData['totalExams'] = data['count'];
          } else {
            print('⚠️ Format inattendu pour totalExams');
            _dashboardData['totalExams'] = 0;
          }
          
          print('✅ totalExams final: ${_dashboardData['totalExams']}');
        } catch (e) {
          print('❌ Erreur parsing totalExams: $e');
          _dashboardData['totalExams'] = 0;
        }
      } else {
        print('❌ Erreur HTTP totalExams: ${responses[1].statusCode}');
        _dashboardData['totalExams'] = 0;
      }

      // 3️⃣ Prochains devoirs
      if (responses[2].statusCode == 200) {
        final data = jsonDecode(responses[2].body);
        _dashboardData['upcomingExams'] =
            (data is List ? data : data['results'] ?? [])
                .map<Map<String, dynamic>>((exam) => {
                      'class': exam['classe_nom'] ?? 'Inconnu',
                      'subject': exam['cours_libelle'] ?? 'Inconnu',
                      'date': exam['date_devoir'] ?? '',
                      'time': exam['heure'] ?? '',
                    })
                .toList();
      } else {
        _dashboardData['upcomingExams'] = [];
      }

      // 4️⃣ Activités récentes
      if (responses[3].statusCode == 200) {
        final data = jsonDecode(responses[3].body);
        _dashboardData['recentActivities'] =
            List<Map<String, dynamic>>.from(
                data is List ? data : data['results'] ?? []);
      } else {
        _dashboardData['recentActivities'] = [];
      }

      // 5️⃣ Tous les devoirs
      if (responses[4].statusCode == 200) {
        final data = jsonDecode(responses[4].body);
        _dashboardData['allExams'] =
            (data is List ? data : data['results'] ?? [])
                .map<Map<String, dynamic>>((exam) => {
                      'class': exam['classe_nom'] ?? 'Inconnu',
                      'subject': exam['cours_libelle'] ?? 'Inconnu',
                      'date': exam['date_devoir'] ?? '',
                      'time': exam['heure'] ?? '',
                    })
                .toList();
      } else {
        _dashboardData['allExams'] = [];
      }

      // 6️⃣ Toutes les séances
      if (responses[5].statusCode == 200) {
        final data = jsonDecode(responses[5].body);
        _dashboardData['allSessions'] =
            (data is List ? data : data['results'] ?? [])
                .map<Map<String, dynamic>>((session) => {
                      'teacher': session['enseignant_nom'] ?? 'Inconnu',
                      'course': session['cours_libelle'] ?? 'Inconnu',
                      'room': session['salle_nom'] ?? 'Inconnu',
                      'day': session['jours'] ?? '',
                      'start_time': session['heure_debut'] ?? '',
                    })
                .toList();
      } else {
        _dashboardData['allSessions'] = [];
      }

      print('✅ Chargement terminé');
      print('Dashboard data final: $_dashboardData');

      // Met à jour les pages après récupération des données
      if (mounted) {
        setState(() {
          _pages = [
            DashboardPage(
              data: _dashboardData,
              onRefresh: _loadData, // Pull-to-refresh
            ),
            AddHomeworkPage(),
            AddSessionPage(),
            const ListHomeworkPage(),
            const ViewSessionsPage(),
            const EmploiTempsPage(),
          ];
        });
      }
    } catch (e, stackTrace) {
      print('❌ ERROR: $e\n$stackTrace');
      _showError('Erreur lors du chargement des données');
      
      // Initialiser avec des valeurs par défaut en cas d'erreur
      if (mounted) {
        setState(() {
          _dashboardData = {
            'totalTeachers': 0,
            'totalExams': 0,
            'upcomingExams': [],
            'recentActivities': [],
            'allExams': [],
            'allSessions': [],
          };
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  void _deconnexion(BuildContext context) async {
    await AuthService.clearTokens();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const TemplateChefLogin()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Afficher le spinner seulement au premier chargement
    if (_isLoading && _dashboardData['totalTeachers'] == 0) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Chargement...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Censeur'),
        backgroundColor: const Color(0xFF4A90E2),
        actions: [
          // Bouton de rafraîchissement manuel
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadData(),
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF4A90E2)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.school, size: 40, color: Color(0xFF4A90E2)),
                  ),
                  SizedBox(height: 10),
                  Text('Censeur', style: TextStyle(color: Colors.white, fontSize: 18)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('Tableau de bord'),
              selected: _selectedIndex == 0,
              onTap: () {
                _onItemTapped(0);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Programmer un devoir'),
              selected: _selectedIndex == 1,
              onTap: () {
                _onItemTapped(1);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.event),
              title: const Text('Ajouter une séance'),
              selected: _selectedIndex == 2,
              onTap: () {
                _onItemTapped(2);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.list_alt),
              title: const Text('Lister les devoirs'),
              selected: _selectedIndex == 3,
              onTap: () {
                _onItemTapped(3);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.view_list),
              title: const Text('Voir les séances'),
              selected: _selectedIndex == 4,
              onTap: () {
                _onItemTapped(4);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart),
              title: const Text('Emploi du temps'),
              selected: _selectedIndex == 5,
              onTap: () {
                _onItemTapped(5);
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
        builder: (context) => const CenseurProfileUpdatePage(),
      ),
    );
  },
),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Déconnexion'),
              onTap: () => _deconnexion(context),
            ),
          ],
        ),
      ),
      body: _pages.isNotEmpty ? _pages[_selectedIndex] : const SizedBox(),
    );
  }
}

// ============================================================
// DASHBOARD PAGE avec Pull-to-Refresh
// ============================================================

class DashboardPage extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback? onRefresh;

  const DashboardPage({
    super.key, 
    required this.data,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        onRefresh?.call();
        // Attendre un peu pour l'animation
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 📊 Statistiques
            Row(
              children: [
                _buildStatCard(
                  'Enseignants',
                  data['totalTeachers']?.toString() ?? '0',
                  Icons.people,
                  Colors.blue,
                ),
                const SizedBox(width: 16),
                _buildStatCard(
                  'Devoirs programmés',
                  data['totalExams']?.toString() ?? '0',
                  Icons.assignment,
                  Colors.orange,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 📝 Prochains devoirs
            const Text(
              'Prochains devoirs',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ..._buildUpcomingExams(),

            const SizedBox(height: 24),

            // 📌 Activités récentes
            const Text(
              'Activités récentes',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ..._buildRecentActivities(),

            const SizedBox(height: 24),

            // 📅 Séances à venir
            const Text(
              'Séances à venir',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ..._buildSessions(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildUpcomingExams() {
    final exams = data['upcomingExams'] as List? ?? [];
    
    if (exams.isEmpty) {
      return [const Text('Aucun devoir prévu.', style: TextStyle(color: Colors.grey))];
    }

    return exams.map<Widget>((exam) {
      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0xFF4A90E2),
            child: Icon(Icons.assignment, color: Colors.white),
          ),
          title: Text('${exam['class']} - ${exam['subject']}'),
          subtitle: Text('${exam['date']} à ${exam['time']}'),
        ),
      );
    }).toList();
  }

  List<Widget> _buildRecentActivities() {
    final activities = data['recentActivities'] as List? ?? [];
    
    if (activities.isEmpty) {
      return [const Text('Aucune activité récente.', style: TextStyle(color: Colors.grey))];
    }

    return activities.map<Widget>((activity) {
      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: const Icon(Icons.event_note, color: Colors.green),
          title: Text(activity['title'] ?? 'Activité inconnue'),
          subtitle: Text(activity['description'] ?? ''),
          trailing: Text(activity['date'] ?? ''),
        ),
      );
    }).toList();
  }

  List<Widget> _buildSessions() {
    final sessions = data['allSessions'] as List? ?? [];
    
    if (sessions.isEmpty) {
      return [const Text('Aucune séance programmée.', style: TextStyle(color: Colors.grey))];
    }

    return sessions.take(5).map<Widget>((session) {
      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: const Icon(Icons.schedule, color: Colors.purple),
          title: Text('${session['course']} - ${session['teacher']}'),
          subtitle: Text(
            '${session['day']} de ${session['start_time']} en salle ${session['room']}',
          ),
        ),
      );
    }).toList();
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    // Gestion robuste des valeurs null ou invalides
    String displayValue = value;
    
    if (value == 'null' || value.isEmpty) {
      displayValue = '0';
    }
    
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
                displayValue,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              Text(
                title,
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// PAGE D'AJOUT DE DEVOIRS
class AddHomeworkPage extends StatefulWidget {
  const AddHomeworkPage({super.key});

  @override
  State<AddHomeworkPage> createState() => _AddHomeworkPageState();
}

class _AddHomeworkPageState extends State<AddHomeworkPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _typeController = TextEditingController();
  final TextEditingController _maxNoteController = TextEditingController(
    text: '20',
  );

  int? _selectedCoursId; // Remplacer _selectedclasseId
  int? _selectedPourcentageId;
  int? _selectedTrimestreId; // Nouveau champ
  int? _selectedSalleId; // Nouveau champ
  DateTime? _homeworkDate;

  List<Map<String, dynamic>> _pourcentages = [];
  List<Map<String, dynamic>> _cours = []; // Remplacer _classes
  List<Map<String, dynamic>> _trimestres = []; // Nouveau
  List<Map<String, dynamic>> _salles = []; // Nouveau

  final List<String> _homeworkTypes = [
    'Examen',
    'Composition',
    'Devoir',
    'Interrogation',
    'Exposé',
  ];

  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _typeController.dispose();
    _maxNoteController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }
      final headers = AuthService.authHeaders;
      const duration = Duration(seconds: 30);

      final List<Future> futures = [
        http
            .get(
              Uri.parse("${ApiConfig.baseUrl}/api/scolarite/cours/"),
              headers: headers,
            )
            .timeout(duration), // Endpoint pour cours
        http
            .get(
              Uri.parse("${ApiConfig.baseUrl}/api/pedagogie/pourcentages/"),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse("${ApiConfig.baseUrl}/api/pedagogie/trimestres/"),
              headers: headers,
            )
            .timeout(duration), // Endpoint pour trimestres
        http
            .get(
              Uri.parse("${ApiConfig.baseUrl}/api/administration/salles/"),
              headers: headers,
            )
            .timeout(duration), // Endpoint pour salles
      ];
      final responses = await Future.wait(futures);

      final coursResponse = responses[0] as http.Response;
      final pourcentagesResponse = responses[1] as http.Response;
      final trimestresResponse = responses[2] as http.Response;
      final sallesResponse = responses[3] as http.Response;

      if (coursResponse.statusCode == 200) {
        final data = jsonDecode(coursResponse.body);
        _cours = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }
      if (pourcentagesResponse.statusCode == 200) {
        final data = jsonDecode(pourcentagesResponse.body);
        _pourcentages = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }
      if (trimestresResponse.statusCode == 200) {
        final data = jsonDecode(trimestresResponse.body);
        _trimestres = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }
      if (sallesResponse.statusCode == 200) {
        final data = jsonDecode(sallesResponse.body);
        _salles = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }
    } on TimeoutException catch (e) {
      print('TIMEOUT: $e');
      _showError('Délai d\'attente dépassé');
    } on SocketException catch (e) {
      print('SOCKET ERROR: $e');
      _showError('Erreur de connexion réseau');
    } catch (e) {
      print('ERROR: $e');
      _showError('Erreur de chargement des données : $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  void _showSuccess(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green),
      );
    }
  }

  Future<void> _selectDate(BuildContext context, bool isPublicationDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2026),
    );

    if (picked != null) {
      setState(() {
        _homeworkDate = picked;
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (_homeworkDate == null) {
      _showError('Veuillez sélectionner une date de devoir');
      return;
    }
    if (_selectedCoursId == null) {
      _showError('Veuillez sélectionner un cours');
      return;
    }
    if (_selectedTrimestreId == null) {
      _showError('Veuillez sélectionner un trimestre');
      return;
    }
    if (_selectedSalleId == null) {
      _showError('Veuillez sélectionner une salle');
      return;
    }
    setState(() => _isSubmitting = true);

    try {
      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }
      final requestData = {
        'titre': _titleController.text.trim(),
        'cours': _selectedCoursId, // Remplacer 'classe' par 'cours'
        'pourcentage': _selectedPourcentageId,
        'date_devoir': _homeworkDate!.toIso8601String().split('T')[0],
        'type': _typeController.text.trim(),
        'note_max': double.tryParse(_maxNoteController.text) ?? 20.0,
        'trimestre': _selectedTrimestreId, // Nouveau champ
        'salle': _selectedSalleId, // Nouveau champ
      };

      print('Envoi vers: ${ApiConfig.baseUrl}/api/pedagogie/devoirs/');
      print('Données: $requestData');

      final response = await http
          .post(
            Uri.parse("${ApiConfig.baseUrl}/api/pedagogie/devoirs/"),
            headers: AuthService.authHeaders,
            body: jsonEncode(requestData),
          )
          .timeout(const Duration(seconds: 30));

      print('Réponse: ${response.statusCode}');
      print('Body: ${response.body}');

      if (response.statusCode == 201) {
        _showSuccess('Devoir ajouté avec succès');
        _resetForm();
      } else if (response.statusCode == 401) {
        bool refreshed = await AuthService.refreshAccesToken();
        if (refreshed) {
          final retryResponse = await http
              .post(
                Uri.parse("${ApiConfig.baseUrl}/api/pedagogie/devoirs/"),
                headers: AuthService.authHeaders,
                body: jsonEncode(requestData),
              )
              .timeout(const Duration(seconds: 30));
          if (retryResponse.statusCode == 201) {
            _showSuccess('Devoir ajouté avec succès');
            _resetForm();
          } else {
            _handleErrorResponse(retryResponse);
          }
        } else {
          _showError('Session expirée. Veuillez vous reconnecter.');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const TemplateChefLogin()),
          );
        }
      } else {
        _handleErrorResponse(response);
      }
    } on TimeoutException catch (e) {
      print('TIMEOUT: $e');
      _showError('Délai d\'attente dépassé');
    } on SocketException catch (e) {
      print('SOCKET ERROR: $e');
      _showError('Erreur de connexion réseau');
    } catch (e) {
      print('ERROR: $e');
      _showError('Erreur réseau : $e');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _handleErrorResponse(http.Response response) {
    String errorMessage = 'Erreur lors de l\'ajout du devoir';
    try {
      final errorData = jsonDecode(response.body);
      if (response.statusCode == 400 && errorData is Map) {
        List<String> errors = [];
        errorData.forEach((key, value) {
          if (value is List) {
            errors.add('$key: ${value.join(', ')}');
          } else {
            errors.add('$key: $value');
          }
        });
        errorMessage = errors.join('\n');
      } else {
        errorMessage = errorData['detail'] ?? errorMessage;
      }
    } catch (e) {
      print('Erreur parsing JSON: $e');
    }
    _showError(errorMessage);
  }

  void _resetForm() {
    _formKey.currentState!.reset();
    _titleController.clear();
    _typeController.clear();
    _maxNoteController.text = '20';

    setState(() {
      _selectedCoursId = null;
      _selectedPourcentageId = null;
      _selectedTrimestreId = null;
      _selectedSalleId = null;
      _homeworkDate = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Chargement des données...'),
          ],
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Programmer un nouveau devoir',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informations du devoir',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Titre du devoir *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.title),
                        hintText: 'Ex: Contrôle de mathématiques Ch.1',
                      ),
                      validator:
                          (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Le titre est obligatoire'
                                  : null,
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ), // limite la largeur
                      child: Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              decoration: const InputDecoration(
                                labelText: 'Type de devoir*',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.category),
                              ),
                              isExpanded:
                                  true, // ← très important pour dropdown
                              value:
                                  _typeController.text.isEmpty
                                      ? null
                                      : _typeController.text,
                              items:
                                  _homeworkTypes
                                      .map(
                                        (type) => DropdownMenuItem<String>(
                                          value: type,
                                          child: Text(
                                            type,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (value) {
                                setState(() {
                                  _typeController.text = value ?? '';
                                });
                              },
                              validator:
                                  (value) =>
                                      value == null
                                          ? 'Sélectionnez un type'
                                          : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _maxNoteController,
                              decoration: const InputDecoration(
                                labelText: 'Note maximale *',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.score),
                                suffixText: 'pts',
                              ),
                              keyboardType: TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty)
                                  return 'Note maximale obligatoire';
                                final note = double.tryParse(value);
                                if (note == null || note <= 0)
                                  return 'Note invalide';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Attribution',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(
                        labelText: 'Cours *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.book),
                      ),
                      value: _selectedCoursId,
                      items:
                          _cours
                              .map(
                                (cours) => DropdownMenuItem<int>(
                                  value: cours['id'],
                                  child: Text(cours['libelle'] ?? 'Inconnu'),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (value) => setState(() => _selectedCoursId = value),
                      validator:
                          (value) =>
                              value == null ? 'Sélectionnez un cours' : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(
                        labelText: 'Pourcentage *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.percent),
                      ),
                      value: _selectedPourcentageId,
                      items:
                          _pourcentages
                              .map(
                                (pourcentage) => DropdownMenuItem<int>(
                                  value: pourcentage['id'],
                                  child: Text(
                                    '${pourcentage['valeur'] ?? ''}% - ${pourcentage['nom'] ?? ''}',
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (value) =>
                              setState(() => _selectedPourcentageId = value),
                      validator:
                          (value) =>
                              value == null
                                  ? 'Sélectionnez un pourcentage'
                                  : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(
                        labelText: 'Trimestre *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_month),
                      ),
                      value: _selectedTrimestreId,
                      items:
                          _trimestres
                              .map(
                                (trimestre) => DropdownMenuItem<int>(
                                  value: trimestre['id'],
                                  child: Text(
                                    trimestre['nom'] ?? 'Inconnu',
                                  ), // Assurez-vous que l'API retourne un champ 'nom' ou équivalent
                                ),
                              )
                              .toList(),
                      onChanged:
                          (value) =>
                              setState(() => _selectedTrimestreId = value),
                      validator:
                          (value) =>
                              value == null
                                  ? 'Sélectionnez un trimestre'
                                  : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(
                        labelText: 'Salle *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.room),
                      ),
                      value: _selectedSalleId,
                      items:
                          _salles
                              .map(
                                (salle) => DropdownMenuItem<int>(
                                  value: salle['id'],
                                  child: Text(salle['nom'] ?? 'Inconnu'),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (value) => setState(() => _selectedSalleId = value),
                      validator:
                          (value) =>
                              value == null ? 'Sélectionnez une salle' : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Planning',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      color: Colors.orange[50],
                      child: ListTile(
                        leading: const Icon(
                          Icons.assignment_turned_in,
                          color: Colors.orange,
                        ),
                        title: Text(
                          _homeworkDate == null
                              ? 'Date du devoir *'
                              : 'Devoir: ${_homeworkDate!.day.toString().padLeft(2, '0')}/${_homeworkDate!.month.toString().padLeft(2, '0')}/${_homeworkDate!.year}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _selectDate(context, false),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitForm,
                icon:
                    _isSubmitting
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                        : const Icon(Icons.assignment_add),
                label: Text(
                  _isSubmitting ? 'Ajout en cours...' : 'Programmer le devoir',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A90E2),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddSessionPage extends StatefulWidget {
  const AddSessionPage({super.key});

  @override
  State<AddSessionPage> createState() => _AddSessionPageState();
}

class _AddSessionPageState extends State<AddSessionPage> {
  final _formKey = GlobalKey<FormState>();

  int? _selectedTeacherId;
  int? _selectedCourseId;
  int? _selectedRoomId;
  int? _selectedPeriodeId;
  String? _selectedDay;
  TimeOfDay? _selectedStartTime;
  TimeOfDay? _selectedEndTime;

  List<Map<String, dynamic>> _teachers = [];
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _rooms = [];
  List<Map<String, dynamic>> _periodes = [];

  final List<String> _days = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ];

  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }

      final headers = AuthService.authHeaders;
      const duration = Duration(seconds: 30);

      final responses = await Future.wait([
        http
            .get(
              Uri.parse(
                '${ApiConfig.baseUrl}/api/utilisateurs/profilEnseignant/',
              ),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/scolarite/cours/'),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/administration/salles/'),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/administration/periodes/'),
              headers: headers,
            )
            .timeout(duration),
      ]);

      final teachersResponse = responses[0];
      final coursesResponse = responses[1];
      final roomsResponse = responses[2];
      final periodesResponse = responses[3];

      if (teachersResponse.statusCode == 200) {
        final data = jsonDecode(teachersResponse.body);
        _teachers = List<Map<String, dynamic>>.from(
          data is List ? data : data['enseignants'] ?? [],
        );
      }

      if (coursesResponse.statusCode == 200) {
        final data = jsonDecode(coursesResponse.body);
        _courses = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }

      if (roomsResponse.statusCode == 200) {
        final data = jsonDecode(roomsResponse.body);
        _rooms = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }

      if (periodesResponse.statusCode == 200) {
        final data = jsonDecode(periodesResponse.body);
        _periodes = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }
    } on TimeoutException {
      _showError('Délai d\'attente dépassé');
    } on SocketException {
      _showError('Erreur de connexion réseau');
    } catch (e) {
      _showError('Erreur de chargement des données : $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  Future<void> _selectStartTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => _selectedStartTime = picked);
    }
  }

  Future<void> _selectEndTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => _selectedEndTime = picked);
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedStartTime == null || _selectedEndTime == null) {
      _showError('Veuillez sélectionner les heures de début et de fin');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }

      final requestData = {
        'enseignant': _selectedTeacherId,
        'cours': _selectedCourseId,
        'salle': _selectedRoomId,
        'periode': _selectedPeriodeId,
        'jours': _selectedDay,
        'heure_debut':
            '${_selectedStartTime!.hour.toString().padLeft(2, '0')}:${_selectedStartTime!.minute.toString().padLeft(2, '0')}:00',
        'heure_fin':
            '${_selectedEndTime!.hour.toString().padLeft(2, '0')}:${_selectedEndTime!.minute.toString().padLeft(2, '0')}:00',
      };

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/seances/'),
        headers: AuthService.authHeaders,
        body: jsonEncode(requestData),
      );

      if (response.statusCode == 201) {
        _showSuccess('Séance ajoutée avec succès');
        _resetForm();
      } else {
        _handleErrorResponse(response);
      }
    } on TimeoutException {
      _showError('Délai d\'attente dépassé');
    } on SocketException {
      _showError('Erreur de connexion réseau');
    } catch (e) {
      _showError('Erreur : $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _handleErrorResponse(http.Response response) {
    String message = 'Erreur lors de l\'ajout de la séance';
    try {
      final data = jsonDecode(response.body);
      if (response.statusCode == 400 && data is Map) {
        if (data.containsKey('non_field_errors')) {
          message = 'Conflit : Une séance avec ces paramètres existe déjà.';
        } else {
          message = data.entries
              .map(
                (e) =>
                    '${e.key}: ${e.value is List ? e.value.join(", ") : e.value}',
              )
              .join('\n');
        }
      } else if (data['detail'] != null) {
        message = data['detail'];
      }
    } catch (_) {}
    _showError(message);
  }

  void _resetForm() {
    _formKey.currentState!.reset();
    setState(() {
      _selectedTeacherId = null;
      _selectedCourseId = null;
      _selectedRoomId = null;
      _selectedPeriodeId = null;
      _selectedDay = null;
      _selectedStartTime = null;
      _selectedEndTime = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Chargement des données...'),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            const Text(
              'Ajouter une nouvelle séance',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),

            // --- Participants et Lieu ---
            _buildDropdownCard('Participants et Lieu', [
              _buildDropdown<int>(
                label: 'Enseignant *',
                icon: Icons.person,
                value: _selectedTeacherId,
                items:
                    _teachers
                        .map(
                          (t) => DropdownMenuItem<int>(
                            value: t['profil_id'],
                            child: Text(
                              '${t['prenom'] ?? ''} ${t['nom'] ?? 'Inconnu'}',
                            ),
                          ),
                        )
                        .toList(),
                onChanged: (v) => setState(() => _selectedTeacherId = v),
              ),
              const SizedBox(height: 24),
              _buildDropdown<int>(
                label: 'Cours *',
                icon: Icons.book,
                value: _selectedCourseId,
                items:
                    _courses
                        .map(
                          (c) => DropdownMenuItem<int>(
                            value: c['id'],
                            child: Text(c['libelle'] ?? 'Inconnu'),
                          ),
                        )
                        .toList(),
                onChanged: (v) => setState(() => _selectedCourseId = v),
              ),
              const SizedBox(height: 24),
              _buildDropdown<int>(
                label: 'Salle *',
                icon: Icons.room,
                value: _selectedRoomId,
                items:
                    _rooms
                        .map(
                          (r) => DropdownMenuItem<int>(
                            value: r['id'],
                            child: Text(r['nom'] ?? 'Inconnu'),
                          ),
                        )
                        .toList(),
                onChanged: (v) => setState(() => _selectedRoomId = v),
              ),
              const SizedBox(height: 24),
              _buildDropdown<int>(
                label: 'Période *',
                icon: Icons.calendar_month,
                value: _selectedPeriodeId,
                items:
                    _periodes
                        .map(
                          (p) => DropdownMenuItem<int>(
                            value: p['id'],
                            child: Text(p['annee_scolaire'] ?? 'Inconnu'),
                          ),
                        )
                        .toList(),
                onChanged: (v) => setState(() => _selectedPeriodeId = v),
              ),
            ]),

            const SizedBox(height: 16),

            // --- Planning ---
            _buildDropdownCard('Planning', [
              _buildDropdown<String>(
                label: 'Jour *',
                icon: Icons.calendar_today,
                value: _selectedDay,
                items:
                    _days
                        .map(
                          (d) => DropdownMenuItem<String>(
                            value: d,
                            child: Text(d),
                          ),
                        )
                        .toList(),
                onChanged: (v) => setState(() => _selectedDay = v),
              ),
              const SizedBox(height: 16),
              _buildTimeSelector(
                'Heure de début',
                _selectedStartTime,
                _selectStartTime,
              ),
              const SizedBox(height: 16),
              _buildTimeSelector(
                'Heure de fin',
                _selectedEndTime,
                _selectEndTime,
              ),
            ]),

            const SizedBox(height: 24),

            // --- Bouton ---
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitForm,
                icon:
                    _isSubmitting
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                        : const Icon(Icons.add),
                label: Text(
                  _isSubmitting ? 'Ajout en cours...' : 'Ajouter la séance',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4373FF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownCard(String title, List<Widget> children) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    ),
  );

  Widget _buildDropdown<T>({
    required String label,
    required IconData icon,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?) onChanged,
  }) => DropdownButtonFormField<T>(
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      prefixIcon: Icon(icon),
    ),
    value: value,
    items: items,
    onChanged: onChanged,
    validator: (v) => v == null ? 'Champ obligatoire' : null,
  );

  Widget _buildTimeSelector(
    String label,
    TimeOfDay? time,
    Function(BuildContext) onTap,
  ) => Card(
    color: Colors.blue[50],
    child: ListTile(
      leading: const Icon(Icons.access_time, color: Color(0xFF4373FF)),
      title: Text(
        time == null
            ? '$label (obligatoire)'
            : '$label : ${time.format(context)}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => onTap(context),
    ),
  );

  Widget _buildInfoCard() => Card(
    color: Colors.blue[50],
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(Icons.info, color: Color(0xFF4373FF)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Information',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4373FF),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Une séance est identifiée de manière unique par : enseignant, cours, salle, jour et heure de début.',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class ListHomeworkPage extends StatefulWidget {
  const ListHomeworkPage({super.key});

  @override
  State<ListHomeworkPage> createState() => _ListHomeworkPageState();
}

class _ListHomeworkPageState extends State<ListHomeworkPage> {
  List<Map<String, dynamic>> exams = [];
  List<Map<String, dynamic>> _cours = [];
  List<Map<String, dynamic>> _pourcentages = [];
  List<Map<String, dynamic>> _trimestres = [];
  List<Map<String, dynamic>> _salles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  Future<void> _loadExams() async {
    setState(() => _isLoading = true);
    try {
      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }

      final headers = AuthService.authHeaders;
      const duration = Duration(seconds: 30);

      // Charger les données nécessaires pour résoudre les ForeignKeys
      final List<Future> futures = [
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/devoirs/'),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/scolarite/cours/'),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/pourcentages/'),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/trimestres/'),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/administration/salles/'),
              headers: headers,
            )
            .timeout(duration),
      ];

      final responses = await Future.wait(futures);
      final devoirsResponse = responses[0];
      final coursResponse = responses[1];
      final pourcentagesResponse = responses[2];
      final trimestresResponse = responses[3];
      final sallesResponse = responses[4];

      if (coursResponse.statusCode == 200) {
        final data = jsonDecode(coursResponse.body);
        _cours = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }
      if (pourcentagesResponse.statusCode == 200) {
        final data = jsonDecode(pourcentagesResponse.body);
        _pourcentages = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }
      if (trimestresResponse.statusCode == 200) {
        final data = jsonDecode(trimestresResponse.body);
        _trimestres = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }
      if (sallesResponse.statusCode == 200) {
        final data = jsonDecode(sallesResponse.body);
        _salles = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }

      if (devoirsResponse.statusCode == 200) {
        final data = jsonDecode(devoirsResponse.body);
        final examsList = data is List ? data : data['results'] ?? [];
        setState(() {
          exams =
              List<Map<String, dynamic>>.from(examsList)
                  .map(
                    (e) => {
                      'id': e['id'], 
                      'titre': e['titre'] ?? 'Sans titre',
                      'type': e['type'] ?? 'Inconnu',
                      'date_devoir': e['date_devoir'] ?? '',
                      'note_max': e['note_max'] ?? 0,
                      'cours_id': e['cours'] ?? 0, // Stocker l'ID du cours
                      'pourcentage_id':
                          e['pourcentage'] ?? 0, // Stocker l'ID du pourcentage
                      'trimestre_id':
                          e['trimestre'] ?? 0, // Stocker l'ID du trimestre
                      'salle_id': e['salle'] ?? 0, // Stocker l'ID de la salle
                    },
                  )
                  .toList();
        });
      } else if (devoirsResponse.statusCode == 401) {
        bool refreshed = await AuthService.refreshAccesToken();
        if (refreshed) {
          // Réessayer la requête après rafraîchissement
          final retryResponse = await http
              .get(
                Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/devoirs/'),
                headers: AuthService.authHeaders,
              )
              .timeout(duration);
          if (retryResponse.statusCode == 200) {
            final data = jsonDecode(retryResponse.body);
            final examsList = data is List ? data : data['results'] ?? [];
            setState(() {
              exams =
                  List<Map<String, dynamic>>.from(examsList)
                      .map(
                        (e) => {
                          'titre': e['titre'] ?? 'Sans titre',
                          'type': e['type'] ?? 'Inconnu',
                          'date_devoir': e['date_devoir'] ?? '',
                          'note_max': e['note_max'] ?? 0,
                          'cours_id': e['cours'] ?? 0,
                          'pourcentage_id': e['pourcentage'] ?? 0,
                          'trimestre_id': e['trimestre'] ?? 0,
                          'salle_id': e['salle'] ?? 0,
                        },
                      )
                      .toList();
            });
          } else {
            _showError(
              'Erreur lors du chargement des devoirs (${retryResponse.statusCode})',
            );
          }
        } else {
          _showError('Session expirée. Veuillez vous reconnecter.');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const TemplateChefLogin()),
          );
        }
      } else {
        print('Error body: ${devoirsResponse.body}');
        _showError(
          'Erreur lors du chargement des devoirs (${devoirsResponse.statusCode})',
        );
      }
    } on TimeoutException catch (e) {
      print('TIMEOUT: $e');
      _showError('Délai d\'attente dépassé');
    } on SocketException catch (e) {
      print('SOCKET ERROR: $e');
      _showError('Erreur de connexion réseau');
    } catch (e) {
      print('ERROR: $e');
      _showError('Erreur réseau : $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getCoursName(int? id) {
    final cours = _cours.firstWhere(
      (c) => c['id'] == id,
      orElse: () => {'libelle': 'Inconnu'},
    );
    return cours['libelle'] ?? 'Inconnu';
  }

  String _getPourcentageName(int? id) {
    final pourcentage = _pourcentages.firstWhere(
      (p) => p['id'] == id,
      orElse: () => {'valeur': '', 'nom': 'Inconnu'},
    );
    return '${pourcentage['valeur'] ?? ''}% ';
  }

  String _getTrimestreName(int? id) {
    final trimestre = _trimestres.firstWhere(
      (t) => t['id'] == id,
      orElse: () => {'nom': 'Inconnu'},
    );
    return trimestre['nom'] ?? 'Inconnu';
  }

  String _getSalleName(int? id) {
    final salle = _salles.firstWhere(
      (s) => s['id'] == id,
      orElse: () => {'nom': 'Inconnu'},
    );
    return salle['nom'] ?? 'Inconnu';
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  void _editHomework(Map<String, dynamic> homework) {
    print('Devoir à modifier: ${homework}');

    // Rediriger vers la nouvelle page de modification avec Stack
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditHomeworkPage(homeworkToEdit: homework),
        
      ),
    ).then((_) => _loadExams()); // recharger après modification
  }

  void _deleteHomework(int homeworkId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Confirmer la suppression'),
            content: const Text(
              'Êtes-vous sûr de vouloir supprimer ce devoir ?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Annuler'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Supprimer',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/devoirs/$homeworkId/'),
        headers: AuthService.authHeaders,
      );
      if (response.statusCode == 204) {
        _showError('Devoir supprimé avec succès');
        _loadExams();
      } else {
        _showError(
          'Impossible de supprimer le devoir (${response.statusCode})',
        );
      }
    } catch (e) {
      _showError('Erreur réseau: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Liste des devoirs programmés',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (exams.isEmpty) const Center(child: Text('Aucun devoir trouvé')),
          ...exams.map<Widget>(
            (exam) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color.fromARGB(255, 67, 115, 255),
                  child: Icon(Icons.assignment, color: Colors.white),
                ),
                title: Text('${exam['titre']} (${exam['type']})'),
                subtitle: Text(
                  'Cours: ${_getCoursName(exam['cours_id'])}\n'
                  'Pourcentage: ${_getPourcentageName(exam['pourcentage_id'])}\n'
                  'Trimestre: ${_getTrimestreName(exam['trimestre_id'])}\n'
                  'Salle: ${_getSalleName(exam['salle_id'])}\n'
                  'Date: ${exam['date_devoir']}',
                ),
                trailing: SizedBox(
                  width: 96,
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.green),
                        onPressed: () => _editHomework(exam),
                        tooltip: 'Modifier',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteHomework(exam['id']),
                        tooltip: 'Supprimer',
                      ),
                    ],
                  ),
                ),
                isThreeLine:
                    true, // Pour afficher plusieurs lignes dans le subtitle
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ViewSessionsPage extends StatefulWidget {
  const ViewSessionsPage({super.key});

  @override
  State<ViewSessionsPage> createState() => _ViewSessionsPageState();
}

class _ViewSessionsPageState extends State<ViewSessionsPage> {
  List<Map<String, dynamic>> _sessions = [];
  List<Map<String, dynamic>> _filteredSessions = [];
  List<Map<String, dynamic>> _teachers = [];
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _rooms = [];
  String? _selectedDay;
  bool _isLoading = true;

  final List<String> _daysOfWeek = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final headers = AuthService.authHeaders;
      const duration = Duration(seconds: 30);

      final responses = await Future.wait([
        http
            .get(
              Uri.parse(
                '${ApiConfig.baseUrl}/api/utilisateurs/profilEnseignant/',
              ),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/scolarite/cours/'),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/administration/salles/'),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/seances/'),
              headers: headers,
            )
            .timeout(duration),
      ]);

      final teachersResponse = responses[0];
      final coursesResponse = responses[1];
      final roomsResponse = responses[2];
      final sessionsResponse = responses[3];

      if (teachersResponse.statusCode == 200) {
        final data = jsonDecode(teachersResponse.body);
        _teachers = List<Map<String, dynamic>>.from(
          data is List ? data : data['enseignants'] ?? [],
        );
      }

      if (coursesResponse.statusCode == 200) {
        final data = jsonDecode(coursesResponse.body);
        _courses = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }

      if (roomsResponse.statusCode == 200) {
        final data = jsonDecode(roomsResponse.body);
        _rooms = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }

      if (sessionsResponse.statusCode == 200) {
        final data = jsonDecode(sessionsResponse.body);
        _sessions = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
        _filteredSessions = List.from(_sessions);
      } else {
        _showError(
          'Erreur chargement des séances (${sessionsResponse.statusCode})',
        );
      }
    } catch (e) {
      _showError('Erreur réseau: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  String _getTeacherName(int? id) {
    final teacher = _teachers.firstWhere(
      (t) => t['profil_id'] == id,
      orElse: () => {'nom': 'Inconnu', 'prenom': ''},
    );
    return '${teacher['prenom']} ${teacher['nom']}'.trim();
  }

  String _getCourseName(int? id) {
    final course = _courses.firstWhere(
      (c) => c['id'] == id,
      orElse: () => {'libelle': 'Inconnu'},
    );
    return course['libelle'] ?? 'Inconnu';
  }

  String _getRoomName(int? id) {
    final room = _rooms.firstWhere(
      (r) => r['id'] == id,
      orElse: () => {'nom': 'Inconnu'},
    );
    return room['nom'] ?? 'Inconnu';
  }

  void _pickDay() async {
    final String? picked = await showDialog<String>(
      context: context,
      builder:
          (context) => SimpleDialog(
            title: const Text('Sélectionner un jour'),
            children:
                _daysOfWeek
                    .map(
                      (day) => SimpleDialogOption(
                        onPressed: () => Navigator.pop(context, day),
                        child: Text(day),
                      ),
                    )
                    .toList(),
          ),
    );
    if (picked != null) {
      setState(() {
        _selectedDay = picked;
        _filteredSessions =
            _sessions.where((s) => s['jours'] == picked).toList();
      });
    }
  }

  void _clearFilter() {
    setState(() {
      _selectedDay = null;
      _filteredSessions = List.from(_sessions);
    });
  }

  void _deleteSession(int sessionId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Confirmer la suppression'),
            content: const Text(
              'Êtes-vous sûr de vouloir supprimer cette séance ?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Annuler'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Supprimer',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/seances/$sessionId/'),
        headers: AuthService.authHeaders,
      );
      if (response.statusCode == 204) {
        _showError('Séance supprimée avec succès');
        _loadData();
      } else {
        _showError(
          'Impossible de supprimer la séance (${response.statusCode})',
        );
      }
    } catch (e) {
      _showError('Erreur réseau: $e');
    }
  }

  void _editSession(Map<String, dynamic> session) {
    // Rediriger vers la nouvelle page de modification avec Stack
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditSessionPage(sessionToEdit: session),
      ),
    ).then((_) => _loadData()); // recharger après modification
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Liste des séances',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.filter_alt),
                    onPressed: _pickDay,
                  ),
                  if (_selectedDay != null)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: _clearFilter,
                    ),
                ],
              ),
            ],
          ),
          if (_selectedDay != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Chip(
                label: Text('Filtre: $_selectedDay'),
                onDeleted: _clearFilter,
              ),
            ),
          const SizedBox(height: 16),
          if (_filteredSessions.isEmpty)
            const Center(child: Text('Aucune séance trouvée')),
          ..._filteredSessions.map(
            (session) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF4373FF),
                  child: Icon(Icons.event, color: Colors.white),
                ),
                title: Text(
                  '${_getCourseName(session['cours'])} - ${_getTeacherName(session['enseignant'])}',
                ),
                subtitle: Text(
                  '${session['jours']} à ${session['heure_debut']} \nSalle: ${_getRoomName(session['salle'])}',
                ),
                isThreeLine: true,
                trailing: SizedBox(
                  width: 96,
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.green),
                        onPressed: () => _editSession(session),
                        tooltip: 'Modifier',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteSession(session['id']),
                        tooltip: 'Supprimer',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Nouvelle classe pour modifier une séance avec Stack
class EditSessionPage extends StatefulWidget {
  final Map<String, dynamic> sessionToEdit;

  const EditSessionPage({Key? key, required this.sessionToEdit})
    : super(key: key);

  @override
  State<EditSessionPage> createState() => _EditSessionPageState();
}

class _EditSessionPageState extends State<EditSessionPage> {
  final _formKey = GlobalKey<FormState>();

  int? _selectedTeacherId;
  int? _selectedCourseId;
  int? _selectedRoomId;
  int? _selectedPeriodeId;
  DateTime? _selectedDate;
  String? _selectedDay;
  TimeOfDay? _selectedStartTime;
  TimeOfDay? _selectedEndTime;

  List<Map<String, dynamic>> _teachers = [];
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _rooms = [];
  List<Map<String, dynamic>> _periodes = [];

  final List<String> _days = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ];

  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    _populateForm();
  }

  void _populateForm() {
    // Pré-remplir les champs avec les données de la séance à modifier
    setState(() {
      _selectedTeacherId = widget.sessionToEdit['enseignant'];
      _selectedCourseId = widget.sessionToEdit['cours'];
      _selectedRoomId = widget.sessionToEdit['salle'];
      _selectedPeriodeId = widget.sessionToEdit['periode'];
      _selectedDay = widget.sessionToEdit['jours'];

      // Convertir les heures de début et fin
      if (widget.sessionToEdit['heure_debut'] != null) {
        final startTimeStr = widget.sessionToEdit['heure_debut'].toString();
        final startParts = startTimeStr.split(':');
        if (startParts.length >= 2) {
          _selectedStartTime = TimeOfDay(
            hour: int.parse(startParts[0]),
            minute: int.parse(startParts[1]),
          );
        }
      }

      if (widget.sessionToEdit['heure_fin'] != null) {
        final endTimeStr = widget.sessionToEdit['heure_fin'].toString();
        final endParts = endTimeStr.split(':');
        if (endParts.length >= 2) {
          _selectedEndTime = TimeOfDay(
            hour: int.parse(endParts[0]),
            minute: int.parse(endParts[1]),
          );
        }
      }
    });
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }

      final headers = AuthService.authHeaders;
      const duration = Duration(seconds: 30);

      final responses = await Future.wait([
        http
            .get(
              Uri.parse(
                '${ApiConfig.baseUrl}/api/utilisateurs/profilEnseignant/',
              ),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/scolarite/cours/'),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/administration/salles/'),
              headers: headers,
            )
            .timeout(duration),
        http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/api/administration/periodes/'),
              headers: headers,
            )
            .timeout(duration),
      ]);

      final teachersResponse = responses[0];
      final coursesResponse = responses[1];
      final roomsResponse = responses[2];
      final periodesResponse = responses[3];

      if (teachersResponse.statusCode == 200) {
        final data = jsonDecode(teachersResponse.body);
        _teachers = List<Map<String, dynamic>>.from(
          data is List ? data : data['enseignants'] ?? [],
        );
      }

      if (coursesResponse.statusCode == 200) {
        final data = jsonDecode(coursesResponse.body);
        _courses = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }

      if (roomsResponse.statusCode == 200) {
        final data = jsonDecode(roomsResponse.body);
        _rooms = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }

      if (periodesResponse.statusCode == 200) {
        final data = jsonDecode(periodesResponse.body);
        _periodes = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? [],
        );
      }
    } on TimeoutException {
      _showError('Délai d\'attente dépassé');
    } on SocketException {
      _showError('Erreur de connexion réseau');
    } catch (e) {
      _showError('Erreur de chargement des données : $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  Future<void> _selectStartTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => _selectedStartTime = picked);
    }
  }

  Future<void> _selectEndTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => _selectedEndTime = picked);
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedStartTime == null || _selectedEndTime == null) {
      _showError('Veuillez sélectionner les heures de début et de fin');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }

      final requestData = {
        'enseignant': _selectedTeacherId,
        'cours': _selectedCourseId,
        'salle': _selectedRoomId,
        'periode': _selectedPeriodeId,
        'jours': _selectedDay,
        'heure_debut':
            '${_selectedStartTime!.hour.toString().padLeft(2, '0')}:${_selectedStartTime!.minute.toString().padLeft(2, '0')}:00',
        'heure_fin':
            '${_selectedEndTime!.hour.toString().padLeft(2, '0')}:${_selectedEndTime!.minute.toString().padLeft(2, '0')}:00',
      };

      if (_selectedDate != null) {
        requestData['date'] =
            '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';
      }

      // Utiliser PUT pour la modification
      final sessionId = widget.sessionToEdit['id'];
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/pedagogie/seances/$sessionId/'),
        headers: AuthService.authHeaders,
        body: jsonEncode(requestData),
      );

      if (response.statusCode == 200) {
        _showSuccess('Séance modifiée avec succès');
        Navigator.pop(context, true); // Retourner avec succès
      } else {
        _handleErrorResponse(response);
      }
    } on TimeoutException {
      _showError('Délai d\'attente dépassé');
    } on SocketException {
      _showError('Erreur de connexion réseau');
    } catch (e) {
      _showError('Erreur : $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _handleErrorResponse(http.Response response) {
    String message = 'Erreur lors de la modification de la séance';
    try {
      final data = jsonDecode(response.body);
      if (response.statusCode == 400 && data is Map) {
        if (data.containsKey('non_field_errors')) {
          message = 'Conflit : Une séance avec ces paramètres existe déjà.';
        } else {
          message = data.entries
              .map(
                (e) =>
                    '${e.key}: ${e.value is List ? e.value.join(", ") : e.value}',
              )
              .join('\n');
        }
      } else if (data['detail'] != null) {
        message = data['detail'];
      }
    } catch (_) {}
    _showError(message);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Chargement des données...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier la séance'),
        backgroundColor: const Color(0xFF4A90E2),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const Text(
                    'Modifier la séance',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),

                  // Participants et Lieu
                  _buildDropdownCard('Participants et Lieu', [
                    _buildDropdown<int>(
                      label: 'Enseignant *',
                      icon: Icons.person,
                      value: _selectedTeacherId,
                      items:
                          _teachers
                              .map(
                                (t) => DropdownMenuItem<int>(
                                  value: t['profil_id'],
                                  child: Text(
                                    '${t['prenom'] ?? ''} ${t['nom'] ?? 'Inconnu'}',
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => setState(() => _selectedTeacherId = v),
                    ),
                    const SizedBox(height: 24),
                    _buildDropdown<int>(
                      label: 'Cours *',
                      icon: Icons.book,
                      value: _selectedCourseId,
                      items:
                          _courses
                              .map(
                                (c) => DropdownMenuItem<int>(
                                  value: c['id'],
                                  child: Text(c['libelle'] ?? 'Inconnu'),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => setState(() => _selectedCourseId = v),
                    ),
                    const SizedBox(height: 24),
                    _buildDropdown<int>(
                      label: 'Salle *',
                      icon: Icons.room,
                      value: _selectedRoomId,
                      items:
                          _rooms
                              .map(
                                (r) => DropdownMenuItem<int>(
                                  value: r['id'],
                                  child: Text(r['nom'] ?? 'Inconnu'),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => setState(() => _selectedRoomId = v),
                    ),
                    const SizedBox(height: 24),
                    _buildDropdown<int>(
                      label: 'Période *',
                      icon: Icons.calendar_month,
                      value: _selectedPeriodeId,
                      items:
                          _periodes
                              .map(
                                (p) => DropdownMenuItem<int>(
                                  value: p['id'],
                                  child: Text(p['annee_scolaire'] ?? 'Inconnu'),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => setState(() => _selectedPeriodeId = v),
                    ),
                  ]),

                  const SizedBox(height: 16),

                  // Planning
                  _buildDropdownCard('Planning', [
                    _buildDropdown<String>(
                      label: 'Jour *',
                      icon: Icons.calendar_today,
                      value: _selectedDay,
                      items:
                          _days
                              .map(
                                (d) => DropdownMenuItem<String>(
                                  value: d,
                                  child: Text(d),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => setState(() => _selectedDay = v),
                    ),
                    const SizedBox(height: 16),
                    _buildTimeSelector(
                      'Heure de début',
                      _selectedStartTime,
                      _selectStartTime,
                    ),
                    const SizedBox(height: 16),
                    _buildTimeSelector(
                      'Heure de fin',
                      _selectedEndTime,
                      _selectEndTime,
                    ),
                  ]),

                  const SizedBox(height: 24),

                  // Bouton de modification
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _submitForm,
                      icon:
                          _isSubmitting
                              ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                              : const Icon(Icons.save),
                      label: Text(
                        _isSubmitting
                            ? 'Modification en cours...'
                            : 'Modifier la séance',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4A90E2),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildInfoCard(),
                ],
              ),
            ),
          ),

          // Indicateur de chargement en overlay
          if (_isSubmitting)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Modification en cours...'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDropdownCard(String title, List<Widget> children) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    ),
  );

  Widget _buildDropdown<T>({
    required String label,
    required IconData icon,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?) onChanged,
  }) => DropdownButtonFormField<T>(
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      prefixIcon: Icon(icon),
    ),
    value: value,
    items: items,
    onChanged: onChanged,
    validator: (v) => v == null ? 'Champ obligatoire' : null,
  );

  Widget _buildTimeSelector(
    String label,
    TimeOfDay? time,
    Function(BuildContext) onTap,
  ) => Card(
    color: Colors.blue[50],
    child: ListTile(
      leading: const Icon(Icons.access_time, color: Color(0xFF4373FF)),
      title: Text(
        time == null
            ? '$label (obligatoire)'
            : '$label : ${time.format(context)}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => onTap(context),
    ),
  );

  Widget _buildInfoCard() => Card(
    color: Colors.blue[50],
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(Icons.info, color: Color(0xFF4373FF)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Information',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4373FF),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Une séance est identifiée de manière unique par : enseignant, cours, salle, jour et heure de début.',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}