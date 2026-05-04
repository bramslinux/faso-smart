import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:school_flutter/administration/chef_etablissement/chef_etablissement_bashboard.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';
class UtilisateurPage extends StatefulWidget {
  const UtilisateurPage({super.key});
  @override
  State<UtilisateurPage> createState() => _UtilisateurPageState();
}

class _UtilisateurPageState extends State<UtilisateurPage> {
  final _formKey = GlobalKey<FormState>();
  String _selectedRole = 'censeur';
  String _selectedGenre = 'M';
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _dateNaissanceController = TextEditingController();
  final _dateEmbaucheController = TextEditingController();
  DateTime? _selectedDate;
  DateTime? _selectedDateEmbauche;
  bool _isLoading = false;
  String? _error;
  bool _isCheckingAccess = true;

  @override
  void initState() {
    super.initState();
    _checkAccess();
  }

  Future<void> _checkAccess() async {
    try {
      await AuthService.loadTokens();

      final userInfo = AuthService.userInfo;
      final userRole = userInfo?['role']?.toString().toLowerCase();

      print('🔐 [ACCESS CHECK] User logged in: ${AuthService.isLoggedIn}');
      print('🔐 [ACCESS CHECK] User role: $userRole');

      if (!AuthService.isLoggedIn || userRole != 'chef') {
        print('❌ [ACCESS DENIED] Redirecting to login');
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const ChefLogin()),
          );
        }
        return;
      }
      print('✅ [ACCESS GRANTED] User is chef');
    } catch (e) {
      print('❌ [ACCESS ERROR] $e');
      if (mounted) {
        setState(() {
          _error = 'Erreur lors de la vérification d\'accès : $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingAccess = false;
        });
      }
    }
  }

  String _getApiUrl() {
    switch (_selectedRole.toLowerCase()) {
      case 'censeur':
        return '${ApiConfig.baseUrl}/api/utilisateurs/censeurs/';
      case 'caissier':
        return '${ApiConfig.baseUrl}/api/utilisateurs/caissiers/';
      default:
        return '${ApiConfig.baseUrl}/api/utilisateurs/censeurs/';
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime(1950),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateNaissanceController.text =
            "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      });
      print('📅 [DATE SELECTED] Date de naissance: ${_dateNaissanceController.text}');
    }
  }

  Future<void> _selectDateEmbauche(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDateEmbauche) {
      setState(() {
        _selectedDateEmbauche = picked;
        _dateEmbaucheController.text =
            "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      });
      print('📅 [DATE SELECTED] Date d\'embauche: ${_dateEmbaucheController.text}');
    }
  }

  Future<void> _createUser() async {
    print('\n🚀 [CREATE USER] Starting user creation process...');
    
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      print('❌ [VALIDATION] Form validation failed');
      _showError('Formulaire invalide');
      return;
    }

    print('✅ [VALIDATION] Form is valid');

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final headers = AuthService.authHeaders;
      print('📋 [HEADERS] $headers');

      // Préparation des données selon le modèle Django
      final requestBody = <String, dynamic>{
        'email': _emailController.text.trim(),
        'nom': _nomController.text.trim(),
        'prenom': _prenomController.text.trim(),
        'role': _selectedRole.toLowerCase(),
        'genre': _selectedGenre,
      };

      // Ajouter le téléphone s'il est fourni
      if (_telephoneController.text.trim().isNotEmpty) {
        requestBody['telephone'] = _telephoneController.text.trim();
      }

      // Ajouter la date de naissance si sélectionnée (format ISO)
      if (_selectedDate != null) {
        requestBody['date_naissance'] =
            "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}";
        print('📅 [DATE_NAISSANCE] ${requestBody['date_naissance']}');
      }

      // CRITIQUE: Ajouter date_embauche pour censeur, caissier (requis dans le modèle)
      if (_selectedRole.toLowerCase() == 'censeur' || 
          _selectedRole.toLowerCase() == 'caissier') {
        if (_selectedDateEmbauche != null) {
          requestBody['date_embauche'] =
              "${_selectedDateEmbauche!.year}-${_selectedDateEmbauche!.month.toString().padLeft(2, '0')}-${_selectedDateEmbauche!.day.toString().padLeft(2, '0')}";
          print('📅 [DATE_EMBAUCHE] ${requestBody['date_embauche']}');
        } else {
          // Date par défaut si non fournie
          final today = DateTime.now();
          requestBody['date_embauche'] =
              "${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}";
          print('📅 [DATE_EMBAUCHE] Default: ${requestBody['date_embauche']}');
        }

        // CRITIQUE: Ajouter etablissement_id (requis pour Censeur et Caissier)
        // Récupérer l'etablissement_id depuis AuthService ou userInfo
        final userInfo = AuthService.userInfo;
        if (userInfo != null && userInfo.containsKey('etablissement_id')) {
          requestBody['etablissement'] = userInfo['etablissement_id'];
          print('🏢 [ETABLISSEMENT] ID: ${requestBody['etablissement']}');
        } else {
          print('⚠️ [WARNING] etablissement_id not found in userInfo');
          print('📋 [USERINFO] $userInfo');
        }
      }

      final apiUrl = _getApiUrl();
      print('🌐 [API URL] $apiUrl');
      print('📦 [REQUEST BODY] ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: headers,
        body: jsonEncode(requestBody),
      );

      print('📡 [RESPONSE] Status Code: ${response.statusCode}');
      print('📡 [RESPONSE] Body: ${response.body}');

      if (response.statusCode == 201) {
        print('✅ [SUCCESS] User created successfully');
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Compte ${_selectedRole.toLowerCase()} créé avec succès',
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          );

          // Réinitialiser le formulaire
          final currentFormState = _formKey.currentState;
          currentFormState?.reset();

          
          _nomController.clear();
          _prenomController.clear();
          _emailController.clear();
          _telephoneController.clear();
          _dateNaissanceController.clear();
          _dateEmbaucheController.clear();

          setState(() {
            _selectedRole = 'censeur';
            _selectedGenre = 'M';
            _selectedDate = null;
            _selectedDateEmbauche = null;
            _isLoading = false;
          });
        }
      } else {
        print('❌ [ERROR] Request failed with status ${response.statusCode}');
        
        String errorMessage = 'Erreur API: ${response.statusCode}';

        try {
          final errorBody = jsonDecode(response.body);
          print('📋 [ERROR BODY] $errorBody');
          
          if (errorBody is Map<String, dynamic>) {
            // Construire un message d'erreur détaillé
            List<String> errors = [];
            
            errorBody.forEach((key, value) {
              if (value is List && value.isNotEmpty) {
                errors.add('$key: ${value.first}');
              } else if (value is String) {
                errors.add('$key: $value');
              }
            });

            if (errors.isNotEmpty) {
              errorMessage = errors.join('\n');
            } else if (errorBody.containsKey('detail')) {
              errorMessage = errorBody['detail'];
            }
          }
        } catch (jsonError) {
          print('❌ [JSON ERROR] Failed to parse error body: $jsonError');
        }

        setState(() {
          _error = errorMessage;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ [EXCEPTION] $e');
      setState(() {
        _error = 'Erreur de connexion: $e';
        _isLoading = false;
      });
    }
  }

  void _showError(String message) {
    print('⚠️ [SHOW ERROR] $message');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red[400],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    bool obscure = false,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    Widget? suffixIcon,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      readOnly: readOnly,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Colors.blue, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        suffixIcon: suffixIcon,
      ),
      validator: validator,
    );
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _dateNaissanceController.dispose();
    _dateEmbaucheController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAccess) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'Vérification de l\'accès...',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null && _isCheckingAccess) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red[600], fontSize: 16),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _checkAccess,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color.fromARGB(255, 67, 115, 255),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 67, 115, 255),
        foregroundColor: Colors.white,
        title: const Text('Gestion des Utilisateurs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              AuthService.clearTokens();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const ChefLogin()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: _isLoading
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Création du compte...',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ],
                ),
              )
            : Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Créer un nouveau compte',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Sélection du rôle
                            DropdownButtonFormField<String>(
                              value: _selectedRole,
                              decoration: InputDecoration(
                                labelText: 'Rôle *',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem<String>(
                                  value: 'censeur',
                                  child: Text('Censeur'),
                                ),
                                DropdownMenuItem<String>(
                                  value: 'caissier',
                                  child: Text('Caissier'),
                                ),
                              ],
                              onChanged: (String? value) {
                                if (value != null) {
                                  setState(() {
                                    _selectedRole = value;
                                  });
                                }
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez sélectionner un rôle';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Nom et Prénom
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextField(
                                    controller: _nomController,
                                    label: 'Nom *',
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Veuillez entrer le nom';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildTextField(
                                    controller: _prenomController,
                                    label: 'Prénom *',
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Veuillez entrer le prénom';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Email
                            _buildTextField(
                              controller: _emailController,
                              label: 'Email *',
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez entrer l\'email';
                                }
                                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                                    .hasMatch(value)) {
                                  return 'Veuillez entrer un email valide';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Téléphone et Genre
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextField(
                                    controller: _telephoneController,
                                    label: 'Téléphone',
                                    keyboardType: TextInputType.phone,
                                    validator: (value) {
                                      if (value != null && value.isNotEmpty) {
                                        if (!RegExp(r'^\+?\d{8,15}$')
                                            .hasMatch(value)) {
                                          return 'Veuillez entrer un numéro valide';
                                        }
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    value: _selectedGenre,
                                    decoration: InputDecoration(
                                      labelText: 'Genre',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    items: const [
                                      DropdownMenuItem<String>(
                                        value: 'M',
                                        child: Text('Masculin'),
                                      ),
                                      DropdownMenuItem<String>(
                                        value: 'F',
                                        child: Text('Féminin'),
                                      ),
                                    ],
                                    onChanged: (String? value) {
                                      if (value != null) {
                                        setState(() {
                                          _selectedGenre = value;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Date de naissance
                            _buildTextField(
                              controller: _dateNaissanceController,
                              label: 'Date de naissance',
                              readOnly: true,
                              onTap: () => _selectDate(context),
                              suffixIcon: const Icon(Icons.calendar_today),
                            ),
                            const SizedBox(height: 16),

                            // Date d'embauche (pour censeur et caissier)
                            if (_selectedRole == 'censeur' ||
                                _selectedRole == 'caissier') ...[
                              _buildTextField(
                                controller: _dateEmbaucheController,
                                label: 'Date d\'embauche *',
                                readOnly: true,
                                onTap: () => _selectDateEmbauche(context),
                                suffixIcon: const Icon(Icons.calendar_today),
                                validator: (value) {
                                  if (_selectedRole == 'censeur' ||
                                      _selectedRole == 'caissier') {
                                    if (value == null || value.isEmpty) {
                                      return 'La date d\'embauche est requise';
                                    }
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Mot de passe
                           

                            // Bouton de création
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _createUser,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      Color.fromARGB(255, 67, 115, 255),
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            Colors.white,
                                          ),
                                        ),
                                      )
                                    : const Text(
                                        'Créer le compte',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),

                            // Affichage des erreurs
                            if (_error != null && !_isCheckingAccess) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.red[50],
                                  border: Border.all(color: Colors.red[200]!),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      color: Colors.red[600],
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: TextStyle(
                                          color: Colors.red[600],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Section pour la liste des utilisateurs
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Liste des utilisateurs',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Center(
                              child: Text(
                                'Liste des utilisateurs à venir...',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}