import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:school_flutter/administration/chef_etablissement/template_chef.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';


class TeacherRegisterScreen extends StatefulWidget {
  const TeacherRegisterScreen({super.key});

  @override
  State<TeacherRegisterScreen> createState() => _TeacherRegisterScreenState();
}

class _TeacherRegisterScreenState extends State<TeacherRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _dateNaissanceController = TextEditingController();
  DateTime? _dateNaissance;
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _roleController = TextEditingController(text: "enseignant");
  final _diplomeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final List<String> _genreOptions = ['M', 'F'];
  String? _selectedGenre;
  DateTime? _dateCreation;
  PlatformFile? _diplomeFile;
  bool _isLoading = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  String? _error;
  final String apiUrl = "${ApiConfig.baseUrl}/api/utilisateurs/enseignants/";

  @override
  void initState() {
    super.initState();
    final headers = AuthService.authHeaders; 
  }

  Future<void> _pickDiplome() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _diplomeFile = result.files.first;
        _diplomeController.text = _diplomeFile!.name;
      });
    }
  }

  Future<void> _register() async {
  if (!_formKey.currentState!.validate() || _dateCreation == null || _diplomeFile == null) {
    if (_dateCreation == null) {
      _showError("Veuillez sélectionner une date de création");
    }
    if (_diplomeFile == null) {
      _showError("Veuillez sélectionner un diplôme");
    }
    return;
  }

  if (_passwordController.text.trim() != _confirmPasswordController.text.trim()) {
    _showError('Les mots de passe ne correspondent pas');
    return;
  }

  setState(() {
    _isLoading = true;
    _error = null;
  });

  try {
    final headers = AuthService.authHeaders;
    var request = http.MultipartRequest('POST', Uri.parse(apiUrl));
    request.headers.addAll(headers);

    // Champs du formulaire
    request.fields['nom'] = _nomController.text.trim();
    request.fields['prenom'] = _prenomController.text.trim();
    request.fields['email'] = _emailController.text.trim();
    request.fields['password'] = _passwordController.text.trim();
    request.fields['role'] = _roleController.text.trim();
    request.fields['telephone'] = _telephoneController.text.trim();
    request.fields['genre'] = _selectedGenre ?? '';
    request.fields['date_naissance'] = _dateNaissanceController.text.trim();
    request.fields['date_creation'] = _dateCreation!.toIso8601String();

    // 🟢 🔄 CHANGEMENT ICI : gestion du fichier compatible Web + Mobile
    if (_diplomeFile != null) {
      if (_diplomeFile!.bytes != null) {
        // 🌐 Cas Flutter Web : on envoie à partir des bytes
        request.files.add(http.MultipartFile.fromBytes(
          'diplome',
          _diplomeFile!.bytes!,
          filename: _diplomeFile!.name,
        ));
      } else if (_diplomeFile!.path != null) {
        // 📱 Cas Mobile/Desktop : on envoie à partir du chemin du fichier
        request.files.add(await http.MultipartFile.fromPath(
          'diplome',
          _diplomeFile!.path!,
          filename: _diplomeFile!.name,
        ));
      } else {
        _showError("Fichier invalide");
        return;
      }
    }

    // Envoi de la requête
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    
    if (response.statusCode == 201) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Compte enseignant créé avec succès !'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
           Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const TemplateChefLogin(),
        ),
      );
          }
        });
      }
    } else {
      String errorMessage;
      try {
        final errorBody = jsonDecode(response.body);
        if (response.statusCode == 401) {
          errorMessage = 'Non autorisé. Veuillez vous connecter en tant qu\'administrateur.';
        } else if (errorBody['email'] != null) {
          if (errorBody['email'].toString().contains('already exists')) {
            errorMessage = 'Cet email est déjà utilisé';
          } else {
            errorMessage = errorBody['email'].toString();
          }
        } else if (errorBody['detail'] != null) {
          errorMessage = errorBody['detail'];
        } else if (errorBody['non_field_errors'] != null) {
          errorMessage = errorBody['non_field_errors'][0].toString();
        } else {
          errorMessage = 'Erreur API: ${response.statusCode}';
        }
      } catch (e) {
        errorMessage = 'Erreur de serveur: ${response.statusCode}';
      }

      setState(() {
        _error = errorMessage;
        _isLoading = false;
      });
    }
  } catch (e) {
    setState(() {
      _error = 'Erreur de connexion: $e';
      _isLoading = false;
    });
  }
}

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1980),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _dateCreation = picked;
        _dateNaissanceController.text =
            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red[600],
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
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    void Function()? onTap,
    bool readOnly = false,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      maxLines: maxLines,
      readOnly: readOnly,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
          borderSide: BorderSide(color: Color.fromARGB(255, 67, 115, 255), width: 2),
        ),
        labelStyle: TextStyle(color: Colors.grey[600]),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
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
    _roleController.dispose();
    _diplomeController.dispose();
    _passwordController.dispose();
    _dateNaissanceController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
     final screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Créer un Compte Enseignant'),
        backgroundColor: Color.fromARGB(255, 67, 115, 255),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Card(
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: _isLoading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text(
                          'Création du compte...',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.red[300],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.red[600],
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _error = null;
                                });
                              },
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
                      )
                    : Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                             Row(
                              children: [
                                Icon(
                                  Icons.person_add,
                                  size: 28,
                                  color: Color.fromARGB(255, 67, 115, 255),
                                ),
                                
                                SizedBox(width: 12),
                                Text(
                                  
                                  'Créer un Compte Enseignant',
                                  style: TextStyle(
                                     fontSize: screenWidth < 600 ? 14 : 22,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),
                            _buildTextField(
                              controller: _nomController,
                              label: 'Nom *',
                              validator: (value) =>
                                  value == null || value.isEmpty
                                      ? 'Veuillez entrer votre nom'
                                      : null,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _prenomController,
                              label: 'Prénom *',
                              validator: (value) =>
                                  value == null || value.isEmpty
                                      ? 'Veuillez entrer votre prénom'
                                      : null,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _emailController,
                              label: 'Email *',
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez entrer votre email';
                                }
                                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
                                  return 'Veuillez entrer un email valide';
                                }
                                return null;
                              },
                            ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: _telephoneController,
                                label: 'Téléphone *',
                                keyboardType: TextInputType.phone,
                                validator: (v) =>
                                    v == null || v.isEmpty ? 'Téléphone requis' : null,
                              ),
                               const SizedBox(height: 16),
                            _buildTextField(
                              controller: _dateNaissanceController,
                              label: 'Date de naissance *',
                              onTap: _selectDate,
                              validator: (v) =>
                                  v == null || v.isEmpty ? 'Date requise' : null,
                            ),
                            const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedGenre,
                  decoration: const InputDecoration(
                    labelText: 'Genre *',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                  items: _genreOptions
                      .map((g) => DropdownMenuItem(
                            value: g,
                            child: Text(g == 'M' ? 'Masculin' : 'Féminin'),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedGenre = v),
                  validator: (v) => v == null ? 'Genre requis' : null,
                ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _roleController,
                              label: 'Rôle *',
                              readOnly: true,
                              validator: (value) =>
                                  value == null || value.isEmpty ? 'Veuillez entrer le rôle' : null,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: TextEditingController(
                                  text: _dateCreation == null
                                      ? ''
                                      : "${_dateCreation!.year}-${_dateCreation!.month.toString().padLeft(2, '0')}-${_dateCreation!.day.toString().padLeft(2, '0')}"),
                              label: 'Date de création *',
                              readOnly: true,
                              onTap: _selectDate,
                              validator: (value) =>
                                  _dateCreation == null ? 'Veuillez sélectionner une date' : null,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _diplomeController,
                              label: 'Diplôme *',
                              readOnly: true,
                              onTap: _pickDiplome,
                              validator: (value) =>
                                  _diplomeFile == null ? 'Veuillez sélectionner un fichier' : null,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _passwordController,
                              label: 'Mot de passe *',
                              obscure: !_showPassword,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _showPassword ? Icons.visibility : Icons.visibility_off,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _showPassword = !_showPassword;
                                  });
                                },
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez entrer un mot de passe';
                                }
                                if (value.length < 6) {
                                  return 'Le mot de passe doit contenir au moins 6 caractères';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _confirmPasswordController,
                              label: 'Confirmer le mot de passe *',
                              obscure: !_showConfirmPassword,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _showConfirmPassword ? Icons.visibility : Icons.visibility_off,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _showConfirmPassword = !_showConfirmPassword;
                                  });
                                },
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez confirmer le mot de passe';
                                }
                                if (value != _passwordController.text.trim()) {
                                  return 'Les mots de passe ne correspondent pas';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 32),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _register,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:Color.fromARGB(255, 67, 115, 255),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text(
                                  'Créer le compte',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Center(
                              child: TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                child: const Text(
                                  'Retour',
                                  style: TextStyle(
                                    color: Color.fromARGB(255, 67, 115, 255),
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
        ),
      ),
    );
  }
}