import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';




import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';


class ClassDetailScreen extends StatefulWidget {
  final Map<String, dynamic> classData;

  const ClassDetailScreen({
    super.key,
    required this.classData,
  });

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  int _selectedIndex = 0;
  late Map<String, dynamic> classData;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    classData = widget.classData; 
    // Initialize pages with the provided classData, but fetch a fresh class detail
    // from the backend and update pages when available so the home tab shows real stats.
    _pages = [
      ClassHomePage(classData: widget.classData, onSelectTab: (i) => setState(() => _selectedIndex = i)),
      StudentListPage(classData: widget.classData),
      AbsenceReportPage(classData: widget.classData),
      GradesEntryPage(classData: widget.classData),
    ];
    _fetchAndMergeClassDetail();
  }

  Future<void> _fetchAndMergeClassDetail() async {
    try {
      final id = widget.classData['id'];
      if (id == null) return;
  final headers = AuthService.authHeaders;
  final String baseUrl = '${ApiConfig.baseUrl}';
  final resp = await http.get(Uri.parse('$baseUrl/api/administration/salles/$id/'), headers: headers);
  

    print("📡 Statut réponse: ${resp.statusCode}");
    print("📦 Contenu: ${resp.body}");


      if (resp.statusCode == 200) {
        final detail = jsonDecode(resp.body);
        if (detail is Map<String, dynamic>) {
          // Replace classData in pages with merged detail
          final merged = {...widget.classData, ...detail};
          setState(() {
            classData = {...classData, ...detail};

              print("📡 MERGE: ${merged}");
              print("📦 CLASSDATA: ${classData}");

            _pages = [
              ClassHomePage(classData: merged, onSelectTab: (i) => setState(() => _selectedIndex = i)),
              StudentListPage(classData: merged),
              AbsenceReportPage(classData: merged),
              GradesEntryPage(classData: merged),
            ];
          });
        }
      }
      else if (resp.statusCode == 401) {
      print("⚠️ Token expiré ou invalide. Tentative de rafraîchissement...");
      bool refreshed = await AuthService.refreshAccesToken();
      if (refreshed) {
        print("✅ Token rafraîchi avec succès. Nouvelle tentative...");
        _fetchAndMergeClassDetail(); // réessaie automatiquement
      } else {
        print("❌ Échec du rafraîchissement du token.");
      }
    }
    } catch (e) {
      // ignore
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
          appBar: AppBar(
          automaticallyImplyLeading: false, // empêche Flutter d’ajouter un bouton par défaut

          // ☰ Menu à gauche
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () {
                Scaffold.of(context).openDrawer(); // ouvre le Drawer
              },
            ),
          ),

          title: Text(
            '${classData['niveau'] ?? classData['name'] ?? ''} '
          ),
          backgroundColor: Color.fromARGB(255, 67, 115, 255),

          // ← Bouton retour à droite
          actions: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.pop(context); // Retour à la page précédente
              },
            ),
          ],
        ),

      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                color: Color.fromARGB(255, 67, 115, 255),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.class_,
                      size: 40,
                      color: Color.fromARGB(255, 67, 115, 255),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.classData['niveau'] ?? widget.classData['name'] ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    widget.classData['matiere'] ?? widget.classData['subject'] ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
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
                setState(() {
                  _selectedIndex = 0;
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Liste des élèves'),
              selected: _selectedIndex == 1,
              onTap: () {
                setState(() {
                  _selectedIndex = 1;
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.event_busy),
              title: const Text('Signaler absences'),
              selected: _selectedIndex == 2,
              onTap: () {
                setState(() {
                  _selectedIndex = 2;
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.grade),
              title: const Text('Saisir les notes'),
              selected: _selectedIndex == 3,
              onTap: () {
                setState(() {
                  _selectedIndex = 3;
                });
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
      body: _pages[_selectedIndex],
    );
  }
}

class ClassHomePage extends StatelessWidget {
  final Map<String, dynamic> classData;
  final void Function(int index) onSelectTab;

  const ClassHomePage({super.key, required this.classData, required this.onSelectTab});

  @override
  Widget build(BuildContext context) {
    // Compute runtime stats from provided classData. Prefer backend-provided lists/counts.
    final elevesList = (classData['eleve'] is List) ? List<Map<String, dynamic>>.from(classData['eleve']) : null;
    final totalStudents = elevesList?.length ?? classData['eleves_count'] ?? classData['nombreEleves'] ?? classData['students_count'] ?? 0;
    final Map<String, dynamic> classStats = {
      'totalStudents': totalStudents,
      'averageGrade': classData['average'] ?? classData['moyenne'] ?? 0,
      'lastEvaluation': classData['last_evaluation'] ?? classData['lastEvaluation'] ?? '',
      'nextEvaluation': classData['next_evaluation'] ?? classData['nextEvaluation'] ?? '',
      'absenceRate': classData['absence_rate'] ?? classData['absenceRate'] ?? '',
      'recentActivities': classData['recentActivities'] ?? classData['activities'] ?? [],
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Statistiques rapides
          Row(
            children: [
              _buildStatCard(
                'Élèves',
                classStats['totalStudents'].toString(),
                Icons.people,
                Color.fromARGB(255, 67, 115, 255),
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                'Moyenne',
                '${classStats['averageGrade']}/20',
                Icons.analytics,
                Colors.green,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                'Absences',
                classStats['absenceRate'],
                Icons.event_busy,
                Colors.orange,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Prochaines évaluations
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Évaluations',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Dernière évaluation',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              classStats['lastEvaluation'],
                              style: const TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey[300],
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Prochaine évaluation',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                classStats['nextEvaluation'],
                                style: const TextStyle(fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Activités récentes
          const Text(
            'Activités récentes',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...classStats['recentActivities'].map<Widget>((activity) {
            IconData icon;
            Color color;
            switch (activity['type']) {
              case 'Note':
                icon = Icons.grade;
                color = Color.fromARGB(255, 67, 115, 255);
                break;
              case 'Absence':
                icon = Icons.event_busy;
                color = Colors.red;
                break;
              case 'Evaluation':
                icon = Icons.event_note;
                color = Colors.green;
                break;
              default:
                icon = Icons.info;
                color = Colors.grey;
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: color.withOpacity(0.2),
                  child: Icon(icon, color: color),
                ),
                title: Text(activity['description']),
                subtitle: Text(activity['date']),
              ),
            );
          }).toList(),

          const SizedBox(height: 16),
          // Boutons d'action rapide
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => onSelectTab(3),
                  icon: const Icon(Icons.add_chart),
                  label: const Text('Saisir des notes'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: Color.fromARGB(255, 67, 115, 255),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => onSelectTab(2),
                  icon: const Icon(Icons.person_off),
                  label: const Text('Signaler absence'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: Colors.orange,
                  ),
                ),
              ),
            ],
          ),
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
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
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

class StudentListPage extends StatefulWidget {
  final Map<String, dynamic> classData;

  const StudentListPage({super.key, required this.classData});

  @override
  State<StudentListPage> createState() => _StudentListPageState();
}

class _StudentListPageState extends State<StudentListPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _students = [];
  final String baseUrl = '${ApiConfig.baseUrl}';

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    setState(() => _isLoading = true);
    try {
      final classData = widget.classData;

      if (classData != null && classData['eleve'] != null) {
        List<dynamic> students = classData['eleve'];
        List<dynamic> matricules = classData['matricules'];
        List<dynamic> inscription = classData['inscription']; 
        print("INSCRIPTION:${classData['inscription']}");// Liste des matricules
 // Liste des matricules

        _students = students.asMap().map((index, student) {
          return MapEntry(index, {
            'id': student['id'],
            'nom': student['nom'],
            'prenom': student['prenom'],
            'matricule': matricules.length > index ? matricules[index] : '',
            'inscription':inscription.length > index ? inscription[index]: '', // Matricule correspondant à l'élève
          });
        }).values.toList(); // Convertir en liste
      }
    } catch (e) {
      print('Erreur: $e');
      _students = [];
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Liste des Élèves',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 67, 115, 255), // Couleur du texte
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: _students.length,
                      itemBuilder: (context, index) {
                        final student = _students[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            title: Text(
                              '${student['nom']} ${student['prenom']}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color.fromARGB(255, 10, 10, 10), // Couleur du texte
                              ),
                            ),
                            subtitle: Text(
                              'Matricule: ${student['matricule']}', // Afficher le matricule
                              style: const TextStyle(fontSize: 16),
                            ),
                            trailing: ElevatedButton(
                              onPressed: () {
                                // Action à définir pour chaque élève
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color.fromARGB(255, 67, 115, 255),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text('Détails'),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
  
class AbsenceReportPage extends StatefulWidget {
  final Map<String, dynamic> classData;

  const AbsenceReportPage({super.key, required this.classData});

  @override
  State<AbsenceReportPage> createState() => _AbsenceReportPageState();
}

class _AbsenceReportPageState extends State<AbsenceReportPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _students = [];
  DateTime _selectedDate = DateTime.now();
  final String baseUrl = '${ApiConfig.baseUrl}';
  List<Map<String, dynamic>> _seances = [];
  int? _selectedSeanceId;

  @override
  void initState() {
    super.initState();
    _loadStudents();
    _fetchSeances();
  }

  Future<void> _loadStudents() async {
  setState(() => _isLoading = true);

  try {
    final classData = widget.classData;

    // Vérifie que la clé 'eleve' existe dans classData
    if (classData['eleve'] != null && classData['inscription'] != null) {
      // Récupération des différentes listes
      List<dynamic> students = classData['eleve'];
      List<dynamic> inscriptions = classData['inscription']; // IDs séparés
      List<dynamic> matricules = classData['matricules'] ?? [];

      // Vérification : tailles correspondantes
      if (inscriptions.length != students.length) {
        print('⚠️ Attention : nombre d\'inscriptions différent du nombre d\'élèves.');
      }

      // Construction de la liste finale
      _students = students.asMap().entries.map((entry) {
        int index = entry.key;
        var student = entry.value;

        // Récupération de l'ID d'inscription correspondant
        int? inscriptionId;
        if (index < inscriptions.length) {
          var value = inscriptions[index];
          if (value is int) {
            inscriptionId = value;
          } else if (value is String) {
            inscriptionId = int.tryParse(value);
          }
        }

        // Récupération du matricule
        String matricule = (index < matricules.length)
            ? matricules[index].toString()
            : '';

        print("Élève ${student['nom'] ?? ''}: inscription = $inscriptionId");

        return {
          'nom': student['nom'] ?? '',
          'prenom': student['prenom'] ?? '',
          'matricule': matricule,
          'inscription': inscriptionId,
          'isAbsent': false,
          'justification': '',
        };
      }).toList();

      print("✅ Total d'élèves chargés: ${_students.length}");
    } else {
      print("⚠️ classData ne contient pas 'eleve' ou 'inscription'");
      _students = [];
    }
  } catch (e) {
    print('❌ Erreur lors du chargement des élèves: $e');
    _students = [];
  } finally {
    setState(() => _isLoading = false);
  }
}
  Future<void> _fetchSeances() async {
    final classId = widget.classData['id'];
    try {
      final headers = AuthService.authHeaders;
      final uri = Uri.parse('$baseUrl/api/pedagogie/seances/?classe=${classId.toString()}');
      final resp = await http.get(uri, headers: headers);
      print("Séances récupérées: ${resp.body}");
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final list = List<Map<String, dynamic>>.from(data is List ? data : data['results'] ?? []);
        setState(() {
          _seances = list;
        });
      }
    } catch (e) {
      print("Erreur lors de la récupération des séances: $e");
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _showJustificationDialog(int index) {
    final controller = TextEditingController(text: _students[index]['justification']);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter une justification'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Entrez la justification',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _students[index]['justification'] = controller.text;
              });
              Navigator.pop(context);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitAbsences() async {
    final headers = AuthService.authHeaders;
    final classId = widget.classData['id'];

    if (_selectedSeanceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner une séance'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final absences = _students.where((s) => s['isAbsent'] == true).map((s) {
      return {
        'inscription': s['inscription'],
        'class_id': classId,
        'date': _selectedDate.toIso8601String().split('T').first,
        'justification': s['justification'] ?? '',
      };
    }).toList();

    if (absences.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucune absence à enregistrer'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final postHeaders = {
        ...headers,
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
        'User-Agent': 'Flutter-App',
      };

      bool anySuccess = false;
      List<String> errors = [];
      
      for (final s in absences) {
        // Vérifier que inscription n'est pas null
        final inscriptionValue = s['inscription'];
        if (inscriptionValue == null) {
          print("Inscription null pour un élève");
          errors.add("Inscription manquante pour un élève");
          continue;
        }

        // Convertir en int si nécessaire
        final inscriptionId = inscriptionValue is int 
            ? inscriptionValue 
            : int.tryParse(inscriptionValue.toString());
            
        if (inscriptionId == null) {
          print("Impossible de convertir l'inscription en ID: $inscriptionValue");
          errors.add("ID d'inscription invalide");
          continue;
        }

        final body = jsonEncode({
          'inscription': inscriptionId,
          'seance': _selectedSeanceId,
          'motif': s['justification'] ?? '',
          'justifier': false,
        });

        print("Envoi de l'absence: $body");

        final resp = await http.post(
          Uri.parse('$baseUrl/api/pedagogie/absences/'),
          headers: postHeaders,
          body: body,
        );
        
        if (resp.statusCode == 201 || resp.statusCode == 200) {
          anySuccess = true;
        } else {
          print("Erreur pour l'inscription $inscriptionId: ${resp.statusCode} - ${resp.body}");
          errors.add("Erreur pour inscription $inscriptionId");
        }
      }

      if (anySuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errors.isEmpty 
                ? 'Absences enregistrées avec succès' 
                : 'Absences enregistrées avec quelques erreurs'),
            backgroundColor: errors.isEmpty ? Colors.green : Colors.orange,
          ),
        );
        // Réinitialiser les sélections
        setState(() {
          for (var student in _students) {
            student['isAbsent'] = false;
            student['justification'] = '';
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errors.isEmpty 
                ? 'Aucune absence enregistrée.' 
                : 'Erreurs: ${errors.join(", ")}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      print("Exception lors de l'enregistrement: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur de connexion: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  'Signaler les absences',
                  style: TextStyle(
                    fontSize: MediaQuery.of(context).size.width < 600 ? 14 : 20,
                    fontWeight: FontWeight.bold,
                    color: const Color.fromARGB(255, 67, 115, 255),
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _selectDate(context),
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // 🔧 CORRECTION ICI : Utiliser cours_libelle au lieu de cours['libelle']
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButton<int>(
              hint: Text(
                "Sélectionnez une séance",
                style: TextStyle(
                  fontSize: MediaQuery.of(context).size.width < 600 ? 12 : 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              value: _selectedSeanceId,
              isExpanded: true,
              underline: const SizedBox(), // Enlever la ligne du dropdown
              onChanged: (int? newValue) {
                setState(() {
                  _selectedSeanceId = newValue;
                });
              },
              items: _seances.map<DropdownMenuItem<int>>((Map<String, dynamic> seance) {
                // 🔧 CORRECTION : Utiliser les champs directs comme cours_libelle
                final coursLibelle = seance['cours_libelle'] ?? 'Cours inconnu';
                final heureDebut = seance['heure_debut'] ?? '';
                final heureFin = seance['heure_fin'] ?? '';
                final jour = seance['jours'] ?? '';
                
                return DropdownMenuItem<int>(
                  value: seance['id'],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        coursLibelle,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '$jour: $heureDebut - $heureFin',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Afficher la séance sélectionnée
          if (_selectedSeanceId != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Séance sélectionnée: ${_seances.firstWhere((s) => s['id'] == _selectedSeanceId)['cours_libelle']}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          
          const SizedBox(height: 16),
          
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _students.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'Aucun élève trouvé',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _students.length,
                        itemBuilder: (context, index) {
                          final student = _students[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            elevation: student['isAbsent'] == true ? 4 : 1,
                            color: student['isAbsent'] == true 
                                ? Colors.red.shade50 
                                : null,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: student['isAbsent'] == true
                                    ? Colors.red
                                    : Colors.blue,
                                child: Text(
                                  student['nom']?.toString().substring(0, 1).toUpperCase() ?? '',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              title: Text(
                                '${student['nom']} ${student['prenom']}',
                                style: TextStyle(
                                  fontWeight: student['isAbsent'] == true
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Matricule: ${student['matricule'] ?? ''}'),
                                  if ((student['justification'] ?? '').isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        'Justification: ${student['justification']}',
                                        style: const TextStyle(
                                          fontStyle: FontStyle.italic,
                                          color: Colors.blue,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      Icons.note_add,
                                      color: (student['justification'] ?? '').isNotEmpty
                                          ? Colors.blue
                                          : Colors.grey,
                                    ),
                                    onPressed: () => _showJustificationDialog(index),
                                    tooltip: 'Ajouter une justification',
                                  ),
                                  Switch(
                                    value: student['isAbsent'] == true,
                                    activeColor: Colors.red,
                                    onChanged: (bool value) {
                                      setState(() {
                                        student['isAbsent'] = value;
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          
          const SizedBox(height: 16),
          
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _submitAbsences,
              icon: const Icon(Icons.save),
              label: const Text(
                'Enregistrer les absences',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: const Color(0xFF4A90E2),
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}





















class GradesEntryPage extends StatefulWidget {
  final Map<String, dynamic> classData;

  const GradesEntryPage({super.key, required this.classData});

  @override
  State<GradesEntryPage> createState() => _GradesEntryPageState();
}

class _GradesEntryPageState extends State<GradesEntryPage> {
  final String baseUrl = '${ApiConfig.baseUrl}';
  
  bool _isLoading = true;
  bool _isLoadingNotes = false;
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _devoirs = [];
  List<Map<String, dynamic>> _notesExistantes = [];
  int? _selectedDevoirId;
  double _noteMax = 20.0;
  String _selectedDevoirTitre = '';
  
  // Controllers pour les notes
  Map<int, TextEditingController> _noteControllers = {};

  // Toggle entre saisie et consultation
  bool _isConsultMode = false;

  @override
  void initState() {
    super.initState();
    _loadStudents();
    _loadDevoirs();
  }

  @override
  void dispose() {
    for (var controller in _noteControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadStudents() async {
    setState(() => _isLoading = true);
    try {
      final classData = widget.classData;

      if (classData['eleve'] != null) {
        List<dynamic> students = classData['eleve'];
        List<dynamic> matricules = classData['matricules'] ?? [];
        List<dynamic> inscriptions = classData['inscription'] ?? [];

        _students = students.asMap().map((index, student) {
          int? inscriptionId;

          if (inscriptions.length > index) {
            var inscriptionValue = inscriptions[index];
            if (inscriptionValue is int) {
              inscriptionId = inscriptionValue;
            } else if (inscriptionValue is String) {
              inscriptionId = int.tryParse(inscriptionValue);
            }
          }

          return MapEntry(index, {
            'inscription': inscriptionId,
            'nom': student['nom'] ?? '',
            'prenom': student['prenom'] ?? '',
            'matricule': matricules.length > index ? matricules[index] : '',
            'note': null,
            'remarque': '',
          });
        }).values.toList();

        _noteControllers.clear();
        for (int i = 0; i < _students.length; i++) {
          _noteControllers[i] = TextEditingController();
        }

        print("✅ Total d'élèves chargés: ${_students.length}");
      } else {
        _students = [];
      }
    } catch (e) {
      print('❌ Erreur lors du chargement des élèves: $e');
      _students = [];
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadDevoirs() async {
    final salleId = widget.classData['id'];
    try {
      final headers = AuthService.authHeaders;
      final uri = Uri.parse('$baseUrl/api/pedagogie/devoirs/?salle=$salleId');
      final resp = await http.get(uri, headers: headers);
      
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final list = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? []
        );
        setState(() {
          _devoirs = list;
        });
      }
    } catch (e) {
      print("Erreur lors de la récupération des devoirs: $e");
      _showError("Erreur lors du chargement des devoirs");
    }
  }

  Future<void> _loadNotesForDevoir(int devoirId) async {
    setState(() => _isLoadingNotes = true);
    try {
      final headers = AuthService.authHeaders;
      final uri = Uri.parse('$baseUrl/api/pedagogie/notes/?devoir=$devoirId');
      final resp = await http.get(uri, headers: headers);
      
      print("Notes récupérées: ${resp.body}");
      
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final list = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? []
        );
        
        setState(() {
          _notesExistantes = list;
          
          // Mettre à jour les notes dans la liste des étudiants
          for (var student in _students) {
            final inscriptionId = student['inscription'];
            final noteData = list.firstWhere(
              (n) => n['inscription'] == inscriptionId,
              orElse: () => {},
            );
            
            if (noteData.isNotEmpty) {
              student['note'] = noteData['valeur'];
              student['remarque'] = noteData['remarque'] ?? '';
            } else {
              student['note'] = null;
              student['remarque'] = '';
            }
          }
        });
      }
    } catch (e) {
      print("Erreur lors de la récupération des notes: $e");
      _showError("Erreur lors du chargement des notes");
    } finally {
      setState(() => _isLoadingNotes = false);
    }
  }

  void _showAppreciationDialog(int index) {
    final controller = TextEditingController(
      text: _students[index]['remarque'] ?? ''
    );
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter une remarque'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Entrez une remarque (optionnelle)',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _students[index]['remarque'] = controller.text;
              });
              Navigator.pop(context);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitGrades() async {
    if (_selectedDevoirId == null) {
      _showError('Veuillez sélectionner un devoir');
      return;
    }

    List<Map<String, dynamic>> notesToSubmit = [];
    List<String> errors = [];

    for (int i = 0; i < _students.length; i++) {
      final student = _students[i];
      final noteText = _noteControllers[i]?.text ?? '';
      
      if (noteText.isEmpty) continue;

      final note = double.tryParse(noteText);
      
      if (note == null) {
        errors.add("Note invalide pour ${student['nom']}");
        continue;
      }

      if (note < 0) {
        errors.add("Note négative pour ${student['nom']}");
        continue;
      }

      if (note > _noteMax) {
        errors.add("Note > $_noteMax pour ${student['nom']}");
        continue;
      }

      final inscriptionId = student['inscription'];
      if (inscriptionId == null) {
        errors.add("Inscription manquante pour ${student['nom']}");
        continue;
      }

      notesToSubmit.add({
        'inscription': inscriptionId,
        'note': note,
        'remarque': student['remarque'] ?? '',
        'nom': student['nom'],
        'prenom': student['prenom'],
      });
    }

    if (notesToSubmit.isEmpty) {
      _showError('Aucune note à enregistrer');
      return;
    }

    if (errors.isNotEmpty) {
      _showError('Erreurs détectées:\n${errors.join('\n')}');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final headers = {
        ...AuthService.authHeaders,
        'Content-Type': 'application/json',
      };

      int successCount = 0;
      List<String> submitErrors = [];

      for (final noteData in notesToSubmit) {
        final body = jsonEncode({
          'devoir': _selectedDevoirId,
          'inscription': noteData['inscription'],
          'valeur': noteData['note'],
          'remarque': noteData['remarque'],
          'bareme': _noteMax,
        });

        final resp = await http.post(
          Uri.parse('$baseUrl/api/pedagogie/notes/'),
          headers: headers,
          body: body,
        );

        if (resp.statusCode == 201 || resp.statusCode == 200) {
          successCount++;
        } else {
          final error = jsonDecode(resp.body);
          submitErrors.add(
            "${noteData['nom']}: ${error['error'] ?? 'Erreur inconnue'}"
          );
        }
      }

      if (successCount > 0) {
        _showSuccess('$successCount note(s) enregistrée(s) avec succès');
        _resetForm();
        if (_selectedDevoirId != null) {
          _loadNotesForDevoir(_selectedDevoirId!);
        }
      }

      if (submitErrors.isNotEmpty) {
        _showError('Erreurs:\n${submitErrors.join('\n')}');
      }

    } catch (e) {
      print("Exception lors de l'enregistrement: $e");
      _showError('Erreur de connexion: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _generatePDF() async {
    if (_selectedDevoirId == null) {
      _showError('Veuillez sélectionner un devoir');
      return;
    }

    if (_students.isEmpty) {
      _showError('Aucun élève trouvé');
      return;
    }

    try {
      // Afficher un indicateur de chargement
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final pdf = pw.Document();
      final dateNow = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
      
      // Charger une police qui supporte l'Unicode (français)
      final font = await PdfGoogleFonts.notoSansRegular();
      final fontBold = await PdfGoogleFonts.notoSansBold();
      
      // Calculer les statistiques sur les notes actuelles
      final notes = _students
          .where((s) => s['note'] != null)
          .map((s) => (s['note'] as num).toDouble())
          .toList();
      
      final moyenne = notes.isEmpty 
          ? 0.0 
          : notes.reduce((a, b) => a + b) / notes.length;
      
      final noteMin = notes.isEmpty ? 0.0 : notes.reduce((a, b) => a < b ? a : b);
      final noteMax = notes.isEmpty ? 0.0 : notes.reduce((a, b) => a > b ? a : b);
      
      final nbPresents = notes.length;
      final nbAbsents = _students.length - nbPresents;

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          theme: pw.ThemeData.withFont(
            base: font,
            bold: fontBold,
          ),
          build: (context) => [
            // En-tête
            pw.Header(
              level: 0,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'RELEVÉ DE NOTES',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Divider(thickness: 2),
                ],
              ),
            ),
            
            pw.SizedBox(height: 20),
            
            // Informations générales
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Classe: ${widget.classData['nom'] ?? 'N/A'}',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'Devoir: $_selectedDevoirTitre',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'Barème: $_noteMax points',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Date: $dateNow',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'Total élèves: ${_students.length}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
            
            pw.SizedBox(height: 20),
            
            // Statistiques
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey300,
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('Moyenne', moyenne.toStringAsFixed(2)),
                  _buildStatItem('Note min', noteMin.toStringAsFixed(2)),
                  _buildStatItem('Note max', noteMax.toStringAsFixed(2)),
                  _buildStatItem('Présents', nbPresents.toString()),
                  _buildStatItem('Absents', nbAbsents.toString()),
                ],
              ),
            ),
            
            pw.SizedBox(height: 20),
            
            // Tableau des notes
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey),
              children: [
                // En-tête du tableau
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.blue100,
                  ),
                  children: [
                    _buildTableCell('N°', isHeader: true),
                    _buildTableCell('Matricule', isHeader: true),
                    _buildTableCell('Nom et Prénom', isHeader: true),
                    _buildTableCell('Note', isHeader: true),
                    _buildTableCell('Remarque', isHeader: true),
                  ],
                ),
                
                // Lignes des élèves
                ..._students.asMap().entries.map((entry) {
                  final index = entry.key;
                  final student = entry.value;
                  final note = student['note'];
                  
                  return pw.TableRow(
                    children: [
                      _buildTableCell((index + 1).toString()),
                      _buildTableCell(student['matricule'] ?? ''),
                      _buildTableCell(
                        '${student['prenom']} ${student['nom']}'
                      ),
                      _buildTableCell(
                        note != null ? note.toString() : 'Absent',
                        color: note != null 
                            ? _getPdfColor(note, _noteMax)
                            : PdfColors.grey,
                      ),
                      _buildTableCell(
                        student['remarque'] ?? '',
                        isSmall: true,
                      ),
                    ],
                  );
                }).toList(),
              ],
            ),
            
            pw.SizedBox(height: 30),
            
            // Pied de page
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Signature de l\'enseignant',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 30),
                    pw.Container(
                      width: 150,
                      height: 1,
                      color: PdfColors.black,
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Le Directeur',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 30),
                    pw.Container(
                      width: 150,
                      height: 1,
                      color: PdfColors.black,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );

      // Sauvegarder le PDF directement (meilleure option pour Linux)
      Navigator.pop(context); // Fermer le loading
      
      try {
        // Obtenir le dossier de téléchargements ou Documents
        final directory = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
        final fileName = 'Notes_${_selectedDevoirTitre.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf';
        final file = File('${directory.path}/$fileName');
        
        // Sauvegarder le PDF
        await file.writeAsBytes(await pdf.save());
        
        print('PDF sauvegardé : ${file.path}');
        
        // Essayer de partager le fichier
        try {
          await Share.shareXFiles(
            [XFile(file.path)],
            subject: 'Relevé de notes - $_selectedDevoirTitre',
            text: 'Relevé de notes pour le devoir : $_selectedDevoirTitre',
          );
          _showSuccess('PDF créé et partagé : ${file.path}');
        } catch (shareError) {
          // Si le partage échoue, au moins le fichier est sauvegardé
          _showSuccess('PDF sauvegardé dans :\n${file.path}');
        }
      } catch (saveError) {
        print('Erreur lors de la sauvegarde: $saveError');
        _showError('Erreur lors de la sauvegarde du PDF: ${saveError.toString()}');
      }
    } catch (e) {
      // Fermer le loading si encore ouvert
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      
      print('Erreur lors de la génération du PDF: $e');
      _showError('Erreur lors de la génération du PDF: ${e.toString()}');
    }
  }

  pw.Widget _buildStatItem(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 10),
        ),
      ],
    );
  }

  pw.Widget _buildTableCell(String text, {bool isHeader = false, bool isSmall = false, PdfColor? color}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(5),
      alignment: pw.Alignment.center,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isSmall ? 8 : (isHeader ? 12 : 10),
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  PdfColor _getPdfColor(double note, double max) {
    final percentage = (note / max) * 100;
    if (percentage >= 75) return PdfColors.green;
    if (percentage >= 50) return PdfColors.orange;
    return PdfColors.red;
  }

  void _resetForm() {
    setState(() {
      for (var controller in _noteControllers.values) {
        controller.clear();
      }
      for (var student in _students) {
        student['note'] = null;
        student['remarque'] = '';
      }
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Color _getGradeColor(double? note) {
    if (note == null) return Colors.grey;
    final percentage = (note / _noteMax) * 100;
    if (percentage >= 75) return Colors.green;
    if (percentage >= 50) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête avec toggle
          Row(
            children: [
              Flexible(
                child: Text(
                  _isConsultMode ? 'Consultation des notes' : 'Saisie des notes',
                  style: TextStyle(
                    fontSize: isSmallScreen ? 14 : 20,
                    fontWeight: FontWeight.bold,
                    color: const Color.fromARGB(255, 67, 115, 255),
                  ),
                ),
              ),
              const Spacer(),
              // Toggle entre saisie et consultation
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Saisie'),
                    icon: Icon(Icons.edit, size: 16),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Consulter'),
                    icon: Icon(Icons.visibility, size: 16),
                  ),
                ],
                selected: {_isConsultMode},
                onSelectionChanged: (Set<bool> selection) {
                  setState(() {
                    _isConsultMode = selection.first;
                  });
                },
              ),
              const SizedBox(width: 8),
              if (_students.isNotEmpty)
                Chip(
                  label: Text('${_students.length} élèves'),
                  backgroundColor: Colors.blue.shade100,
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Sélection du devoir
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButton<int>(
              hint: Text(
                "Sélectionnez un devoir",
                style: TextStyle(
                  fontSize: isSmallScreen ? 12 : 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              value: _selectedDevoirId,
              isExpanded: true,
              underline: const SizedBox(),
              onChanged: (int? newValue) {
                setState(() {
                  _selectedDevoirId = newValue;
                  
                  if (newValue != null) {
                    final devoir = _devoirs.firstWhere((d) => d['id'] == newValue);
                    _noteMax = devoir['note_max']?.toDouble() ?? 20.0;
                    _selectedDevoirTitre = devoir['titre'] ?? '';
                    
                    // Charger les notes existantes
                    _loadNotesForDevoir(newValue);
                  }
                });
              },
              items: _devoirs.map<DropdownMenuItem<int>>((devoir) {
                final titre = devoir['titre'] ?? 'Sans titre';
                final type = devoir['type'] ?? '';
                final noteMax = devoir['note_max'] ?? 20;
                final date = devoir['date_devoir'] ?? '';
                
                return DropdownMenuItem<int>(
                  value: devoir['id'],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        titre,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '$type - $date (/$noteMax)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          
          const SizedBox(height: 16),

          // Afficher les infos du devoir sélectionné
          if (_selectedDevoirId != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Devoir: $_selectedDevoirTitre',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Barème: $_noteMax points',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isConsultMode && _notesExistantes.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
                      onPressed: _generatePDF,
                      tooltip: 'Télécharger PDF',
                    ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          // Liste des élèves
          Expanded(
            child: _isLoading || _isLoadingNotes
                ? const Center(child: CircularProgressIndicator())
                : _students.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'Aucun élève trouvé',
                              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _students.length,
                        itemBuilder: (context, index) {
                          final student = _students[index];
                          final controller = _noteControllers[index]!;
                          final note = student['note'];
                          
                          // En mode consultation, afficher la note existante
                          if (_isConsultMode && note != null) {
                            controller.text = note.toString();
                          }
                          
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            elevation: 2,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: note != null 
                                    ? _getGradeColor(note)
                                    : Colors.blue,
                                child: Text(
                                  student['nom']?.toString().substring(0, 1).toUpperCase() ?? '',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              title: Text(
                                '${student['prenom']} ${student['nom']}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Matricule: ${student['matricule']}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  if ((student['remarque'] ?? '').isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        'Remarque: ${student['remarque']}',
                                        style: const TextStyle(
                                          fontStyle: FontStyle.italic,
                                          color: Color.fromARGB(255, 67, 115, 255),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: isSmallScreen ? 50 : 70,
                                    child: TextField(
                                      controller: controller,
                                      enabled: !_isConsultMode,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _getGradeColor(double.tryParse(controller.text)),
                                      ),
                                      decoration: InputDecoration(
                                        hintText: '/$_noteMax',
                                        hintStyle: const TextStyle(fontSize: 10),
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 8,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        filled: _isConsultMode,
                                        fillColor: _isConsultMode ? Colors.grey[200] : null,
                                      ),
                                      onChanged: (value) {
                                        setState(() {
                                          final note = double.tryParse(value);
                                          student['note'] = note;
                                        });
                                      },
                                    ),
                                  ),
                                  if (!_isConsultMode)
                                    IconButton(
                                      icon: Icon(
                                        Icons.comment,
                                        color: (student['remarque'] ?? '').isNotEmpty
                                            ? Colors.blue
                                            : Colors.grey,
                                      ),
                                      onPressed: () => _showAppreciationDialog(index),
                                      tooltip: 'Ajouter une remarque',
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),

          // Boutons d'action
          const SizedBox(height: 16),
          
          // Mode saisie : bouton enregistrer
          if (!_isConsultMode)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _submitGrades,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _isLoading ? 'Enregistrement...' : 'Enregistrer les notes',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color.fromARGB(255, 67, 115, 255),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          
          // Mode consultation : bouton export PDF
          if (_isConsultMode)
            Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: (_selectedDevoirId == null || _students.isEmpty)
                        ? null
                        : _generatePDF,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text(
                      'Télécharger le relevé en PDF',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey,
                    ),
                  ),
                ),
                if (_selectedDevoirId == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      'Veuillez sélectionner un devoir',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}



/*
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
*/
class BulletinNotesPage extends StatefulWidget {
  final Map<String, dynamic> classData;

  const BulletinNotesPage({super.key, required this.classData});

  @override
  State<BulletinNotesPage> createState() => _BulletinNotesPageState();
}

class _BulletinNotesPageState extends State<BulletinNotesPage> {
  final String baseUrl = '${ApiConfig.baseUrl}';
  
  bool _isLoading = true;
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _cours = [];
  List<Map<String, dynamic>> _notes = [];
  Map<int, Map<int, List<Map<String, dynamic>>>> _notesParEleveEtCours = {};
  
  String? _selectedEleveId;
  int? _selectedTrimestre;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _loadStudents(),
      _loadCours(),
      _loadNotes(),
    ]);
    _organizeNotes();
    setState(() => _isLoading = false);
  }

  Future<void> _loadStudents() async {
    try {
      final classData = widget.classData;
      if (classData['eleve'] != null) {
        List<dynamic> students = classData['eleve'];
        List<dynamic> matricules = classData['matricules'] ?? [];
        List<dynamic> inscriptions = classData['inscription'] ?? [];

        _students = students.asMap().map((index, student) {
          int? inscriptionId;
          if (inscriptions.length > index) {
            var inscriptionValue = inscriptions[index];
            if (inscriptionValue is int) {
              inscriptionId = inscriptionValue;
            } else if (inscriptionValue is String) {
              inscriptionId = int.tryParse(inscriptionValue);
            }
          }

          return MapEntry(index, {
            'id': student['id'],
            'inscription': inscriptionId,
            'nom': student['nom'] ?? '',
            'prenom': student['prenom'] ?? '',
            'matricule': matricules.length > index ? matricules[index] : '',
          });
        }).values.toList();
      }
    } catch (e) {
      print('Erreur chargement élèves: $e');
    }
  }

  Future<void> _loadCours() async {
    try {
      final headers = AuthService.authHeaders;
      final salleId = widget.classData['id'];
      final uri = Uri.parse('$baseUrl/api/pedagogie/cours/?salle=$salleId');
      final resp = await http.get(uri, headers: headers);
      
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        _cours = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? []
        );
      }
    } catch (e) {
      print('Erreur chargement cours: $e');
    }
  }

  Future<void> _loadNotes() async {
    try {
      final headers = AuthService.authHeaders;
      final salleId = widget.classData['id'];
      final uri = Uri.parse('$baseUrl/api/pedagogie/notes/?salle=$salleId');
      final resp = await http.get(uri, headers: headers);
      
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        _notes = List<Map<String, dynamic>>.from(
          data is List ? data : data['results'] ?? []
        );
      }
    } catch (e) {
      print('Erreur chargement notes: $e');
    }
  }

  void _organizeNotes() {
    _notesParEleveEtCours.clear();
    
    for (var note in _notes) {
      final inscriptionId = note['inscription'];
      final devoirId = note['devoir'];
      
      // Trouver le cours associé au devoir
      // Vous devrez adapter selon votre structure API
      final coursId = note['cours_id'] ?? 0;
      
      if (!_notesParEleveEtCours.containsKey(inscriptionId)) {
        _notesParEleveEtCours[inscriptionId] = {};
      }
      
      if (!_notesParEleveEtCours[inscriptionId]!.containsKey(coursId)) {
        _notesParEleveEtCours[inscriptionId]![coursId] = [];
      }
      
      _notesParEleveEtCours[inscriptionId]![coursId]!.add(note);
    }
  }

  double _calculerMoyenneCours(int inscriptionId, int coursId) {
    final notes = _notesParEleveEtCours[inscriptionId]?[coursId] ?? [];
    if (notes.isEmpty) return 0.0;
    
    double total = 0.0;
    int count = 0;
    
    for (var note in notes) {
      if (note['valeur'] != null) {
        final valeur = (note['valeur'] as num).toDouble();
        final bareme = (note['bareme'] as num?)?.toDouble() ?? 20.0;
        total += (valeur / bareme) * 20; // Ramener sur 20
        count++;
      }
    }
    
    return count > 0 ? total / count : 0.0;
  }

  double _calculerMoyenneGenerale(int inscriptionId) {
    double total = 0.0;
    int count = 0;
    
    for (var cours in _cours) {
      final moyenne = _calculerMoyenneCours(inscriptionId, cours['id']);
      if (moyenne > 0) {
        total += moyenne;
        count++;
      }
    }
    
    return count > 0 ? total / count : 0.0;
  }

  Color _getMoyenneColor(double moyenne) {
    if (moyenne >= 15) return Colors.green;
    if (moyenne >= 10) return Colors.orange;
    return Colors.red;
  }

  Future<void> _generateBulletinPDF(Map<String, dynamic> student) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final pdf = pw.Document();
      final font = await PdfGoogleFonts.notoSansRegular();
      final fontBold = await PdfGoogleFonts.notoSansBold();
      final inscriptionId = student['inscription'];
      final moyenneGenerale = _calculerMoyenneGenerale(inscriptionId);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          theme: pw.ThemeData.withFont(base: font, bold: fontBold),
          build: (context) => [
            // En-tête
            pw.Header(
              level: 0,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text(
                    'BULLETIN DE NOTES',
                    style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    'Année Scolaire 2024-2025',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Divider(thickness: 2),
                ],
              ),
            ),

            pw.SizedBox(height: 20),

            // Informations élève
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Élève: ${student['prenom']} ${student['nom']}',
                        style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text('Matricule: ${student['matricule']}'),
                      pw.Text('Classe: ${widget.classData['nom'] ?? 'N/A'}'),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Date: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}'),
                      pw.SizedBox(height: 5),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: pw.BoxDecoration(
                          color: _getPdfMoyenneColor(moyenneGenerale),
                          borderRadius: pw.BorderRadius.circular(5),
                        ),
                        child: pw.Text(
                          'Moyenne: ${moyenneGenerale.toStringAsFixed(2)}/20',
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 20),

            // Tableau des notes par matière
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey),
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(2),
              },
              children: [
                // En-tête
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.blue100),
                  children: [
                    _buildPdfCell('Matière', isHeader: true),
                    _buildPdfCell('Nb Notes', isHeader: true),
                    _buildPdfCell('Moyenne', isHeader: true),
                    _buildPdfCell('Appréciation', isHeader: true),
                  ],
                ),

                // Lignes des matières
                ..._cours.map((cours) {
                  final coursId = cours['id'];
                  final notes = _notesParEleveEtCours[inscriptionId]?[coursId] ?? [];
                  final moyenne = _calculerMoyenneCours(inscriptionId, coursId);
                  final appreciation = _getAppreciation(moyenne);

                  return pw.TableRow(
                    children: [
                      _buildPdfCell(cours['libelle'] ?? 'N/A'),
                      _buildPdfCell(notes.length.toString()),
                      _buildPdfCell(
                        moyenne > 0 ? moyenne.toStringAsFixed(2) : '-',
                        color: moyenne > 0 ? _getPdfMoyenneColor(moyenne) : null,
                      ),
                      _buildPdfCell(appreciation, isSmall: true),
                    ],
                  );
                }).toList(),
              ],
            ),

            pw.SizedBox(height: 20),

            // Statistiques
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey300,
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('Moyenne Générale', moyenneGenerale.toStringAsFixed(2)),
                  _buildStatItem('Matières suivies', _cours.length.toString()),
                  _buildStatItem('Total notes', _notes.where((n) => n['inscription'] == inscriptionId).length.toString()),
                ],
              ),
            ),

            pw.SizedBox(height: 30),

            // Appréciations générales
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey),
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Appréciation générale:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(_getAppreciationGenerale(moyenneGenerale)),
                ],
              ),
            ),

            pw.SizedBox(height: 40),

            // Signatures
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildSignatureBlock('Le Professeur Principal'),
                _buildSignatureBlock('Le Directeur'),
                _buildSignatureBlock('Signature Parent'),
              ],
            ),
          ],
        ),
      );

      Navigator.pop(context);

      // Sauvegarder le PDF
      final directory = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
      final fileName = 'Bulletin_${student['prenom']}_${student['nom']}_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(await pdf.save());

      // Partager
      try {
        await Share.shareXFiles([XFile(file.path)], subject: 'Bulletin de notes - ${student['prenom']} ${student['nom']}');
        _showSuccess('Bulletin généré et partagé');
      } catch (e) {
        _showSuccess('Bulletin sauvegardé dans:\n${file.path}');
      }
    } catch (e) {
      if (Navigator.canPop(context)) Navigator.pop(context);
      _showError('Erreur génération PDF: $e');
    }
  }

  pw.Widget _buildPdfCell(String text, {bool isHeader = false, bool isSmall = false, PdfColor? color}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      alignment: pw.Alignment.center,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isSmall ? 8 : (isHeader ? 12 : 10),
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildStatItem(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(value, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 3),
        pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
      ],
    );
  }

  pw.Widget _buildSignatureBlock(String title) {
    return pw.Column(
      children: [
        pw.Text(title, style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 30),
        pw.Container(width: 100, height: 1, color: PdfColors.black),
      ],
    );
  }

  PdfColor _getPdfMoyenneColor(double moyenne) {
    if (moyenne >= 15) return PdfColors.green;
    if (moyenne >= 10) return PdfColors.orange;
    return PdfColors.red;
  }

  String _getAppreciation(double moyenne) {
    if (moyenne >= 18) return 'Excellent';
    if (moyenne >= 16) return 'Très bien';
    if (moyenne >= 14) return 'Bien';
    if (moyenne >= 12) return 'Assez bien';
    if (moyenne >= 10) return 'Passable';
    if (moyenne > 0) return 'Insuffisant';
    return '-';
  }

  String _getAppreciationGenerale(double moyenne) {
    if (moyenne >= 16) return 'Excellent élève. Félicitations! Continuez sur cette voie.';
    if (moyenne >= 14) return 'Très bon travail. Résultats satisfaisants. Encouragements.';
    if (moyenne >= 12) return 'Bon travail dans l\'ensemble. Peut mieux faire.';
    if (moyenne >= 10) return 'Travail acceptable mais des efforts sont nécessaires.';
    return 'Résultats insuffisants. Redoublement d\'efforts nécessaire.';
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bulletin de Notes'),
        backgroundColor: Colors.blue,
        actions: [
          if (_selectedEleveId != null)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: () {
                final student = _students.firstWhere(
                  (s) => s['id'].toString() == _selectedEleveId,
                );
                _generateBulletinPDF(student);
              },
              tooltip: 'Télécharger bulletin PDF',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sélection élève
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: DropdownButtonFormField<String>(
                        value: _selectedEleveId,
                        decoration: const InputDecoration(
                          labelText: 'Sélectionner un élève',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),
                        items: _students.map((student) {
                          return DropdownMenuItem(
                            value: student['id'].toString(),
                            child: Text('${student['prenom']} ${student['nom']} - ${student['matricule']}'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedEleveId = value;
                          });
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Affichage des notes
                  if (_selectedEleveId != null) ...[
                    // Moyenne générale
                    Card(
                      color: Colors.blue.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _students.firstWhere((s) => s['id'].toString() == _selectedEleveId)['prenom'] +
                                      ' ' +
                                      _students.firstWhere((s) => s['id'].toString() == _selectedEleveId)['nom'],
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Matricule: ${_students.firstWhere((s) => s['id'].toString() == _selectedEleveId)['matricule']}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: _getMoyenneColor(_calculerMoyenneGenerale(
                                  _students.firstWhere((s) => s['id'].toString() == _selectedEleveId)['inscription'],
                                )),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'Moyenne',
                                    style: TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                  Text(
                                    _calculerMoyenneGenerale(
                                      _students.firstWhere((s) => s['id'].toString() == _selectedEleveId)['inscription'],
                                    ).toStringAsFixed(2),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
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

                    // Liste des matières et moyennes
                    const Text(
                      'Notes par matière',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),

                    Expanded(
                      child: ListView.builder(
                        itemCount: _cours.length,
                        itemBuilder: (context, index) {
                          final cours = _cours[index];
                          final inscriptionId = _students.firstWhere(
                            (s) => s['id'].toString() == _selectedEleveId,
                          )['inscription'];
                          final notes = _notesParEleveEtCours[inscriptionId]?[cours['id']] ?? [];
                          final moyenne = _calculerMoyenneCours(inscriptionId, cours['id']);

                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ExpansionTile(
                              leading: CircleAvatar(
                                backgroundColor: moyenne > 0 ? _getMoyenneColor(moyenne) : Colors.grey,
                                child: Text(
                                  moyenne > 0 ? moyenne.toStringAsFixed(1) : '-',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                              title: Text(
                                cours['libelle'] ?? 'N/A',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text('${notes.length} note(s)'),
                              children: [
                                if (notes.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.all(16.0),
                                    child: Text('Aucune note enregistrée'),
                                  )
                                else
                                  ...notes.map((note) {
                                    final valeur = note['valeur'];
                                    final bareme = note['bareme'] ?? 20;
                                    return ListTile(
                                      dense: true,
                                      title: Text('Devoir ID: ${note['devoir']}'),
                                      trailing: Text(
                                        valeur != null ? '$valeur/$bareme' : 'Absent',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: valeur != null ? _getMoyenneColor((valeur / bareme) * 20) : Colors.grey,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ] else
                    const Expanded(
                      child: Center(
                        child: Text('Sélectionnez un élève pour voir ses notes'),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}