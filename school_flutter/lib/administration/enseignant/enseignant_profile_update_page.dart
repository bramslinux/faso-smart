import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:file_picker/file_picker.dart';

class EnseignantProfileUpdatePage extends StatefulWidget {
  const EnseignantProfileUpdatePage({super.key});

  @override
  State<EnseignantProfileUpdatePage> createState() => _EnseignantProfileUpdatePageState();
}

class _EnseignantProfileUpdatePageState extends State<EnseignantProfileUpdatePage> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _dateNaissanceController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedGenre = 'M';
  DateTime? _selectedDate;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _showPasswordSection = false;
  String? _error;
  int? _enseignantId;
  File? _gradeFile;
  String? _gradeFileName;
  String? _currentGradeUrl;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _dateNaissanceController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    print('\n📥 [LOAD PROFILE] Chargement du profil utilisateur...');
    setState(() => _isLoading = true);

    try {
      // Charger les tokens
      await AuthService.loadTokens();
      
      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }

      final userInfo = AuthService.userInfo;
      print('📋 [USER INFO] $userInfo');

      if (userInfo != null) {
        // Récupérer l'ID de l'enseignant
        _enseignantId = userInfo['user_id'] ?? userInfo['id'];
        
        // Remplir les champs avec les données existantes
        setState(() {
          _nomController.text = userInfo['nom'] ?? '';
          _prenomController.text = userInfo['prenom'] ?? '';
          _emailController.text = userInfo['email'] ?? '';
          _telephoneController.text = userInfo['telephone'] ?? '';
          _selectedGenre = userInfo['genre'] ?? 'M';
          _currentGradeUrl = userInfo['grade'];
          
          if (userInfo['date_naissance'] != null) {
            try {
              _selectedDate = DateTime.parse(userInfo['date_naissance']);
              _dateNaissanceController.text =
                  "${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}";
            } catch (e) {
              print('⚠ [DATE ERROR] Erreur parsing date: $e');
            }
          }
        });
        print('✅ [PROFILE LOADED] Profil chargé avec succès');
      }
    } catch (e) {
      print('❌ [ERROR] Erreur chargement profil: $e');
      _showError('Erreur lors du chargement du profil');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().subtract(const Duration(days: 365 * 25)),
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

  Future<void> _pickGradeFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result != null) {
        setState(() {
          _gradeFile = File(result.files.single.path!);
          _gradeFileName = result.files.single.name;
        });
        print('📄 [FILE SELECTED] ${result.files.single.name}');
      }
    } catch (e) {
      print('❌ [FILE PICKER ERROR] $e');
      _showError('Erreur lors de la sélection du fichier');
    }
  }

  Future<void> _updateProfile() async {
    print('\n🔄 [UPDATE PROFILE] Début de la mise à jour...');
    
    if (!_formKey.currentState!.validate()) {
      print('❌ [VALIDATION] Formulaire invalide');
      _showError('Veuillez corriger les erreurs du formulaire');
      return;
    }

    // Validation des mots de passe si la section est affichée
    if (_showPasswordSection) {
      if (_currentPasswordController.text.isEmpty) {
        _showError('Veuillez entrer votre mot de passe actuel');
        return;
      }
      if (_newPasswordController.text.isEmpty) {
        _showError('Veuillez entrer un nouveau mot de passe');
        return;
      }
      if (_newPasswordController.text != _confirmPasswordController.text) {
        _showError('Les mots de passe ne correspondent pas');
        return;
      }
      if (_newPasswordController.text.length < 8) {
        _showError('Le mot de passe doit contenir au moins 8 caractères');
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }

      if (_enseignantId == null) {
        _showError('ID utilisateur introuvable');
        return;
      }

      // Construction de l'URL sans double slash
      String baseUrl = ApiConfig.baseUrl;
      if (baseUrl.endsWith('/')) {
        baseUrl = baseUrl.substring(0, baseUrl.length - 1);
      }
      
      final apiUrl = '$baseUrl/api/utilisateurs/enseignants/$_enseignantId/';
      print('🌐 [API URL] $apiUrl');

      // Créer une requête multipart si un fichier est sélectionné
      var request = http.MultipartRequest('PATCH', Uri.parse(apiUrl));
      
      // Ajouter les headers
      request.headers.addAll({
        'Authorization': 'Bearer $token',
      });

      // Ajouter les champs de texte
      request.fields['nom'] = _nomController.text.trim();
      request.fields['prenom'] = _prenomController.text.trim();
      request.fields['email'] = _emailController.text.trim();
      request.fields['genre'] = _selectedGenre;

      // Ajouter le téléphone s'il est fourni
      if (_telephoneController.text.trim().isNotEmpty) {
        request.fields['telephone'] = _telephoneController.text.trim();
      }

      // Ajouter la date de naissance si sélectionnée
      if (_selectedDate != null) {
        request.fields['date_naissance'] =
            "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}";
      }

      // Ajouter les mots de passe si la section est affichée
      if (_showPasswordSection && _newPasswordController.text.isNotEmpty) {
        request.fields['current_password'] = _currentPasswordController.text;
        request.fields['new_password'] = _newPasswordController.text;
      }

      // Ajouter le fichier grade s'il est sélectionné
      if (_gradeFile != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'grade',
            _gradeFile!.path,
          ),
        );
        print('📎 [FILE ATTACHED] ${_gradeFile!.path}');
      }

      print('📦 [REQUEST FIELDS] ${request.fields}');

      // Envoyer la requête
      final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);

      print('📡 [RESPONSE] Status Code: ${response.statusCode}');
      print('📡 [RESPONSE] Body: ${response.body}');

      if (response.statusCode == 200) {
        print('✅ [SUCCESS] Profil mis à jour avec succès');
        
        // Mettre à jour les informations locales
        final updatedData = jsonDecode(response.body);
        await AuthService.updateUserInfo(updatedData);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Profil mis à jour avec succès'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          );

          // Réinitialiser les champs de mot de passe et le fichier
          _currentPasswordController.clear();
          _newPasswordController.clear();
          _confirmPasswordController.clear();
          
          setState(() {
            _showPasswordSection = false;
            _isSubmitting = false;
            _gradeFile = null;
            _gradeFileName = null;
            _currentGradeUrl = updatedData['grade'];
          });
        }
      } else if (response.statusCode == 401) {
        // Tentative de rafraîchissement du token
        bool refreshed = await AuthService.refreshAccesToken();
        if (refreshed) {
          // Réessayer la requête
          return _updateProfile();
        } else {
          _showError('Session expirée. Veuillez vous reconnecter.');
        }
      } else {
        print('❌ [ERROR] Échec mise à jour: ${response.statusCode}');
        _handleErrorResponse(response);
      }
    } on TimeoutException catch (e) {
      print('⏱ [TIMEOUT] $e');
      _showError('Délai d\'attente dépassé');
      setState(() => _isSubmitting = false);
    } catch (e) {
      print('❌ [EXCEPTION] $e');
      setState(() {
        _error = 'Erreur de connexion: $e';
      });
      _showError('Erreur de connexion: $e');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _handleErrorResponse(http.Response response) {
    String errorMessage = 'Erreur lors de la mise à jour';
    
    try {
      final errorBody = jsonDecode(response.body);
      print('📋 [ERROR BODY] $errorBody');
      
      if (errorBody is Map<String, dynamic>) {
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
    } catch (e) {
      print('❌ [JSON ERROR] $e');
    }

    setState(() => _error = errorMessage);
    _showError(errorMessage);
  }

  void _showError(String message) {
    print('⚠ [SHOW ERROR] $message');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red[400],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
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
          borderSide: BorderSide(color: Color(0xFF4A90E2), width: 2),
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
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Mon Profil'),
          backgroundColor: const Color(0xFF4A90E2),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: Color(0xFF4A90E2),
              ),
              SizedBox(height: 16),
              Text('Chargement du profil...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon Profil'),
        backgroundColor: const Color(0xFF4A90E2),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête avec avatar
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: const Color(0xFF4A90E2),
                        child: Text(
                          '${_prenomController.text.isNotEmpty ? _prenomController.text[0].toUpperCase() : ''}${_nomController.text.isNotEmpty ? _nomController.text[0].toUpperCase() : ''}',
                          style: const TextStyle(
                            fontSize: 32,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mise à jour du profil',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Modifiez vos informations personnelles',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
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

              // Informations personnelles
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.person, color: Colors.grey[700]),
                          const SizedBox(width: 8),
                          const Text(
                            'Informations personnelles',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _nomController,
                        label: 'Nom *',
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Le nom est obligatoire'
                                : null,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _prenomController,
                        label: 'Prénom *',
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Le prénom est obligatoire'
                                : null,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _selectedGenre,
                        decoration: InputDecoration(
                          labelText: 'Genre *',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.person_outline),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'M', child: Text('Masculin')),
                          DropdownMenuItem(value: 'F', child: Text('Féminin')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedGenre = value);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _dateNaissanceController,
                        label: 'Date de naissance',
                        readOnly: true,
                        onTap: () => _selectDate(context),
                        suffixIcon: const Icon(Icons.calendar_today),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Coordonnées
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.contact_mail, color: Colors.grey[700]),
                          const SizedBox(width: 8),
                          const Text(
                            'Coordonnées',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _emailController,
                        label: 'Email *',
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'L\'email est obligatoire';
                          }
                          if (!value.contains('@')) {
                            return 'Email invalide';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _telephoneController,
                        label: 'Téléphone',
                        keyboardType: TextInputType.phone,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Diplôme/Grade
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.school, color: Colors.grey[700]),
                          const SizedBox(width: 8),
                          const Text(
                            'Diplôme',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_currentGradeUrl != null && _gradeFile == null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.green[300]!),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green[700]),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Diplôme déjà enregistré',
                                  style: TextStyle(color: Colors.green[700]),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_gradeFile != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue[300]!),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.attach_file, color: Colors.blue[700]),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _gradeFileName ?? 'Fichier sélectionné',
                                  style: TextStyle(color: Colors.blue[700]),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, color: Colors.red),
                                onPressed: () {
                                  setState(() {
                                    _gradeFile = null;
                                    _gradeFileName = null;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _pickGradeFile,
                          icon: const Icon(Icons.upload_file),
                          label: Text(
                            _gradeFile != null
                                ? 'Changer le diplôme'
                                : _currentGradeUrl != null
                                    ? 'Remplacer le diplôme'
                                    : 'Télécharger le diplôme',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF4A90E2),
                            side: const BorderSide(color: Color(0xFF4A90E2)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, 
                              size: 16, 
                              color: Colors.grey[700]
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Formats acceptés: PDF, JPG, PNG',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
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

              // Section Mot de passe
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.lock, color: Colors.grey[700]),
                              const SizedBox(width: 8),
                              const Text(
                                'Changer le mot de passe',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: _showPasswordSection,
                            activeColor: const Color(0xFF4A90E2),
                            onChanged: (value) {
                              setState(() {
                                _showPasswordSection = value;
                                if (!value) {
                                  _currentPasswordController.clear();
                                  _newPasswordController.clear();
                                  _confirmPasswordController.clear();
                                }
                              });
                            },
                          ),
                        ],
                      ),
                      if (_showPasswordSection) ...[
                        const SizedBox(height: 16),
                        _buildTextField(
                          controller: _currentPasswordController,
                          label: 'Mot de passe actuel *',
                          obscure: true,
                          suffixIcon: const Icon(Icons.visibility_off),
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          controller: _newPasswordController,
                          label: 'Nouveau mot de passe *',
                          obscure: true,
                          suffixIcon: const Icon(Icons.visibility_off),
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          controller: _confirmPasswordController,
                          label: 'Confirmer le mot de passe *',
                          obscure: true,
                          suffixIcon: const Icon(Icons.visibility_off),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline, 
                                size: 16, 
                                color: Colors.blue[700]
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Le mot de passe doit contenir au moins 8 caractères',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.blue[700],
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

              // Bouton de mise à jour
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _updateProfile,
                  icon: _isSubmitting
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
                        ? 'Mise à jour en cours...'
                        : 'Mettre à jour le profil',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4A90E2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                ),
              ),

              // Message d'erreur
              if (_error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red[700]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(color: Colors.red[700]),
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
    );
  }
}