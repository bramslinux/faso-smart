/*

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

  final List<String> _jours = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi','Samedi'];
  final List<String> _timeslots = ['08:00','09:00','10:00','11:00','13:00','14:00','15:00'];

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
    final mapping = {
      'monday': 'Lundi',
      'tuesday': 'Mardi',
      'wednesday': 'Mercredi',
      'thursday': 'Jeudi',
      'friday': 'Vendredi',
      'saturday': 'Samedi',
      'sunday': 'Dimanche',
      'lundi': 'Lundi',
      'mardi': 'Mardi',
      'mercredi': 'Mercredi',
      'jeudi': 'Jeudi',
      'vendredi': 'Vendredi',
      'samedi': 'Samedi',
      'dimanche': 'Dimanche',
    };
    
    final jourLower = jour.toLowerCase().trim();
    return mapping[jourLower] ?? jour;
  }

  String _mapStartToSlot(String start) {
    if (start.isEmpty) return '';
    try {
      final parts = start.split(':');
      final int h = int.parse(parts[0]);
      String chosen = '';
      int best = -1000;
      for (var slot in _timeslots) {
        final slotH = int.parse(slot.split(':')[0]);
        if (slotH == h) return slot;
        if (slotH <= h && slotH > best) {
          best = slotH;
          chosen = slot;
        }
      }
      return chosen;
    } catch (_) {
      return '';
    }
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
      
      debugPrint('GET $uriSalle -> ${responseSalle.statusCode}');

      List<Map<String, dynamic>> raw = [];
      
      if (responseSalle.statusCode == 200) {
        final data = jsonDecode(responseSalle.body);
        raw = List<Map<String, dynamic>>.from(data is List ? data : data['results'] ?? []);
      }

      if (raw.isEmpty) {
        final uriClasse = Uri.parse('${ApiConstants.baseUrl}/pedagogie/seances/?classe=$_selectedClassId');
        final responseClasse = await http.get(uriClasse, headers: headers);
        
        debugPrint('GET $uriClasse -> ${responseClasse.statusCode}');
        
        if (responseClasse.statusCode == 200) {
          final data = jsonDecode(responseClasse.body);
          raw = List<Map<String, dynamic>>.from(data is List ? data : data['results'] ?? []);
        }
      }

      debugPrint('Total raw sessions: ${raw.length}');

      var sessions = raw.map((session) {
        String startTime = session['heure_debut']?.toString() ?? '';
        if (startTime.length > 5) startTime = startTime.substring(0, 5);

        String day = '';
        if (session['jour'] != null) {
          day = _normalizeJour(session['jour'].toString());
        } else if (session['jours'] != null) {
          day = _normalizeJour(session['jours'].toString());
        }

        String teacher = _extractField(session, ['enseignant_nom', 'enseignant']);
        String course = _extractField(session, ['cours_libelle', 'libelle', 'cours']);
        String room = _extractField(session, ['salle_nom', 'salle']);

        final mapped = {
          'teacher': teacher,
          'course': course,
          'room': room,
          'day': day,
          'start_time': _mapStartToSlot(startTime),
          'duration': session['duree'] ?? 60,
          'type': session['type'] ?? 'Inconnu',
          'status': session['status'] ?? 'Inconnu',
        };

        debugPrint('Mapped: day=$day, slot=${mapped['start_time']}, course=$course');
        return mapped;
      }).toList();

      setState(() {
        _sessions = sessions;
      });

      if (_sessions.isEmpty) {
        _showError('Aucune séance trouvée pour cette classe');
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
      debugPrint('Error: $e');
      debugPrint('Stack: $stackTrace');
      _showError('Erreur de chargement: $e');
    } finally {
      setState(() => _isLoadingSessions = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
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

    debugPrint('Generating timetable with ${_sessions.length} sessions');
    
    for (var session in _sessions) {
      final day = session['day'];
      final slot = session['start_time'];
      
      if (_jours.contains(day) && _timeslots.contains(slot)) {
        grid[day]![slot] = session;
        debugPrint('✓ Placed: $day $slot');
      } else {
        debugPrint('✗ Not placed: day=$day (${_jours.contains(day)}), slot=$slot (${_timeslots.contains(slot)})');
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
    
    final filled = _timetable.where((t) => t['session'] != null).length;
    debugPrint('Timetable: $filled filled slots');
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
      debugPrint('Downloading PDF from: $uri');
      
      final resp = await http.get(uri, headers: headers);
      
      if (resp.statusCode == 200) {
        final bytes = resp.bodyBytes;
        
        if (kIsWeb) {
          // Pour le web: téléchargement automatique via web_utils
          web_utils.webDownloadBytes(bytes, 'emploi_temps_salle_$_selectedClassId.pdf');
          _showSuccess('PDF téléchargé avec succès');
        } else {
          // Pour mobile/desktop: sauvegarder et afficher un message
          final dir = await getApplicationDocumentsDirectory();
          final file = File('${dir.path}/emploi_temps_salle_$_selectedClassId.pdf');
          await file.writeAsBytes(bytes);
          
          if (!mounted) return;
          
          // Afficher un dialogue avec le chemin du fichier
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
                  const SizedBox(height: 16),
                  const Text(
                    'Vous pouvez ouvrir ce fichier avec votre lecteur PDF.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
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
                        'Aucune séance trouvée pour cette classe.',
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
                              String endHour = '${int.parse(slot.split(':')[0]) + 1}'.padLeft(2, '0');
                              String timeDisplay = '$slot-$endHour:00';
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
                        Text(
                          '${_sessions.length} séance${_sessions.length > 1 ? 's' : ''} • '
                          '${_timetable.where((t) => t['session'] != null).length} affichée${_timetable.where((t) => t['session'] != null).length > 1 ? 's' : ''}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 16),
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
*/