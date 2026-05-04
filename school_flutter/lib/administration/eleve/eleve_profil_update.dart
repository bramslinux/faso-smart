import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/config/api_config.dart';

class EleveProfileUpdatePage extends StatefulWidget {
  const EleveProfileUpdatePage({super.key});

  @override
  State<EleveProfileUpdatePage> createState() => _EleveProfileUpdatePageState();
}

class _EleveProfileUpdatePageState extends State<EleveProfileUpdatePage> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _dateNaissanceController = TextEditingController();
  final _lieuNaissanceController = TextEditingController();
  final _adresseController = TextEditingController();
  final _nomPereController = TextEditingController();
  final _telephonePereController = TextEditingController();
  final _nomMereController = TextEditingController();
  final _telephoneMereController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedGenre = 'M';
  DateTime? _selectedDateNaissance;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _showPasswordSection = false;
  bool _showParentsSection = false;
  String? _error;
  int? _eleveId;
  String? _classeNom;
  String? _matricule;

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
    _lieuNaissanceController.dispose();
    _adresseController.dispose();
    _nomPereController.dispose();
    _telephonePereController.dispose();
    _nomMereController.dispose();
    _telephoneMereController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    print('\n📥 [LOAD PROFILE] Chargement du profil Élève...');
    setState(() => _isLoading = true);

    try {
      await AuthService.loadTokens();

      final token = AuthService.accessToken;
      if (token == null) {
        _showError('Token d\'authentification manquant');
        return;
      }

      final userInfo = AuthService.userInfo;
      print('📋 [USER INFO] $userInfo');

      if (userInfo != null) {
        _eleveId = userInfo['user_id'] ?? userInfo['id'];
        _classeNom = userInfo['classe_nom'] ?? userInfo['classe']?.toString();
        _matricule = userInfo['matricule'];

        setState(() {
          _nomController.text = userInfo['nom'] ?? '';
          _prenomController.text = userInfo['prenom'] ?? '';
          _emailController.text = userInfo['email'] ?? '';
          _telephoneController.text = userInfo['telephone'] ?? '';
          _selectedGenre = userInfo['genre'] ?? 'M';
          _lieuNaissanceController.text = userInfo['lieu_naissance'] ?? '';
          _adresseController.text = userInfo['adresse'] ?? '';
          
          // Informations parents
          _nomPereController.text = userInfo['nom_pere'] ?? '';
          _telephonePereController.text = userInfo['telephone_pere'] ?? '';
          _nomMereController.text = userInfo['nom_mere'] ?? '';
          _telephoneMereController.text = userInfo['telephone_mere'] ?? '';

          if (userInfo['date_naissance'] != null) {
            try {
              _selectedDateNaissance = DateTime.parse(userInfo['date_naissance']);
              _dateNaissanceController.text =
                  "${_selectedDateNaissance!.day.toString().padLeft(2, '0')}/${_selectedDateNaissance!.month.toString().padLeft(2, '0')}/${_selectedDateNaissance!.year}";
            } catch (e) {
              print('⚠️ [DATE ERROR] Erreur parsing date: $e');
            }
          }
        });
        print('✅ [PROFILE LOADED] Profil Élève chargé avec succès');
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
      initialDate: _selectedDateNaissance ??
          DateTime.now().subtract(const Duration(days: 365 * 10)),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null && picked != _selectedDateNaissance) {
      setState(() {
        _selectedDateNaissance = picked;
        _dateNaissanceController.text =
            "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      });
      print('📅 [DATE SELECTED] Date de naissance: ${_dateNaissanceController.text}');
    }
  }

  Future<void> _updateProfile() async {
    print('\n🔄 [UPDATE PROFILE] Début de la mise à jour Élève...');

    if (!_formKey.currentState!.validate()) {
      print('❌ [VALIDATION] Formulaire invalide');
      _showError('Veuillez corriger les erreurs du formulaire');
      return;
    }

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

      if (_eleveId == null) {
        _showError('ID utilisateur introuvable');
        return;
      }

      final requestBody = <String, dynamic>{
        'nom': _nomController.text.trim(),
        'prenom': _prenomController.text.trim(),
        'email': _emailController.text.trim(),
        'genre': _selectedGenre,
      };

      if (_telephoneController.text.trim().isNotEmpty) {
        requestBody['telephone'] = _telephoneController.text.trim();
      }

      if (_lieuNaissanceController.text.trim().isNotEmpty) {
        requestBody['lieu_naissance'] = _lieuNaissanceController.text.trim();
      }

      if (_adresseController.text.trim().isNotEmpty) {
        requestBody['adresse'] = _adresseController.text.trim();
      }

      if (_selectedDateNaissance != null) {
        requestBody['date_naissance'] =
            "${_selectedDateNaissance!.year}-${_selectedDateNaissance!.month.toString().padLeft(2, '0')}-${_selectedDateNaissance!.day.toString().padLeft(2, '0')}";
      }

      // Informations parents
      if (_nomPereController.text.trim().isNotEmpty) {
        requestBody['nom_pere'] = _nomPereController.text.trim();
      }
      if (_telephonePereController.text.trim().isNotEmpty) {
        requestBody['telephone_pere'] = _telephonePereController.text.trim();
      }
      if (_nomMereController.text.trim().isNotEmpty) {
        requestBody['nom_mere'] = _nomMereController.text.trim();
      }
      if (_telephoneMereController.text.trim().isNotEmpty) {
        requestBody['telephone_mere'] = _telephoneMereController.text.trim();
      }

      if (_showPasswordSection && _newPasswordController.text.isNotEmpty) {
        requestBody['current_password'] = _currentPasswordController.text;
        requestBody['new_password'] = _newPasswordController.text;
      }

      final apiUrl = '${ApiConfig.baseUrl}/api/utilisateurs/eleves/$_eleveId/';
      print('🌐 [API URL] $apiUrl');
      print('📦 [REQUEST BODY] ${jsonEncode(requestBody)}');

      final response = await http
          .patch(
            Uri.parse(apiUrl),
            headers: AuthService.authHeaders,
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      print('📡 [RESPONSE] Status Code: ${response.statusCode}');
      print('📡 [RESPONSE] Body: ${response.body}');

      if (response.statusCode == 200) {
        print('✅ [SUCCESS] Profil Élève mis à jour avec succès');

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

          _currentPasswordController.clear();
          _newPasswordController.clear();
          _confirmPasswordController.clear();

          setState(() {
            _showPasswordSection = false;
            _isSubmitting = false;
          });
        }
      } else if (response.statusCode == 401) {
        bool refreshed = await AuthService.refreshAccesToken();
        if (refreshed) {
          return _updateProfile();
        } else {
          _showError('Session expirée. Veuillez vous reconnecter.');
        }
      } else {
        print('❌ [ERROR] Échec mise à jour Élève: ${response.statusCode}');
        _handleErrorResponse(response);
      }
    } on TimeoutException catch (e) {
      print('⏱️ [TIMEOUT] $e');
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
    print('⚠️ [SHOW ERROR] $message');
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
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      readOnly: readOnly,
      onTap: onTap,
      maxLines: maxLines,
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
          borderSide: BorderSide(color: Color(0xFF1976D2), width: 2),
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
          backgroundColor: const Color(0xFF1976D2),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: Color(0xFF1976D2),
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
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête avec avatar et informations scolaires
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1976D2), Color(0xFF42A5F5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 45,
                            backgroundColor: Colors.white,
                            child: CircleAvatar(
                              radius: 42,
                              backgroundColor: const Color(0xFF0D47A1),
                              child: Text(
                                '${_prenomController.text.isNotEmpty ? _prenomController.text[0].toUpperCase() : ''}${_nomController.text.isNotEmpty ? _nomController.text[0].toUpperCase() : ''}',
                                style: const TextStyle(
                                  fontSize: 32,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Élève',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_prenomController.text} ${_nomController.text}',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (_matricule != null) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.badge,
                                        size: 16,
                                        color: Colors.white70,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Matricule: $_matricule',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (_classeNom != null) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.class_,
                                        size: 16,
                                        color: Colors.white70,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          'Classe: $_classeNom',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.white70,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.edit,
                              size: 16,
                              color: Colors.white,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Mettre à jour mes informations',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Informations personnelles
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1976D2).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Color(0xFF1976D2),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Informations personnelles',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        controller: _nomController,
                        label: 'Nom *',
                        validator: (value) => value == null ||
                                value.trim().isEmpty
                            ? 'Le nom est obligatoire'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _prenomController,
                        label: 'Prénom *',
                        validator: (value) => value == null ||
                                value.trim().isEmpty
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
                          DropdownMenuItem(
                              value: 'M', child: Text('Masculin')),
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
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _lieuNaissanceController,
                        label: 'Lieu de naissance',
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _adresseController,
                        label: 'Adresse',
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Coordonnées
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1976D2).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.contact_mail,
                              color: Color(0xFF1976D2),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Coordonnées',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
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

              // Section Parents (repliable)
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () {
                          setState(() {
                            _showParentsSection = !_showParentsSection;
                          });
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1976D2)
                                        .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.family_restroom,
                                    color: Color(0xFF1976D2),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Text(
                                  'Informations des parents',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Icon(
                              _showParentsSection
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              color: Colors.grey[600],
                            ),
                          ],
                        ),
                      ),
                      if (_showParentsSection) ...[
                        const SizedBox(height: 20),
                        const Text(
                          'Père',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1976D2),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _nomPereController,
                          label: 'Nom du père',
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          controller: _telephonePereController,
                          label: 'Téléphone du père',
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 20),
                        const Divider(),
                        const SizedBox(height: 20),
                        const Text(
                          'Mère',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1976D2),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _nomMereController,
                          label: 'Nom de la mère',
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          controller: _telephoneMereController,
                          label: 'Téléphone de la mère',
                          keyboardType: TextInputType.phone,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Section Mot de passe
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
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
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1976D2)
                                      .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.lock,
                                  color: Color(0xFF1976D2),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Sécurité',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: _showPasswordSection,
                            activeColor: const Color(0xFF1976D2),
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
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue[200]!),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline,
                                  size: 20, color: Colors.blue[700]),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Le mot de passe doit contenir au moins 8 caractères',
                                  style: TextStyle(
                                    fontSize: 13,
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
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _updateProfile,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Icon(Icons.save_rounded, size: 24),
                  label: Text(
                    _isSubmitting
                        ? 'Mise à jour en cours...'
                        : 'Mettre à jour mon profil',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1976D2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                  ),
                ),
              ),

              // Message d'erreur
              if (_error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red[300]!, width: 1.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.error_outline, color: Colors.red[700]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Colors.red[700],
                            fontSize: 14,
                            height: 1.4,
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
    );
  }
}