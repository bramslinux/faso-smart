import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class GestionNotesPage extends StatefulWidget {
  const GestionNotesPage({super.key});

  @override
  State<GestionNotesPage> createState() => _GestionNotesPageState();
}

class _GestionNotesPageState extends State<GestionNotesPage> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedDevoir;
  String? _selectedInscription;
  String? _selectedSalle;
  
  List<Map<String, dynamic>> _devoirs = [];
  List<Map<String, dynamic>> _inscriptions = [];
  List<Map<String, dynamic>> _salles = [];
  List<Map<String, dynamic>> _notes = [];
  
  final _valeurController = TextEditingController();
  final _remarqueController = TextEditingController();
  
  bool _isLoading = false;
  double? _noteMax = 20.0;
  String? _devoirTitre;
  String _apiBaseUrl = 'http://votre-api.com'; // À configurer

  @override
  void initState() {
    super.initState();
    _loadDevoirs();
    _loadSalles();
    _loadNotes();
  }

  // Charger la liste des devoirs
  Future<void> _loadDevoirs() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('$_apiBaseUrl/api/pedagogie/devoirs/'),
        headers: {
          'Content-Type': 'application/json',
          // 'Authorization': 'Bearer YOUR_TOKEN', // Si nécessaire
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _devoirs = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      _showError('Erreur lors du chargement des devoirs: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Charger la liste des salles
  Future<void> _loadSalles() async {
    try {
      final response = await http.get(
        Uri.parse('$_apiBaseUrl/api/administration/salles/'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _salles = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      _showError('Erreur lors du chargement des salles: $e');
    }
  }

  // Charger les inscriptions d'une salle
  Future<void> _loadInscriptions(String salleId) async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('$_apiBaseUrl/api/scolarite/inscriptions/?salle=$salleId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _inscriptions = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      _showError('Erreur lors du chargement des élèves: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Charger les notes récentes
  Future<void> _loadNotes() async {
    try {
      final response = await http.get(
        Uri.parse('$_apiBaseUrl/api/pedagogie/notes/'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _notes = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      _showError('Erreur lors du chargement des notes: $e');
    }
  }

  // Soumettre une nouvelle note
  Future<void> _submitNote() async {
    if (!_formKey.currentState!.validate()) return;

    final valeur = double.tryParse(_valeurController.text);
    
    if (valeur != null && valeur > _noteMax!) {
      _showError('La note ne peut pas dépasser $_noteMax');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$_apiBaseUrl/api/pedagogie/notes/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'devoir': int.parse(_selectedDevoir!),
          'inscription': int.parse(_selectedInscription!),
          'valeur': valeur,
          'remarque': _remarqueController.text,
          'bareme': _noteMax,
        }),
      );

      if (response.statusCode == 201) {
        _showSuccess('Note enregistrée avec succès');
        _resetForm();
        _loadNotes();
      } else {
        final error = json.decode(response.body);
        _showError(error['error'] ?? 'Erreur lors de l\'enregistrement');
      }
    } catch (e) {
      _showError('Erreur: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Supprimer une note
  Future<void> _deleteNote(String noteId) async {
    try {
      final response = await http.delete(
        Uri.parse('$_apiBaseUrl/api/pedagogie/notes/$noteId/'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        _showSuccess('Note supprimée avec succès');
        _loadNotes();
      }
    } catch (e) {
      _showError('Erreur lors de la suppression: $e');
    }
  }

  void _resetForm() {
    _valeurController.clear();
    _remarqueController.clear();
    setState(() {
      _selectedInscription = null;
    });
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

  String _getNomCompletEleve(Map<String, dynamic> inscription) {
    final nom = inscription['eleve_nom'] ?? '';
    final prenom = inscription['eleve_prenom'] ?? '';
    return '$prenom $nom'.trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Notes'),
        backgroundColor: Colors.blue,
      ),
      body: _isLoading && _devoirs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sélection du devoir
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: DropdownButtonFormField<String>(
                          value: _selectedDevoir,
                          decoration: const InputDecoration(
                            labelText: 'Sélectionner un devoir',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.assignment, color: Colors.blue),
                          ),
                          items: _devoirs.map((devoir) {
                            final titre = devoir['titre'] ?? 'Sans titre';
                            final type = devoir['type'] ?? '';
                            final dateDevoir = devoir['date_devoir'] ?? '';
                            
                            return DropdownMenuItem(
                              value: devoir['id'].toString(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    titre,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    '$type - $dateDevoir',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedDevoir = value;
                              _selectedSalle = null;
                              _selectedInscription = null;
                              _inscriptions = [];
                              
                              // Récupérer les détails du devoir
                              final devoir = _devoirs.firstWhere(
                                (d) => d['id'].toString() == value,
                              );
                              _noteMax = devoir['note_max']?.toDouble() ?? 20.0;
                              _devoirTitre = devoir['titre'];
                              
                              // Récupérer la salle du devoir
                              final salleId = devoir['salle'];
                              if (salleId != null) {
                                _selectedSalle = salleId.toString();
                                _loadInscriptions(_selectedSalle!);
                              }
                            });
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Veuillez sélectionner un devoir';
                            }
                            return null;
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Affichage des informations du devoir
                    if (_selectedDevoir != null)
                      Card(
                        color: Colors.blue.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.info_outline, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Devoir: $_devoirTitre',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.grade, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Barème: $_noteMax points',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),

                    // Sélection de l'élève
                    if (_selectedDevoir != null)
                      Card(
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: DropdownButtonFormField<String>(
                            value: _selectedInscription,
                            decoration: const InputDecoration(
                              labelText: 'Sélectionner un élève',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.person, color: Colors.green),
                            ),
                            items: _inscriptions.map((inscription) {
                              final nomComplet = _getNomCompletEleve(inscription);
                              final matricule = inscription['matricule'] ?? '';
                              
                              return DropdownMenuItem(
                                value: inscription['id'].toString(),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      nomComplet,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      'Matricule: $matricule',
                                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedInscription = value;
                              });
                            },
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Veuillez sélectionner un élève';
                              }
                              return null;
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),

                    // Valeur de la note
                    if (_selectedInscription != null)
                      TextFormField(
                        controller: _valeurController,
                        decoration: InputDecoration(
                          labelText: 'Note (sur $_noteMax)',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.edit, color: Colors.orange),
                          suffixText: '/ $_noteMax',
                          filled: true,
                          fillColor: Colors.orange.shade50,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez entrer une note';
                          }
                          final note = double.tryParse(value);
                          if (note == null) {
                            return 'Veuillez entrer un nombre valide';
                          }
                          if (note < 0) {
                            return 'La note ne peut pas être négative';
                          }
                          if (note > _noteMax!) {
                            return 'La note ne peut pas dépasser $_noteMax';
                          }
                          return null;
                        },
                      ),
                    const SizedBox(height: 16),

                    // Remarque
                    if (_selectedInscription != null)
                      TextFormField(
                        controller: _remarqueController,
                        decoration: const InputDecoration(
                          labelText: 'Remarque (optionnelle)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.comment, color: Colors.purple),
                          hintText: 'Ajouter un commentaire...',
                        ),
                        maxLines: 3,
                      ),
                    const SizedBox(height: 24),

                    // Bouton d'enregistrement
                    if (_selectedInscription != null)
                      Center(
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _submitNote,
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
                          label: Text(_isLoading ? 'Enregistrement...' : 'Enregistrer la note'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 16,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                    // Liste des notes récentes
                    const SizedBox(height: 32),
                    const Divider(thickness: 2),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.history, color: Colors.blue),
                        const SizedBox(width: 8),
                        const Text(
                          'Notes récentes',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    _notes.isEmpty
                        ? const Card(
                            child: Padding(
                              padding: EdgeInsets.all(24.0),
                              child: Center(
                                child: Column(
                                  children: [
                                    Icon(Icons.inbox, size: 64, color: Colors.grey),
                                    SizedBox(height: 8),
                                    Text(
                                      'Aucune note enregistrée',
                                      style: TextStyle(color: Colors.grey, fontSize: 16),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _notes.length > 20 ? 20 : _notes.length,
                            itemBuilder: (context, index) {
                              final note = _notes[index];
                              final valeur = note['valeur']?.toString() ?? 'N/A';
                              final bareme = note['bareme']?.toString() ?? '20';
                              
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                elevation: 2,
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: _getNoteColor(
                                      note['valeur']?.toDouble() ?? 0, 
                                      note['bareme']?.toDouble() ?? 20,
                                    ),
                                    child: Text(
                                      valeur,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    'Élève ID: ${note['inscription']}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Devoir ID: ${note['devoir']}'),
                                      Text(
                                        'Note: $valeur/$bareme',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.blue,
                                        ),
                                      ),
                                      if (note['remarque'] != null && note['remarque'].toString().isNotEmpty)
                                        Text(
                                          'Remarque: ${note['remarque']}',
                                          style: const TextStyle(
                                            fontStyle: FontStyle.italic,
                                            fontSize: 12,
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Confirmation'),
                                          content: const Text(
                                            'Voulez-vous vraiment supprimer cette note ?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(context),
                                              child: const Text('Annuler'),
                                            ),
                                            TextButton(
                                              onPressed: () {
                                                Navigator.pop(context);
                                                _deleteNote(note['id'].toString());
                                              },
                                              child: const Text(
                                                'Supprimer',
                                                style: TextStyle(color: Colors.red),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                  ],
                ),
              ),
            ),
    );
  }

  // Fonction pour déterminer la couleur selon la note
  Color _getNoteColor(double valeur, double bareme) {
    final pourcentage = (valeur / bareme) * 100;
    if (pourcentage >= 75) return Colors.green;
    if (pourcentage >= 50) return Colors.orange;
    return Colors.red;
  }

  @override
  void dispose() {
    _valeurController.dispose();
    _remarqueController.dispose();
    super.dispose();
  }
}