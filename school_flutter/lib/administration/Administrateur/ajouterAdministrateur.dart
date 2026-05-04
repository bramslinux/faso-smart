import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/app_drawer.dart';

class AjouterAdministrateur extends StatefulWidget {
  const AjouterAdministrateur({super.key});

  @override
  State<AjouterAdministrateur> createState() => _AjouterAdministrateurState();
}

class _AjouterAdministrateurState extends State<AjouterAdministrateur> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _dateNaissanceController = TextEditingController();
  bool _isPasswordVisible = false;
  DateTime? _dateNaissance;
  String? _genre;
  bool _isLoading = false;

  // ── Design constants ──────────────────────────────────────
  static const Color _primaryColor = Color(0xFF3346A2);
  static const Color _darkColor    = Color(0xFF1A237E);
  static const Color _accentColor  = Color(0xFF7587C2);
  static const Color _bgColor      = Color(0xFFF0F2FA);

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _primaryColor,
            onPrimary: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _dateNaissance = picked;
        _dateNaissanceController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (AuthService.accessToken == null) {
        throw Exception("Aucun token d'authentification trouvé. Veuillez vous connecter.");
      }

      final uri = Uri.parse('${ApiConfig.baseUrl}/api/administration/utilisateurs/');
      final requestBody = {
        'nom': _nomController.text,
        'prenom': _prenomController.text,
        'email': _emailController.text,
        'telephone': _telephoneController.text.isEmpty ? null : _telephoneController.text,
        'role': 'administrateur',
        'date_naissance': _dateNaissance != null ? DateFormat('yyyy-MM-dd').format(_dateNaissance!) : null,
        'genre': _genre,
        'password': _passwordController.text,
        'is_active': true,
        'is_staff': true,
        'is_superuser': false,
      };

      final response = await http.post(
        uri,
        headers: AuthService.authHeaders,
        body: json.encode(requestBody),
      );

      if (response.statusCode == 201) {
        _showSuccessDialog();
      } else {
        final errorData = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${errorData['detail'] ?? 'Échec de la création'}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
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
                'Succès',
                style: TextStyle(
                  fontSize: 16,
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A237E),
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'Administrateur créé avec succès.',
          style: TextStyle(fontFamily: 'Montserrat', fontSize: 13),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _resetForm();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              textStyle: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600),
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _resetForm() {
    _nomController.clear();
    _prenomController.clear();
    _emailController.clear();
    _telephoneController.clear();
    _passwordController.clear();
    _dateNaissanceController.clear();
    setState(() {
      _dateNaissance = null;
      _genre = null;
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
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      readOnly: readOnly,
      onTap: onTap,
      style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
      decoration: _inputDecoration(label, suffixIcon: suffixIcon),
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
          'Ajouter administrateur',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
      ),
      drawer: const AppDrawer(activeItem: 'admin'),

      body: Row(
        children: [
          // ── PANNEAU GAUCHE — décoratif ───────────────────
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
                  Positioned.fill(child: CustomPaint(painter: _AbstractLinePainter())),
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white38, width: 1.5),
                          ),
                          child: const Icon(Icons.admin_panel_settings, color: Colors.white70, size: 22),
                        ),
                        const Spacer(),
                        const Text(
                          "Nouvel\nAdministrateur",
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Créez un compte administrateur\navec les droits nécessaires.',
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

          // ── PANNEAU DROIT — formulaire ───────────────────
          Expanded(
            flex: 6,
            child: Container(
              color: Colors.white,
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
                          color: _darkColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Interface d'ajout d'un nouvel administrateur",
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // ── Nom + Prénom ──────────────────────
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

                      // ── Email ─────────────────────────────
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

                      // ── Téléphone + Genre ─────────────────
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _telephoneController,
                              label: 'Téléphone',
                              keyboardType: TextInputType.phone,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _genre,
                              decoration: _inputDecoration('Genre'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontFamily: 'Montserrat',
                                color: Colors.black87,
                              ),
                              dropdownColor: Colors.white,
                              items: const [
                                DropdownMenuItem(value: 'M', child: Text('Masculin')),
                                DropdownMenuItem(value: 'F', child: Text('Féminin')),
                              ],
                              onChanged: (v) => setState(() => _genre = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // ── Date naissance ────────────────────
                      _buildTextField(
                        controller: _dateNaissanceController,
                        label: 'Date de naissance',
                        readOnly: true,
                        suffixIcon: Icon(Icons.calendar_today, size: 18, color: _accentColor),
                        onTap: () => _selectDate(context),
                      ),
                      const SizedBox(height: 14),

                      // ── Mot de passe ──────────────────────
                      _buildTextField(
                        controller: _passwordController,
                        label: 'Mot de passe',
                        obscure: !_isPasswordVisible,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isPasswordVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            size: 18,
                            color: Colors.grey[400],
                          ),
                          onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                        ),
                        validator: (v) => v?.isEmpty ?? true ? 'Obligatoire' : null,
                      ),
                      const SizedBox(height: 28),

                      // ── Bouton Enregistrer ────────────────
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _enregistrer,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            textStyle: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              letterSpacing: 0.5,
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text('Enregistrer'),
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
    _passwordController.dispose();
    _dateNaissanceController.dispose();
    super.dispose();
  }
}

// ── Peinture décorative ────────────────────────────────────────
class _AbstractLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2;

    paint.color = const Color(0xFFE040FB).withOpacity(0.55);
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.1, size.height * 0.15)
        ..lineTo(size.width * 0.85, size.height * 0.45)
        ..lineTo(size.width * 0.5, size.height * 0.85),
      paint,
    );

    paint.color = const Color(0xFF40C4FF).withOpacity(0.45);
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.7, size.height * 0.05)
        ..lineTo(size.width * 0.15, size.height * 0.55)
        ..lineTo(size.width * 0.8, size.height * 0.9),
      paint,
    );

    paint.color = Colors.white.withOpacity(0.15);
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.3, 0)
        ..lineTo(size.width * 0.6, size.height * 0.3)
        ..lineTo(size.width * 0.2, size.height * 0.7)
        ..lineTo(size.width * 0.75, size.height),
      paint,
    );

    paint
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.fill;
    final c1 = Offset(size.width * 0.55, size.height * 0.35);
    canvas.drawPath(
      Path()
        ..moveTo(c1.dx, c1.dy - 40)
        ..lineTo(c1.dx + 40, c1.dy)
        ..lineTo(c1.dx, c1.dy + 40)
        ..lineTo(c1.dx - 40, c1.dy)
        ..close(),
      paint,
    );

    paint.color = Colors.white.withOpacity(0.06);
    final c2 = Offset(size.width * 0.3, size.height * 0.65);
    canvas.drawPath(
      Path()
        ..moveTo(c2.dx, c2.dy - 55)
        ..lineTo(c2.dx + 55, c2.dy)
        ..lineTo(c2.dx, c2.dy + 55)
        ..lineTo(c2.dx - 55, c2.dy)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Page Statistiques ──────────────────────────────────────────
class StatistiquesPage extends StatelessWidget {
  const StatistiquesPage({super.key});

  static const Color _primaryColor = Color(0xFF3346A2);
  static const Color _bgColor      = Color(0xFFF0F2FA);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Statistiques',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
      ),
      drawer: const AppDrawer(activeItem: 'accueil'),
      body: const Center(
        child: Text(
          "Ici s'afficheront les statistiques",
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF3346A2),
          ),
        ),
      ),
    );
  }
}