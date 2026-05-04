import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:school_flutter/administration/enseignant/auth_service.dart';
import 'package:school_flutter/config/api_config.dart';

class AjouterEnseignantPage extends StatefulWidget {
  const AjouterEnseignantPage({super.key});

  @override
  State<AjouterEnseignantPage> createState() => _AjouterEnseignantPageState();
}

class _AjouterEnseignantPageState extends State<AjouterEnseignantPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _specialiteController = TextEditingController();
  final _matriculeController = TextEditingController();
  final _dateController = TextEditingController();
  DateTime? _dateEmbauche;
  bool _isLoading = false;
  String? _error;
  final String apiUrl = "${ApiConfig.baseUrl}/api/utilisateurs/enseignants/";

  @override
  void initState() {
    super.initState();
    AuthService.loadTokens();
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate() || _dateEmbauche == null) {
      if (_dateEmbauche == null) {
        _showError("Veuillez sélectionner une date d'embauche");
      }
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final headers = AuthService.authHeaders;
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: headers,
        body: jsonEncode({
          "email": _emailController.text.trim(),
          "specialite": _specialiteController.text.trim(),
          "matricule": _matriculeController.text.trim(),
          "date_embauche": _dateEmbauche?.toIso8601String().split("T").first,
        }),
      );
      if (response.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Enseignant ajouté avec succès !'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 2),
            ),
          );
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              Navigator.pop(context);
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
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.blue,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.blue,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dateEmbauche = picked;
        _dateController.text = "${_dateEmbauche!.year}-${_dateEmbauche!.month.toString().padLeft(2, '0')}-${_dateEmbauche!.day.toString().padLeft(2, '0')}";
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
          borderSide: BorderSide(color: Colors.blue, width: 2),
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
    _emailController.dispose();
    _specialiteController.dispose();
    _matriculeController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajouter un enseignant'),
        backgroundColor: Colors.blueAccent,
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
                          'Ajout de l\'enseignant...',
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
                                backgroundColor: Colors.blue,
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
                            const Row(
                              children: [
                                Icon(
                                  Icons.person_add,
                                  size: 28,
                                  color: Colors.blueAccent,
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Ajouter un enseignant',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),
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
                              controller: _specialiteController,
                              label: 'Spécialité *',
                              validator: (value) =>
                                  value == null || value.isEmpty
                                      ? 'Veuillez entrer la spécialité'
                                      : null,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _matriculeController,
                              label: 'Matricule *',
                              validator: (value) =>
                                  value == null || value.isEmpty
                                      ? 'Veuillez entrer le matricule'
                                      : null,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _dateController,
                              label: 'Date d\'embauche *',
                              readOnly: true,
                              onTap: _selectDate,
                              validator: (value) =>
                                  _dateEmbauche == null ? 'Veuillez sélectionner une date' : null,
                            ),
                            const SizedBox(height: 32),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _saveForm,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text(
                                  'Ajouter',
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
                                    color: Colors.blue,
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
