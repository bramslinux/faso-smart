import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'dart:convert';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/app_drawer.dart';

class EnregistrerEtablissement extends StatefulWidget {
  const EnregistrerEtablissement({super.key});

  @override
  State<EnregistrerEtablissement> createState() => _EnregistrerEtablissementState();
}

class _EnregistrerEtablissementState extends State<EnregistrerEtablissement> {
  final _formKey = GlobalKey<FormState>();

  final _nomController = TextEditingController();
  final _adresseController = TextEditingController();
  final _villeController = TextEditingController();
  final _telephoneController = TextEditingController();
  String _type = 'public';
  XFile? _logoImage;
  bool _isLoading = false;

  // ── Design constants ──────────────────────────────────────
  static const Color _primaryColor = Color(0xFF3346A2);
  static const Color _accentColor  = Color(0xFF7587C2);
  static const Color _bgColor      = Color(0xFFF0F2FA);

  // ── Helpers ───────────────────────────────────────────────
  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) setState(() => _logoImage = pickedFile);
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate() || _logoImage == null) {
      if (_logoImage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez sélectionner un logo')),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/administration/etablissements/');
      final request = http.MultipartRequest('POST', uri);

      request.fields['nom']       = _nomController.text;
      request.fields['adresse']   = _adresseController.text;
      request.fields['ville']     = _villeController.text;
      request.fields['telephone'] = _telephoneController.text;
      request.fields['type']      = _type;

      if (_logoImage != null) {
        final fileBytes = await _logoImage!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'logo',
          fileBytes,
          filename: _logoImage!.name,
          contentType: MediaType('image', 'jpeg'),
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        final code = data['code_etablissement'] ?? 'Code généré sur le backend';

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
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
            content: Text(
              'Établissement enregistré avec succès.\nCode : $code',
              style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13),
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
      } else {
        final errorData = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: ${errorData['detail'] ?? 'Échec'}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _nomController.clear();
    _adresseController.clear();
    _villeController.clear();
    _telephoneController.clear();
    setState(() {
      _type = 'public';
      _logoImage = null;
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

  // ── Build ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      // ── AppBar avec hamburger (Drawer) ──────────────────
      appBar: AppBar(
        backgroundColor: _primaryColor,
        elevation: 0,
        // Le leading par défaut affiche automatiquement l'icône hamburger
        // quand un Drawer est présent dans le Scaffold.
        title: const Text(
          'Enregistrer établissement',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      // ── Drawer (menu 3 barres) ──────────────────────────
      drawer: const AppDrawer(activeItem: 'enregistrer'),

      // ── Corps ───────────────────────────────────────────
      body: Row(
        children: [
          // PANNEAU GAUCHE — décoratif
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
                          child: const Icon(Icons.business, color: Colors.white70, size: 22),
                        ),
                        const Spacer(),
                        const Text(
                          "Nouvel\nÉtablissement",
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
                          'Enregistrez un nouvel établissement\nscolaire en quelques étapes.',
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

          // PANNEAU DROIT — formulaire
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
                        'Enregistrer',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A237E),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Renseignez les informations de l\'établissement',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // ── Logo picker ──────────────────────────
                      GestureDetector(
                        onTap: _pickLogo,
                        child: Container(
                          height: 130,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F2FA),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _logoImage != null ? _primaryColor : Colors.grey[300]!,
                              width: _logoImage != null ? 1.5 : 1,
                            ),
                          ),
                          child: _logoImage == null
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_photo_alternate, size: 36, color: _accentColor),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Sélectionner un logo',
                                      style: TextStyle(
                                        fontFamily: 'Montserrat',
                                        fontSize: 13,
                                        color: Colors.grey[500],
                                      ),
                                    ),
                                  ],
                                )
                              : ClipRRect(
                                  borderRadius: BorderRadius.circular(7),
                                  child: kIsWeb
                                      ? Image.network(_logoImage!.path, fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => const Icon(Icons.error, color: Colors.red))
                                      : Image.file(File(_logoImage!.path), fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => const Icon(Icons.error, color: Colors.red)),
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Nom ──────────────────────────────────
                      TextFormField(
                        controller: _nomController,
                        style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                        decoration: _inputDecoration('Nom de l\'établissement'),
                        validator: (v) => v?.isEmpty ?? true ? 'Obligatoire' : null,
                      ),
                      const SizedBox(height: 14),

                      // ── Adresse + Ville ───────────────────────
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _adresseController,
                              style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                              decoration: _inputDecoration('Adresse'),
                              validator: (v) => v?.isEmpty ?? true ? 'Obligatoire' : null,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _villeController,
                              style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                              decoration: _inputDecoration('Ville'),
                              validator: (v) => v?.isEmpty ?? true ? 'Obligatoire' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // ── Téléphone + Type ──────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _telephoneController,
                              style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                              decoration: _inputDecoration('Téléphone'),
                              keyboardType: TextInputType.phone,
                              validator: (v) => v?.isEmpty ?? true ? 'Obligatoire' : null,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _type,
                              decoration: _inputDecoration('Type'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontFamily: 'Montserrat',
                                color: Colors.black87,
                              ),
                              dropdownColor: Colors.white,
                              items: const [
                                DropdownMenuItem(value: 'public', child: Text('Public')),
                                DropdownMenuItem(value: 'prive',  child: Text('Privé')),
                              ],
                              onChanged: (v) => setState(() => _type = v!),
                              validator: (v) => v == null ? 'Obligatoire' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // ── Bouton Enregistrer ────────────────────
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
    _adresseController.dispose();
    _villeController.dispose();
    _telephoneController.dispose();
    super.dispose();
  }
}

// ── Peinture décorative panneau gauche ────────────────────────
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