import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/config/api_config.dart';

class ChefEtablissementProfileUpdatePage extends StatefulWidget {
  const ChefEtablissementProfileUpdatePage({super.key});

  @override
  State<ChefEtablissementProfileUpdatePage> createState() =>
      _ChefEtablissementProfileUpdatePageState();
}

class _ChefEtablissementProfileUpdatePageState
    extends State<ChefEtablissementProfileUpdatePage> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _dateNaissanceController = TextEditingController();
  final _dateNominationController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedGenre = 'M';
  DateTime? _selectedDateNaissance;
  DateTime? _selectedDateNomination;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _showPasswordSection = false;
  String? _error;
  int? _chefId;
  String? _etablissementNom;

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
    _dateNominationController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    print('\n📥 [LOAD PROFILE] Chargement du profil Chef d\'Établissement...');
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
        // Récupérer l'ID du chef
        _chefId = userInfo['user_id'] ?? userInfo['id'];
        _etablissementNom = userInfo['etablissement_nom'] ?? 
                           userInfo['etablissement']?.toString();

        // Remplir les champs avec les données existantes
        setState(() {
          _nomController.text = userInfo['nom'] ?? '';
          _prenomController.text = userInfo['prenom'] ?? '';
          _emailController.text = userInfo['email'] ?? '';
          _telephoneController.text = userInfo['telephone'] ?? '';
          _selectedGenre = userInfo['genre'] ?? 'M';

          // Date de naissance
          if (userInfo['date_naissance'] != null) {
            try {
              _selectedDateNaissance = DateTime.parse(userInfo['date_naissance']);
              _dateNaissanceController.text =
                  "${_selectedDateNaissance!.day.toString().padLeft(2, '0')}/${_selectedDateNaissance!.month.toString().padLeft(2, '0')}/${_selectedDateNaissance!.year}";
            } catch (e) {
              print('⚠️ [DATE ERROR] Erreur parsing date naissance: $e');
            }
          }

          // Date de nomination
          if (userInfo['date_nomination'] != null) {
            try {
              _selectedDateNomination = DateTime.parse(userInfo['date_nomination']);
              _dateNominationController.text =
                  "${_selectedDateNomination!.day.toString().padLeft(2, '0')}/${_selectedDateNomination!.month.toString().padLeft(2, '0')}/${_selectedDateNomination!.year}";
            } catch (e) {
              print('⚠️ [DATE ERROR] Erreur parsing date nomination: $e');
            }
          }
        });
        print('✅ [PROFILE LOADED] Profil Chef chargé avec succès');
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

  Future<void> _selectDate(BuildContext context, bool isNaissance) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isNaissance
          ? (_selectedDateNaissance ??
              DateTime.now().subtract(const Duration(days: 365 * 30)))
          : (_selectedDateNomination ?? DateTime.now()),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        if (isNaissance) {
          _selectedDateNaissance = picked;
          _dateNaissanceController.text =
              "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
          print('📅 [DATE SELECTED] Date de naissance: ${_dateNaissanceController.text}');
        } else {
          _selectedDateNomination = picked;
          _dateNominationController.text =
              "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
          print('📅 [DATE SELECTED] Date de nomination: ${_dateNominationController.text}');
        }
      });
    }
  }

  Future<void> _updateProfile() async {
    print('\n🔄 [UPDATE PROFILE] Début de la mise à jour Chef...');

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

      if (_chefId == null) {
        _showError('ID utilisateur introuvable');
        return;
      }

      // Préparer les données de mise à jour
      final requestBody = <String, dynamic>{
        'nom': _nomController.text.trim(),
        'prenom': _prenomController.text.trim(),
        'email': _emailController.text.trim(),
        'genre': _selectedGenre,
      };

      // Ajouter le téléphone s'il est fourni
      if (_telephoneController.text.trim().isNotEmpty) {
        requestBody['telephone'] = _telephoneController.text.trim();
      }

      // Ajouter la date de naissance si sélectionnée
      if (_selectedDateNaissance != null) {
        requestBody['date_naissance'] =
            "${_selectedDateNaissance!.year}-${_selectedDateNaissance!.month.toString().padLeft(2, '0')}-${_selectedDateNaissance!.day.toString().padLeft(2, '0')}";
      }

      // Ajouter la date de nomination si sélectionnée
      if (_selectedDateNomination != null) {
        requestBody['date_nomination'] =
            "${_selectedDateNomination!.year}-${_selectedDateNomination!.month.toString().padLeft(2, '0')}-${_selectedDateNomination!.day.toString().padLeft(2, '0')}";
      }

      // Ajouter les mots de passe si la section est affichée
      if (_showPasswordSection && _newPasswordController.text.isNotEmpty) {
        requestBody['current_password'] = _currentPasswordController.text;
        requestBody['new_password'] = _newPasswordController.text;
      }

      final apiUrl =
          '${ApiConfig.baseUrl}/api/utilisateurs/chefs-etablissement/$_chefId/';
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
        print('✅ [SUCCESS] Profil Chef mis à jour avec succès');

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

          // Réinitialiser les champs de mot de passe
          _currentPasswordController.clear();
          _newPasswordController.clear();
          _confirmPasswordController.clear();

          setState(() {
            _showPasswordSection = false;
            _isSubmitting = false;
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
        print('❌ [ERROR] Échec mise à jour Chef: ${response.statusCode}');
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
          borderSide: BorderSide(color:Color.fromARGB(255, 67, 115, 255), width: 2),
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
          backgroundColor:Color.fromARGB(255, 67, 115, 255),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: Color.fromARGB(255, 67, 115, 255),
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
        backgroundColor: Color.fromARGB(255, 67, 115, 255),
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
              // En-tête avec avatar et établissement
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color.fromARGB(255, 67, 115, 255),Color.fromARGB(255, 67, 115, 255),],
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
                              backgroundColor: Color.fromARGB(255, 67, 115, 255),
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
                                  'Chef d\'Établissement',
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
                                if (_etablissementNom != null) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.school,
                                        size: 16,
                                        color: Colors.white70,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          _etablissementNom!,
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
                              'Modifier mes informations',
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
                              color: const Color(0xFF2E7D32).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Color(0xFF2E7D32),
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
                        onTap: () => _selectDate(context, true),
                        suffixIcon: const Icon(Icons.calendar_today),
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _dateNominationController,
                        label: 'Date de nomination',
                        readOnly: true,
                        onTap: () => _selectDate(context, false),
                        suffixIcon: const Icon(Icons.event),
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
                              color:Color.fromARGB(255, 67, 115, 255).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.contact_mail,
                              color: Color.fromARGB(255, 67, 115, 255),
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
                                  color: Color.fromARGB(255, 67, 115, 255)
                                      .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.lock,
                                  color: const Color(0xFF4373FF),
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
                            activeColor: Color.fromARGB(255, 67, 115, 255),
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
                            color: Colors.amber[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.amber[200]!),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline,
                                  size: 20, color: Colors.amber[900]),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Le mot de passe doit contenir au moins 8 caractères',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.amber[900],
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
                        : 'Mettre à jour le profil',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(255, 67, 115, 255),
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
                      Icon(Icons.error_outline,
                          color: Colors.red[700]),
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