import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:school_flutter/administration/enseignant/auth_service.dart';
import 'package:school_flutter/config/api_config.dart';

// ── Design constants ─────────────────────────────────────────────
const Color _kPrimary = Color(0xFF3346A2);
const Color _kDark    = Color(0xFF1A237E);
const Color _kAccent  = Color(0xFF7587C2);
const Color _kBg      = Color(0xFFF0F2FA);

class AjouterProfilEnseignantPage extends StatefulWidget {
  AjouterProfilEnseignantPage({super.key});

  @override
  State<AjouterProfilEnseignantPage> createState() =>
      _AjouterProfilEnseignantPageState();
}

class _AjouterProfilEnseignantPageState
    extends State<AjouterProfilEnseignantPage> {
  final _formKey              = GlobalKey<FormState>();
  final _emailController      = TextEditingController();
  final _dateController       = TextEditingController();

  DateTime? _dateEmbauche;
  bool      _isLoading        = false;
  String?   _selectedSpecialite;

  @override
  void initState() {
    super.initState();
    AuthService.loadTokens();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  // ── Soumission ────────────────────────────────────────────────
  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dateEmbauche == null) {
      _showSnack("Veuillez sélectionner une date d'embauche", Colors.redAccent);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final body = {
        'email':        _emailController.text.trim(),
        'specialite':   _selectedSpecialite?.toLowerCase() ?? '',
        'date_embauche': '${_dateEmbauche!.year}-'
            '${_dateEmbauche!.month.toString().padLeft(2, '0')}-'
            '${_dateEmbauche!.day.toString().padLeft(2, '0')}',
      };

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/utilisateurs/profilEnseignant/'),
        headers: {...AuthService.authHeaders, 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (response.statusCode == 201) {
        _showSuccessDialog();
      } else {
        final err = jsonDecode(response.body);
        final msg = err['email'] != null
            ? err['email'][0]
            : err['non_field_errors'] != null
                ? err['non_field_errors'][0]
                : "Erreur lors de l'ajout du profil";
        _showSnack(msg, Colors.redAccent);
      }
    } catch (e) {
      _showSnack('Erreur de connexion : $e', Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Date picker ───────────────────────────────────────────────
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1980),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: _kPrimary, onPrimary: Colors.white),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _dateEmbauche  = picked;
        _dateController.text =
            '${picked.day.toString().padLeft(2, '0')}/'
            '${picked.month.toString().padLeft(2, '0')}/'
            '${picked.year}';
      });
    }
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Montserrat')),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ));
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
            const Text('Succès', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 16, color: _kDark)),
          ],
        ),
        content: const Text(
          'Profil enseignant ajouté avec succès !',
          style: TextStyle(fontFamily: 'Montserrat', fontSize: 13),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            child: const Text('OK', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ── Input decoration helper ───────────────────────────────────
  InputDecoration _inputDeco(String label, {Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[500], fontSize: 13, fontFamily: 'Montserrat'),
      floatingLabelStyle: const TextStyle(color: _kPrimary, fontSize: 12, fontFamily: 'Montserrat'),
      border:             OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder:      OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
      focusedBorder:      OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: _kPrimary, width: 1.5)),
      errorBorder:        OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Colors.redAccent)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
    );
  }

  // ── Build ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kPrimary,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Profil enseignant',
          style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white),
        ),
      ),
      body: Row(
        children: [
          // ── Panneau gauche décoratif ──────────────────────
          Expanded(
            flex: 4,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_kDark, _kPrimary, Color(0xFF5C6BC0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _LinePainter())),
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        Container(
                          width: 42, height: 42,
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white38, width: 1.5)),
                          child: const Icon(Icons.school, color: Colors.white70, size: 22),
                        ),
                        const Spacer(),
                        const Text(
                          'Ajouter un\nEnseignant',
                          style: TextStyle(fontFamily: 'Montserrat', fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Créez le profil d\'un enseignant\navec sa spécialité et sa date\nd\'embauche.',
                          style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.white.withOpacity(0.7), height: 1.5),
                        ),
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Panneau droit formulaire ──────────────────────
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
                        'Profil Enseignant',
                        style: TextStyle(fontFamily: 'Montserrat', fontSize: 26, fontWeight: FontWeight.bold, color: _kDark),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Renseignez les informations du profil",
                        style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[500]),
                      ),
                      const SizedBox(height: 28),

                      // ── Email ──
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                        decoration: _inputDeco('Email de l\'enseignant *'),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Champ obligatoire';
                          if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v)) return 'Email invalide';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // ── Spécialité + Date embauche côte à côte ──
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedSpecialite,
                              decoration: _inputDeco('Spécialité *'),
                              style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat', color: Colors.black87),
                              dropdownColor: Colors.white,
                              items: ['Math', 'Physique', 'Chimie', 'Français', 'Anglais', 'Histoire', 'SVT', 'Informatique']
                                  .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontFamily: 'Montserrat'))))
                                  .toList(),
                              onChanged: (v) => setState(() => _selectedSpecialite = v),
                              validator: (v) => v == null ? 'Champ obligatoire' : null,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: TextFormField(
                              controller: _dateController,
                              readOnly: true,
                              onTap: _selectDate,
                              style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                              decoration: _inputDeco(
                                'Date d\'embauche *',
                                suffixIcon: Icon(Icons.calendar_today, size: 18, color: _kAccent),
                              ),
                              validator: (v) => _dateEmbauche == null ? 'Champ obligatoire' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // ── Bouton soumettre ──
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kPrimary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            textStyle: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          child: _isLoading
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text('Enregistrer le profil'),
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
}

// ── Painter lignes décoratives ────────────────────────────────────
class _LinePainter extends CustomPainter {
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