import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';










// Nouvelle classe pour modifier un devoir avec Stack
class EditHomeworkPage extends StatefulWidget {
  final Map<String, dynamic> homeworkToEdit;

  const EditHomeworkPage({Key? key, required this.homeworkToEdit})
    : super(key: key);

  @override
  State<EditHomeworkPage> createState() => _EditHomeworkPageState();
}

class _EditHomeworkPageState extends State<EditHomeworkPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _typeController = TextEditingController();
  final TextEditingController _maxNoteController = TextEditingController();

  int? _selectedCoursId;
  int? _selectedPourcentageId;
  int? _selectedTrimestreId;
  int? _selectedSalleId;
  DateTime? _homeworkDate;

  List<Map<String, dynamic>> _pourcentages = [];
  List<Map<String, dynamic>> _cours = [];
  List<Map<String, dynamic>> _trimestres = [];
  List<Map<String, dynamic>> _salles = [];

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
    _populateForm();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _typeController.dispose();
    _maxNoteController.dispose();
    super.dispose();
  }

  void _populateForm() {
    // Pré-remplir les champs avec les données du devoir à modifier
    setState(() {
      _titleController.text = widget.homeworkToEdit['titre'] ?? '';
      _typeController.text = widget.homeworkToEdit['type'] ?? '';
      _maxNoteController.text =
          widget.homeworkToEdit['note_max']?.toString() ?? '20';
      _selectedCoursId = widget.homeworkToEdit['cours_id'];
      _selectedPourcentageId = widget.homeworkToEdit['pourcentage_id'];
      _selectedTrimestreId = widget.homeworkToEdit['trimestre_id'];
      _selectedSalleId = widget.homeworkToEdit['salle_id'];

      // Convertir la date
      if (widget.homeworkToEdit['date_devoir'] != null) {
        try {
          _homeworkDate = DateTime.parse(widget.homeworkToEdit['date_devoir']);
        } catch (e) {
          print('Erreur parsing date: $e');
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

      final List<Future> futures = [
        http
            .get(
              Uri.parse("${ApiConfig.baseUrl}/api/scolarite/cours/"),
              headers: headers,
            )
            .timeout(duration),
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
            .timeout(duration),
        http
            .get(
              Uri.parse("${ApiConfig.baseUrl}/api/administration/salles/"),
              headers: headers,
            )
            .timeout(duration),
      ];
      final responses = await Future.wait(futures);

      final coursResponse = responses[0];
      final pourcentagesResponse = responses[1];
      final trimestresResponse = responses[2];
      final sallesResponse = responses[3];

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

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _homeworkDate ?? DateTime.now(),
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
        'cours': _selectedCoursId,
        'pourcentage': _selectedPourcentageId,
        'date_devoir': _homeworkDate!.toIso8601String().split('T')[0],
        'type': _typeController.text.trim(),
        'note_max': double.tryParse(_maxNoteController.text) ?? 20.0,
        'trimestre': _selectedTrimestreId,
        'salle': _selectedSalleId,
      };

      // Utiliser PUT pour la modification
      final homeworkId = widget.homeworkToEdit['id'];
      final response = await http
          .put(
            Uri.parse(
              "${ApiConfig.baseUrl}/api/pedagogie/devoirs/$homeworkId/",
            ),
            headers: AuthService.authHeaders,
            body: jsonEncode(requestData),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        _showSuccess('Devoir modifié avec succès');
        Navigator.pop(context, true); // Retourner avec succès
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
    String errorMessage = 'Erreur lors de la modification du devoir';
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
        title: const Text('Modifier le devoir'),
        backgroundColor: const Color(0xFF4A90E2),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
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
                            'Modifier le devoir',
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
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    decoration: const InputDecoration(
                                      labelText: 'Type de devoir*',
                                      border: OutlineInputBorder(),
                                      prefixIcon: Icon(Icons.category),
                                    ),
                                    isExpanded: true,
                                    value:
                                        _typeController.text.isEmpty
                                            ? null
                                            : _typeController.text,
                                    items:
                                        _homeworkTypes
                                            .map(
                                              (type) =>
                                                  DropdownMenuItem<String>(
                                                    value: type,
                                                    child: Text(
                                                      type,
                                                      overflow:
                                                          TextOverflow.ellipsis,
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
                                    keyboardType:
                                        TextInputType.numberWithOptions(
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
                                        child: Text(
                                          cours['libelle'] ?? 'Inconnu',
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (value) =>
                                    setState(() => _selectedCoursId = value),
                            validator:
                                (value) =>
                                    value == null
                                        ? 'Sélectionnez un cours'
                                        : null,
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
                                (value) => setState(
                                  () => _selectedPourcentageId = value,
                                ),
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
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (value) => setState(
                                  () => _selectedTrimestreId = value,
                                ),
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
                                (value) =>
                                    setState(() => _selectedSalleId = value),
                            validator:
                                (value) =>
                                    value == null
                                        ? 'Sélectionnez une salle'
                                        : null,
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
                              onTap: () => _selectDate(context),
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
                              : const Icon(Icons.save),
                      label: Text(
                        _isSubmitting
                            ? 'Modification en cours...'
                            : 'Modifier le devoir',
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
}