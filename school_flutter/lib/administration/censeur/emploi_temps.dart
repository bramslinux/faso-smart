import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api_constants.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../utils/web_utils_io.dart'
  if (dart.library.html) '../../utils/web_utils_web.dart' as web_utils;

class EmploiTempsPage extends StatefulWidget {
  const EmploiTempsPage({super.key});

  @override
  State<EmploiTempsPage> createState() => _EmploiTempsPageState();
}

class _EmploiTempsPageState extends State<EmploiTempsPage> {
  int? _selectedClassId;
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _sessions = [];
  late List<Map<String, dynamic>> _timetable;

  final List<String> _jours = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi'];
  List<String> _timeslots = []; // ✅ CRÉNEAUX DYNAMIQUES

  bool _isLoadingClasses = true;
  bool _isLoadingSessions = false;
  bool _isDownloadingPdf = false;

  @override
  void initState() {
    super.initState();
    _timetable = [];
    _loadClasses();
  }

  Future<String?> _getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<void> _loadClasses() async {
    setState(() => _isLoadingClasses = true);
    try {
      final token = await _getAccessToken();
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (token != null) headers['Authorization'] = 'Bearer $token';

      final resp = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/administration/salles/'),
        headers: headers,
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        setState(() {
          _classes = List<Map<String, dynamic>>.from(
            data is List ? data : data['results'] ?? [],
          );
        });
      } else {
        _showError('Erreur chargement classes: ${resp.statusCode}');
      }
    } catch (e) {
      _showError('Erreur chargement classes: $e');
    } finally {
      setState(() => _isLoadingClasses = false);
    }
  }

  String _normalizeJour(String jour) {
    if (jour == null) return '';
    final mapping = {
      'monday': 'Lundi', 'tuesday': 'Mardi', 'wednesday': 'Mercredi', 
      'thursday': 'Jeudi', 'friday': 'Vendredi', 'saturday': 'Samedi', 'sunday': 'Dimanche',
      'lundi': 'Lundi', 'mardi': 'Mardi', 'mercredi': 'Mercredi', 
      'jeudi': 'Jeudi', 'vendredi': 'Vendredi', 'samedi': 'Samedi', 'dimanche': 'Dimanche',
    };
    return mapping[jour.toLowerCase().trim()] ?? jour.trim();
  }

  // ✅ EXTRACTION D'HEURE ROBUSTE (gère "HH:MM:SS" et "HH:MM")
  String _extractExactTime(String start) {
    if (start == null || start.isEmpty) return '';
    try {
      final parts = start.split(':');
      if (parts.length >= 2) {
        final h = int.parse(parts[0]).toString().padLeft(2, '0');
        final m = int.parse(parts[1]).toString().padLeft(2, '0');
        return '$h:$m';
      }
    } catch (_) {}
    return '';
  }

  String _extractField(Map<String, dynamic> data, List<String> fieldNames) {
    for (var fieldName in fieldNames) {
      if (data[fieldName] != null) {
        final value = data[fieldName];
        if (value is Map) {
          if (value['nom'] != null) return value['nom'].toString();
          if (value['libelle'] != null) return value['libelle'].toString();
          if (value['prenom'] != null && value['nom'] != null) {
            return '${value['prenom']} ${value['nom']}'.trim();
          }
        }
        return value.toString();
      }
    }
    return 'Inconnu';
  }

  Future<void> _loadSessions() async {
    if (_selectedClassId == null) return;
    setState(() => _isLoadingSessions = true);
    
    try {
      final token = await _getAccessToken();
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (token != null) headers['Authorization'] = 'Bearer $token';

      final uriSalle = Uri.parse('${ApiConstants.baseUrl}/pedagogie/seances/?salle=$_selectedClassId');
      final responseSalle = await http.get(uriSalle, headers: headers);
      
      List<Map<String, dynamic>> raw = [];
      
      if (responseSalle.statusCode == 200) {
        final data = jsonDecode(responseSalle.body);
        raw = List<Map<String, dynamic>>.from(data is List ? data : data['results'] ?? []);
      }

      if (raw.isEmpty) {
        final uriClasse = Uri.parse('${ApiConstants.baseUrl}/pedagogie/seances/?classe=$_selectedClassId');
        final responseClasse = await http.get(uriClasse, headers: headers);
        
        if (responseClasse.statusCode == 200) {
          final data = jsonDecode(responseClasse.body);
          raw = List<Map<String, dynamic>>.from(data is List ? data : data['results'] ?? []);
        }
      }

      debugPrint('=== TOTAL SÉANCES BRUTES: ${raw.length} ===');

      Set<String> uniqueTimeSlots = {};
      List<Map<String, dynamic>> validSessions = [];
      
      // ✅ NORMALISATION ET VALIDATION
      for (var session in raw) {
        String day = '';
        if (session['jour'] != null) {
          day = _normalizeJour(session['jour'].toString());
        } else if (session['jours'] != null) {
          day = _normalizeJour(session['jours'].toString());
        }

        String startTime = session['heure_debut']?.toString() ?? '';
        String exactTime = _extractExactTime(startTime);

        // ✅ VALIDATION STRICTE
        if (day.isEmpty || !_jours.contains(day)) {
          debugPrint('❌ JOUR INVALIDE: "$day" (raw: ${session['jour'] ?? session['jours']})');
          continue;
        }
        
        if (exactTime.isEmpty) {
          debugPrint('❌ HEURE INVALIDE: "$startTime"');
          continue;
        }

        String teacher = _extractField(session, ['enseignant_nom', 'enseignant']);
        String course = _extractField(session, ['cours_libelle', 'libelle', 'cours']);
        String room = _extractField(session, ['salle_nom', 'salle']);

        uniqueTimeSlots.add(exactTime);
        
        validSessions.add({
          'teacher': teacher,
          'course': course,
          'room': room,
          'day': day,
          'start_time': exactTime,
          'duration': session['duree'] ?? 60,
          'type': session['type'] ?? 'Inconnu',
          'status': session['status'] ?? 'Inconnu',
        });
        
        debugPrint('✅ SÉANCE VALIDÉE: $day $exactTime - $course');
      }

      // ✅ CRÉNEAUX DYNAMIQUES TRIÉS CHRONOLOGIQUEMENT
      _timeslots = uniqueTimeSlots.toList();
      _timeslots.sort((a, b) {
        final aHour = int.parse(a.split(':')[0]);
        final aMin = int.parse(a.split(':')[1]);
        final bHour = int.parse(b.split(':')[0]);
        final bMin = int.parse(b.split(':')[1]);
        return aHour != bHour ? aHour.compareTo(bHour) : aMin.compareTo(bMin);
      });

      debugPrint('=== CRÉNEAUX CRÉÉS: $_timeslots ===');

      setState(() {
        _sessions = validSessions;
      });

      if (_sessions.isEmpty) {
        _showError('Aucune séance valide trouvée');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_sessions.length} séance${_sessions.length > 1 ? 's' : ''} chargée${_sessions.length > 1 ? 's' : ''}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
        _generateTimetable();
      }
    } catch (e, stackTrace) {
      debugPrint('ERROR: $e\n$stackTrace');
      _showError('Erreur de chargement: $e');
    } finally {
      setState(() => _isLoadingSessions = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.green),
    );
  }

  void _generateTimetable() {
    Map<String, Map<String, Map<String, dynamic>?>> grid = {};
    for (var day in _jours) {
      grid[day] = {};
      for (var slot in _timeslots) {
        grid[day]![slot] = null;
      }
    }

    debugPrint('=== GENERATING TIMETABLE ===');
    debugPrint('Jours: $_jours');
    debugPrint('Créneaux: $_timeslots');
    debugPrint('Sessions à placer: ${_sessions.length}');
    
    int placedCount = 0;
    for (var session in _sessions) {
      final day = session['day'];
      final slot = session['start_time'];
      
      if (_jours.contains(day) && _timeslots.contains(slot)) {
        grid[day]![slot] = session;
        placedCount++;
        debugPrint('✅ PLACÉ: $day $slot → ${session['course']}');
      } else {
        debugPrint('❌ NON PLACÉ: day="$day", slot="$slot"');
      }
    }

    List<Map<String, dynamic>> generated = [];
    for (var day in _jours) {
      for (var slot in _timeslots) {
        generated.add({'day': day, 'time': slot, 'session': grid[day]![slot]});
      }
    }
    
    setState(() {
      _timetable = generated;
    });
    
    debugPrint('=== RÉSULTAT: $placedCount/${_sessions.length} séances placées ===');
  }

  Future<void> _downloadPdf() async {
    if (_selectedClassId == null) {
      _showError('Aucune classe sélectionnée');
      return;
    }

    setState(() => _isDownloadingPdf = true);

    try {
      final token = await _getAccessToken();
      final headers = <String, String>{};
      if (token != null) headers['Authorization'] = 'Bearer $token';

      final uri = Uri.parse('${ApiConstants.baseUrl}/pedagogie/emplois-temps/salle/$_selectedClassId/pdf/');
      final resp = await http.get(uri, headers: headers);
      
      if (resp.statusCode == 200) {
        final bytes = resp.bodyBytes;
        
        if (kIsWeb) {
          web_utils.webDownloadBytes(bytes, 'emploi_temps_salle_$_selectedClassId.pdf');
          _showSuccess('PDF téléchargé avec succès');
        } else {
          final dir = await getApplicationDocumentsDirectory();
          final file = File('${dir.path}/emploi_temps_salle_$_selectedClassId.pdf');
          await file.writeAsBytes(bytes);
          
          if (!mounted) return;
          
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('PDF téléchargé'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Le fichier PDF a été enregistré dans :'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: SelectableText(
                      file.path,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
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
      } else {
        _showError('Erreur lors du téléchargement: ${resp.statusCode}');
      }
    } catch (e) {
      debugPrint('Error downloading PDF: $e');
      _showError('Erreur: $e');
    } finally {
      setState(() => _isDownloadingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingClasses) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Chargement des classes...'),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emploi du temps'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            DropdownButtonFormField<int>(
              decoration: const InputDecoration(
                labelText: 'Sélectionnez une classe',
                border: OutlineInputBorder(),
              ),
              value: _selectedClassId,
              items: _classes.map((classe) {
                return DropdownMenuItem<int>(
                  value: classe['id'],
                  child: Text(classe['nom'] ?? classe['numero'] ?? 'ID: ${classe['id']}'),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedClassId = value;
                });
                _loadSessions();
              },
            ),
            const SizedBox(height: 16),
            if (_isLoadingSessions)
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Chargement des séances...'),
                    ],
                  ),
                ),
              )
            else if (_selectedClassId == null)
              const Expanded(
                child: Center(
                  child: Text(
                    'Veuillez sélectionner une classe.',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              )
            else if (_sessions.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text(
                        'Aucune séance valide trouvée.',
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _loadSessions,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Recharger'),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: Column(
                  children: [
                    // ✅ INFOBAR AVEC DÉTAILS
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${_sessions.length} séance${_sessions.length > 1 ? 's' : ''} chargée${_sessions.length > 1 ? 's' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${_timeslots.length} créneaux',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            dataRowHeight: 80.0,
                            headingRowHeight: 45.0,
                            columnSpacing: 12.0,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[300]!),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            columns: [
                              const DataColumn(
                                label: Text(
                                  'Heure',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ),
                              ..._jours.map((day) => DataColumn(
                                    label: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      child: Text(
                                        day,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  )),
                            ],
                            rows: _timeslots.map((slot) {
                              // ✅ CALCUL DE L'HEURE DE FIN
                              String endHour = '${int.parse(slot.split(':')[0]) + 1}'.padLeft(2, '0');
                              String endMin = slot.split(':')[1];
                              String timeDisplay = '$slot - $endHour:$endMin';
                              
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Container(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Text(
                                        timeDisplay,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                  ..._jours.map((day) {
                                    final cell = _timetable.firstWhere(
                                      (e) => e['day'] == day && e['time'] == slot,
                                      orElse: () => {'session': null},
                                    );
                                    final session = cell['session'];
                                    
                                    if (session != null) {
                                      return DataCell(
                                        Container(
                                          width: 140,
                                          padding: const EdgeInsets.all(8.0),
                                          decoration: BoxDecoration(
                                            color: Colors.lightBlue[50],
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: Colors.blue[200]!),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                session['course'] ?? 'Inconnu',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                  color: Colors.black87,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                                maxLines: 2,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                session['teacher'] ?? 'Inconnu',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey[700],
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                                maxLines: 1,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '📍 ${session['room'] ?? '?'}',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.grey[600],
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                                maxLines: 1,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    } else {
                                      return const DataCell(
                                        Center(
                                          child: Text(
                                            '-',
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  }),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _isDownloadingPdf ? null : _downloadPdf,
                          icon: _isDownloadingPdf 
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.picture_as_pdf, size: 18),
                          label: Text(_isDownloadingPdf ? 'Téléchargement...' : 'Télécharger PDF'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}