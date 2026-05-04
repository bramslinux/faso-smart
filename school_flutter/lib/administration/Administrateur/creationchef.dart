import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';
import 'package:flutter/services.dart';
import 'package:school_flutter/app_drawer.dart';

class EtablissementOption {
  final String id;
  final String nom;
  final String code;

  EtablissementOption({required this.id, required this.nom, required this.code});

  factory EtablissementOption.fromJson(Map<String, dynamic> json) {
    return EtablissementOption(
      id: json['id'].toString(),
      nom: json['nom'] ?? '',
      code: json['code_etablissement'] ?? '',
    );
  }
}

class CreationCompteChef extends StatefulWidget {
  const CreationCompteChef({super.key});

  @override
  State<CreationCompteChef> createState() => _CreationCompteChefState();
}

class _CreationCompteChefState extends State<CreationCompteChef> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _telephoneController = TextEditingController();
  DateTime? _dateNaissance;
  DateTime? _dateEmbauche;
  final _dateNaissanceController = TextEditingController();
  final _dateEmbaucheController = TextEditingController();
  String? _genre;
  String? _etablissementId;
  bool _isLoading = false;
  List<EtablissementOption> _etablissements = [];

  // Design constants matching the image
  static const Color _primaryColor = Color(0xFF3346A2);
  static const Color _accentColor = Color(0xFF7587C2);
  static const Color _bgColor = Color(0xFFF0F2FA);
  static const Color _cardColor = Colors.white;

  @override
  void initState() {
    super.initState();
    _fetchEtablissements();
  }

  Future<void> _fetchEtablissements() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/administration/etablissements/');
      final response = await http.get(uri, headers: AuthService.authHeaders);
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _etablissements = data.map((json) => EtablissementOption.fromJson(json)).toList();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de chargement des établissements: ${response.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  Future<void> _selectDate(BuildContext context, bool isNaissance) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 15)),
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _primaryColor,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isNaissance) {
          _dateNaissance = picked;
          _dateNaissanceController.text = DateFormat('dd/MM/yyyy').format(picked);
        } else {
          _dateEmbauche = picked;
          _dateEmbaucheController.text = DateFormat('dd/MM/yyyy').format(picked);
        }
      });
    }
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    if (_etablissementId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un établissement')),
      );
      return;
    }
    if (_dateEmbauche == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez sélectionner la date d'embauche")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (AuthService.accessToken == null) {
        throw Exception("Aucun token d'authentification trouvé. Veuillez vous connecter.");
      }

      final uri = Uri.parse('${ApiConfig.baseUrl}/api/utilisateurs/chefs-etablissement/');
      final requestBody = {
        'nom': _nomController.text,
        'prenom': _prenomController.text,
        'email': _emailController.text,
        'telephone': _telephoneController.text,
        'role': 'chef',
        'date_naissance': _dateNaissance != null ? DateFormat('yyyy-MM-dd').format(_dateNaissance!) : null,
        'genre': _genre,
        'date_embauche': DateFormat('yyyy-MM-dd').format(_dateEmbauche!),
        'etablissement': _etablissementId,
      };

      final response = await http.post(uri, headers: AuthService.authHeaders, body: json.encode(requestBody));

      if (response.statusCode == 201) {
        final responseData = json.decode(response.body);
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => ChefInfoDialog(chefData: responseData),
        ).then((_) => _resetForm());
      } else {
        _afficherErreur(response.body);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _afficherErreur(String responseBody) {
    try {
      final errorData = json.decode(responseBody);
      String message = 'Une erreur est survenue.';

      if (errorData['etablissement'] != null) {
        final errorMessage = errorData['etablissement'];
        if ((errorMessage is List && errorMessage[0].contains('chef etablissement with this etablissement already exists')) ||
            (errorMessage is String && errorMessage.contains('chef etablissement with this etablissement already exists'))) {
          message = "Un chef d'établissement est déjà associé à cet établissement.";
        }
      }

      if (errorData['email'] != null) {
        final emailError = errorData['email'];
        if ((emailError is List && emailError[0].contains('utilisateur with this email already exists')) ||
            (emailError is String && emailError.contains('utilisateur with this email already exists'))) {
          message = 'Cet email est déjà utilisé';
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Erreur inattendue lors du traitement de la réponse."), backgroundColor: Colors.redAccent),
      );
    }
  }

  void _resetForm() {
    _nomController.clear();
    _prenomController.clear();
    _emailController.clear();
    _telephoneController.clear();
    _dateNaissanceController.clear();
    _dateEmbaucheController.clear();
    setState(() {
      _dateNaissance = null;
      _dateEmbauche = null;
      _genre = null;
      _etablissementId = null;
    });
  }

  InputDecoration _inputDecoration(String label, {Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[500], fontSize: 13, fontFamily: 'Montserrat'),
      floatingLabelStyle: const TextStyle(color: _primaryColor, fontSize: 12, fontFamily: 'Montserrat'),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: _primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
    );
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
      style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
      decoration: _inputDecoration(label, suffixIcon: suffixIcon),
      validator: validator,
    );
  }

  Widget _buildDropdown<T>({
    required T? value,
    required String label,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?) onChanged,
    String? Function(T?)? validator,
  }) {
    return DropdownButtonFormField<T>(
      value: value,
      decoration: _inputDecoration(label),
      style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat', color: Colors.black87),
      isExpanded: true,
      dropdownColor: Colors.white,
      items: items,
      onChanged: onChanged,
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Création compte chef',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
      ),
      drawer: const AppDrawer(activeItem: 'chef'),
      body: Row(
        children: [
          // LEFT PANEL — decorative panel matching image aesthetic
          Expanded(
            flex: 4,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1A237E), Color(0xFF3346A2), Color(0xFF5C6BC0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  // Abstract decorative lines (simulating the neon geometric pattern in the image)
                  Positioned.fill(
                    child: CustomPaint(painter: _AbstractLinePainter()),
                  ),
                  // Content
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 40),
                        // Logo placeholder
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white38, width: 1.5),
                          ),
                          child: const Icon(Icons.school, color: Colors.white70, size: 22),
                        ),
                        const Spacer(),
                        const Text(
                          "Let's Get\nStarted!",
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Créez le compte d\'un chef\nd\'établissement en quelques étapes.',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 13,
                            color: Colors.white.withOpacity(0.7),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // RIGHT PANEL — form
          Expanded(
            flex: 6,
            child: Container(
              color: _cardColor,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 40),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Create Account',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A237E),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Formulaire de création de compte chef d\'établissement',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Nom + Prénom side by side
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _nomController,
                              label: 'Nom',
                              validator: (v) => v?.isEmpty ?? true ? 'Obligatoire' : null,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _buildTextField(
                              controller: _prenomController,
                              label: 'Prénom',
                              validator: (v) => v?.isEmpty ?? true ? 'Obligatoire' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      _buildTextField(
                        controller: _emailController,
                        label: 'Email',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v?.isEmpty ?? true) return 'Obligatoire';
                          if (!v!.contains('@')) return 'Email invalide';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      _buildTextField(
                        controller: _telephoneController,
                        label: 'Téléphone',
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 14),

                      // Date naissance + Genre side by side
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _dateNaissanceController,
                              label: 'Date de naissance',
                              readOnly: true,
                              suffixIcon: const Icon(Icons.calendar_today, size: 18, color: _accentColor),
                              onTap: () => _selectDate(context, true),
                              validator: (v) => v == null || v.isEmpty ? 'Date requise' : null,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _buildDropdown<String>(
                              value: _genre,
                              label: 'Genre',
                              items: const [
                                DropdownMenuItem(value: 'M', child: Text('Masculin')),
                                DropdownMenuItem(value: 'F', child: Text('Féminin')),
                              ],
                              onChanged: (value) => setState(() => _genre = value),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Date embauche
                      _buildTextField(
                        controller: _dateEmbaucheController,
                        label: "Date d'embauche",
                        readOnly: true,
                        suffixIcon: const Icon(Icons.calendar_today, size: 18, color: _accentColor),
                        onTap: () => _selectDate(context, false),
                        validator: (v) => v == null || v.isEmpty ? 'Date requise' : null,
                      ),
                      const SizedBox(height: 14),

                      // Établissement
                      _buildDropdown<String>(
                        value: _etablissementId,
                        label: 'Établissement',
                        items: _etablissements
                            .map((etab) => DropdownMenuItem(
                                  value: etab.id,
                                  child: Text(
                                    '${etab.nom} (${etab.code})',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13),
                                  ),
                                ))
                            .toList(),
                        onChanged: (value) => setState(() => _etablissementId = value),
                        validator: (v) => v == null ? 'Obligatoire' : null,
                      ),
                      const SizedBox(height: 28),

                      // Submit button — full width, matching image style
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _enregistrer,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              letterSpacing: 0.5,
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text('Create Account'),
                        ),
                      ),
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
}

