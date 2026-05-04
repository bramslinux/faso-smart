import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart'; // Pour MediaType
import 'package:mime/mime.dart'; // Pour détecter automatiquement le type MIME
import 'package:school_flutter/administration/chef_etablissement/template_chef.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:school_flutter/config/api_config.dart';

class StudentSubscriptionScreen extends StatefulWidget {
  const StudentSubscriptionScreen({super.key});
  @override
  State<StudentSubscriptionScreen> createState() =>
      _StudentSubscriptionScreenState();
}

class _StudentSubscriptionScreenState extends State<StudentSubscriptionScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _dateNaissanceController = TextEditingController();
  final _diplomeController = TextEditingController();

  String? _selectedGenre;
  DateTime? _dateNaissance;
  Uint8List? _photoBytes;
  String? _photoName;
  PlatformFile? _diplomeFile;

  final ImagePicker _imagePicker = ImagePicker();
  final List<String> _genreOptions = ['M', 'F'];

  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _isLoading = false;
  String? _error;

  final String apiUrl = "${ApiConfig.baseUrl}/api/utilisateurs/eleves/";

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _dateNaissanceController.dispose();
    _diplomeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1800,
      maxHeight: 1800,
      imageQuality: 85,
    );
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _photoBytes = bytes;
        _photoName = image.name;
      });
    }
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

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 15)),
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _dateNaissance = picked;
        _dateNaissanceController.text =
            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate() || _diplomeFile == null) {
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
      var request = http.MultipartRequest('POST', Uri.parse(apiUrl));

      // Champs du formulaire
      request.fields['nom'] = _nomController.text.trim();
      request.fields['prenom'] = _prenomController.text.trim();
      request.fields['email'] = _emailController.text.trim();
      request.fields['telephone'] = _telephoneController.text.trim();
      request.fields['date_naissance'] = _dateNaissanceController.text.trim();
      request.fields['genre'] = _selectedGenre ?? '';
      request.fields['password'] = _passwordController.text.trim();

      // Ajout de la photo si elle existe
      if (_photoBytes != null && _photoName != null) {
        final mimeType = lookupMimeType(_photoName!) ?? 'image/jpeg';
        final split = mimeType.split('/');
        request.files.add(
          http.MultipartFile.fromBytes(
            'photo',
            _photoBytes!,
            filename: _photoName!,
            contentType: MediaType(split[0], split[1]),
          ),
        );
      }

      // Ajout du diplôme si il existe
      if (_diplomeFile != null) {
        if (_diplomeFile!.bytes != null) {
          // Cas Flutter Web : on envoie à partir des bytes
          request.files.add(http.MultipartFile.fromBytes(
            'diplome',
            _diplomeFile!.bytes!,
            filename: _diplomeFile!.name,
          ));
        } else if (_diplomeFile!.path != null) {
          // Cas Mobile/Desktop : on envoie à partir du chemin du fichier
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
              content: Text('Compte élève créé avec succès !'),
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Créer un Compte Élève'),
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
                                  'Créer un Compte Élève',
                                  style: TextStyle(
                                    fontSize: MediaQuery.of(context).size.width < 600 ? 14 : 22,
                                    fontWeight: FontWeight.w600,
                              ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),
                            Center(
                              child: GestureDetector(
                                onTap: _pickImage,
                                child: CircleAvatar(
                                  radius: 60,
                                  backgroundColor: Colors.grey[200],
                                  backgroundImage: _photoBytes != null
                                      ? MemoryImage(_photoBytes!)
                                      : null,
                                  child: _photoBytes == null
                                      ? const Icon(Icons.add_a_photo, size: 40)
                                      : null,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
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
                                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+')
                                    .hasMatch(value)) {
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
                              validator: (v) => v == null || v.isEmpty
                                  ? 'Téléphone requis'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _dateNaissanceController,
                              label: 'Date de naissance *',
                              readOnly: true,
                              onTap: _selectDate,
                              validator: (v) => v == null || v.isEmpty
                                  ? 'Date requise'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: _selectedGenre,
                              decoration: const InputDecoration(
                                labelText: 'Genre *',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(12)),
                                ),
                              ),
                              items: _genreOptions
                                  .map((g) => DropdownMenuItem(
                                        value: g,
                                        child: Text(
                                            g == 'M' ? 'Masculin' : 'Féminin'),
                                      ))
                                  .toList(),
                              onChanged: (v) => setState(() => _selectedGenre = v),
                              validator: (v) => v == null ? 'Genre requis' : null,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _diplomeController,
                              label: 'Dernier Diplôme *',
                              readOnly: true,
                              onTap: _pickDiplome,
                              validator: (value) => _diplomeFile == null
                                  ? 'Veuillez sélectionner un fichier'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _passwordController,
                              label: 'Mot de passe *',
                              obscure: !_showPassword,
                              suffixIcon: IconButton(
                                icon: Icon(_showPassword
                                    ? Icons.visibility
                                    : Icons.visibility_off),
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
                                icon: Icon(_showConfirmPassword
                                    ? Icons.visibility
                                    : Icons.visibility_off),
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
                                  backgroundColor: Color.fromARGB(255, 67, 115, 255),
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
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