// Custom painter for abstract neon lines on the left panel
class _AbstractLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Pink/magenta line
    paint.color = const Color(0xFFE040FB).withOpacity(0.55);
    final path1 = Path()
      ..moveTo(size.width * 0.1, size.height * 0.15)
      ..lineTo(size.width * 0.85, size.height * 0.45)
      ..lineTo(size.width * 0.5, size.height * 0.85);
    canvas.drawPath(path1, paint);

    // Cyan/light blue line
    paint.color = const Color(0xFF40C4FF).withOpacity(0.45);
    final path2 = Path()
      ..moveTo(size.width * 0.7, size.height * 0.05)
      ..lineTo(size.width * 0.15, size.height * 0.55)
      ..lineTo(size.width * 0.8, size.height * 0.9);
    canvas.drawPath(path2, paint);

    // White subtle line
    paint.color = Colors.white.withOpacity(0.15);
    final path3 = Path()
      ..moveTo(size.width * 0.3, 0)
      ..lineTo(size.width * 0.6, size.height * 0.3)
      ..lineTo(size.width * 0.2, size.height * 0.7)
      ..lineTo(size.width * 0.75, size.height);
    canvas.drawPath(path3, paint);

    // Diamond/square shapes
    paint.color = Colors.white.withOpacity(0.1);
    paint.style = PaintingStyle.fill;
    final center1 = Offset(size.width * 0.55, size.height * 0.35);
    final squarePath = Path()
      ..moveTo(center1.dx, center1.dy - 40)
      ..lineTo(center1.dx + 40, center1.dy)
      ..lineTo(center1.dx, center1.dy + 40)
      ..lineTo(center1.dx - 40, center1.dy)
      ..close();
    canvas.drawPath(squarePath, paint);

    paint.color = Colors.white.withOpacity(0.06);
    final center2 = Offset(size.width * 0.3, size.height * 0.65);
    final squarePath2 = Path()
      ..moveTo(center2.dx, center2.dy - 55)
      ..lineTo(center2.dx + 55, center2.dy)
      ..lineTo(center2.dx, center2.dy + 55)
      ..lineTo(center2.dx - 55, center2.dy)
      ..close();
    canvas.drawPath(squarePath2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────
// Dialog — unchanged logic, restyled visuals
// ─────────────────────────────────────────────
class ChefInfoDialog extends StatelessWidget {
  final Map<String, dynamic> chefData;

  const ChefInfoDialog({Key? key, required this.chefData}) : super(key: key);

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copié dans le presse-papier'),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _copyAllInfo(BuildContext context) {
    final allInfo = '''
Informations du Chef d'Établissement
=====================================
Nom: ${chefData['nom'] ?? ''}
Prénom: ${chefData['prenom'] ?? ''}
Email: ${chefData['email'] ?? ''}
Téléphone: ${chefData['telephone'] ?? ''}
Mot de passe: ${chefData['generated_password'] ?? ''}
Code établissement: ${chefData['code_etablissement'] ?? ''}
Date d'embauche: ${chefData['date_embauche'] ?? ''}
''';
    Clipboard.setData(ClipboardData(text: allInfo));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Toutes les informations copiées'), duration: Duration(seconds: 2), backgroundColor: Colors.green),
    );
  }

  Widget _buildInfoRow(String label, String? value, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87, fontFamily: 'Montserrat', fontSize: 13)),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(value ?? 'N/A', style: const TextStyle(color: Colors.black54, fontFamily: 'Montserrat', fontSize: 13)),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 16, color: Color(0xFF3346A2)),
                  onPressed: value != null ? () => _copyToClipboard(context, value, label) : null,
                  tooltip: 'Copier',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: Colors.green[50], shape: BoxShape.circle),
            child: const Icon(Icons.check_circle, color: Colors.green, size: 20),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Compte créé avec succès',
              style: TextStyle(fontSize: 16, fontFamily: 'Montserrat', fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Voici les informations du chef d'établissement :",
                style: TextStyle(fontSize: 12, color: Colors.grey[500], fontStyle: FontStyle.italic, fontFamily: 'Montserrat'),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F2FA),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBDBDBD)),
                ),
                child: Column(
                  children: [
                    _buildInfoRow('Nom:', chefData['nom'], context),
                    const Divider(height: 1),
                    _buildInfoRow('Prénom:', chefData['prenom'], context),
                    const Divider(height: 1),
                    _buildInfoRow('Email:', chefData['email'], context),
                    const Divider(height: 1),
                    _buildInfoRow('Téléphone:', chefData['telephone'], context),
                    const Divider(height: 1),
                    _buildInfoRow('Mot de passe:', chefData['generated_password'], context),
                    const Divider(height: 1),
                    _buildInfoRow('Code établissement:', chefData['code_etablissement'], context),
                    const Divider(height: 1),
                    _buildInfoRow("Date d'embauche:", chefData['date_embauche'], context),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFE8EAF6), borderRadius: BorderRadius.circular(6)),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 16, color: Color(0xFF3346A2)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Un email a été envoyé à ${chefData['email'] ?? "l'utilisateur"}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF3346A2), fontFamily: 'Montserrat'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy_all, size: 16, color: Color(0xFF3346A2)),
          label: const Text('Tout copier', style: TextStyle(color: Color(0xFF3346A2), fontFamily: 'Montserrat')),
          onPressed: () => _copyAllInfo(context),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3346A2),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            textStyle: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 13),
          ),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}