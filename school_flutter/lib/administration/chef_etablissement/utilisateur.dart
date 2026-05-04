import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:school_flutter/administration/chef_etablissement/chef_etablissement_bashboard.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';
import 'package:flutter/services.dart';

// ── Design constants ─────────────────────────────────────────────
const Color _kPrimary = Color(0xFF3346A2);
const Color _kDark    = Color(0xFF1A237E);
const Color _kAccent  = Color(0xFF7587C2);
const Color _kBg      = Color(0xFFF0F2FA);

// ════════════════════════════════════════════════════════════════
//  PAGE UTILISATEUR
// ════════════════════════════════════════════════════════════════
class UtilisateurPage extends StatefulWidget {
  const UtilisateurPage({super.key});

  @override
  State<UtilisateurPage> createState() => _UtilisateurPageState();
}

class _UtilisateurPageState extends State<UtilisateurPage> {
  final _formKey                 = GlobalKey<FormState>();
  String   _selectedRole         = 'censeur';
  String   _selectedGenre        = 'M';
  final _nomController           = TextEditingController();
  final _prenomController        = TextEditingController();
  final _emailController         = TextEditingController();
  final _telephoneController     = TextEditingController();
  final _dateNaissanceController = TextEditingController();
  final _dateEmbaucheController  = TextEditingController();
  DateTime? _selectedDate;
  DateTime? _selectedDateEmbauche;
  bool      _isLoading           = false;
  String?   _error;
  bool      _isCheckingAccess    = true;

  @override
  void initState() {
    super.initState();
    _checkAccess();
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

  // ── Vérification accès ────────────────────────────────────────
  Future<void> _checkAccess() async {
    try {
      await AuthService.loadTokens();
      final role = AuthService.userInfo?['role']?.toString().toLowerCase();
      if (!AuthService.isLoggedIn || role != 'chef') {
        if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ChefLogin()));
        return;
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Erreur vérification accès : $e');
    } finally {
      if (mounted) setState(() => _isCheckingAccess = false);
    }
  }

  String _getApiUrl() {
    switch (_selectedRole.toLowerCase()) {
      case 'censeur':  return '${ApiConfig.baseUrl}/api/utilisateurs/censeurs/';
      case 'caissier': return '${ApiConfig.baseUrl}/api/utilisateurs/caissiers/';
      default:         return '${ApiConfig.baseUrl}/api/utilisateurs/censeurs/';
    }
  }

  // ── Sélecteurs de date ─────────────────────────────────────────
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime(1950),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      builder: (c, child) => Theme(data: Theme.of(c).copyWith(colorScheme: const ColorScheme.light(primary: _kPrimary, onPrimary: Colors.white)), child: child!),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateNaissanceController.text = '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
      });
    }
  }

  Future<void> _selectDateEmbauche() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (c, child) => Theme(data: Theme.of(c).copyWith(colorScheme: const ColorScheme.light(primary: _kPrimary, onPrimary: Colors.white)), child: child!),
    );
    if (picked != null) {
      setState(() {
        _selectedDateEmbauche = picked;
        _dateEmbaucheController.text = '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
      });
    }
  }

  // ── Création utilisateur ───────────────────────────────────────
  Future<void> _createUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() { _isLoading = true; _error = null; });

    try {
      final requestBody = <String, dynamic>{
        'email':   _emailController.text.trim(),
        'nom':     _nomController.text.trim(),
        'prenom':  _prenomController.text.trim(),
        'role':    _selectedRole.toLowerCase(),
        'genre':   _selectedGenre,
      };

      if (_telephoneController.text.trim().isNotEmpty) {
        requestBody['telephone'] = _telephoneController.text.trim();
      }
      if (_selectedDate != null) {
        requestBody['date_naissance'] =
            '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';
      }
      if (_selectedRole == 'censeur' || _selectedRole == 'caissier') {
        final d = _selectedDateEmbauche ?? DateTime.now();
        requestBody['date_embauche'] = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        final userInfo = AuthService.userInfo;
        if (userInfo != null && userInfo.containsKey('etablissement_id')) {
          requestBody['etablissement'] = userInfo['etablissement_id'];
        }
      }

      final response = await http.post(
        Uri.parse(_getApiUrl()),
        headers: AuthService.authHeaders,
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        Map<String, dynamic> userData;
        if (responseData.containsKey('caissier'))      userData = Map<String, dynamic>.from(responseData['caissier']);
        else if (responseData.containsKey('censeur'))  userData = Map<String, dynamic>.from(responseData['censeur']);
        else                                           userData = Map<String, dynamic>.from(responseData);

        if (mounted) {
          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => UserInfoDialog(userData: userData, userRole: _selectedRole),
          );
          _formKey.currentState?.reset();
          _nomController.clear(); _prenomController.clear(); _emailController.clear();
          _telephoneController.clear(); _dateNaissanceController.clear(); _dateEmbaucheController.clear();
          setState(() { _selectedRole = 'censeur'; _selectedGenre = 'M'; _selectedDate = null; _selectedDateEmbauche = null; _isLoading = false; });
        }
      } else {
        final err = jsonDecode(response.body);
        List<String> errors = [];
        if (err is Map) {
          err.forEach((k, v) {
            if (v is List && v.isNotEmpty) errors.add('$k: ${v.first}');
            else if (v is String) errors.add('$k: $v');
          });
        }
        setState(() { _error = errors.isNotEmpty ? errors.join('\n') : 'Erreur API: ${response.statusCode}'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _error = 'Erreur de connexion : $e'; _isLoading = false; });
    }
  }

  // ── Input decoration ──────────────────────────────────────────
  InputDecoration _inputDeco(String label, {Widget? suffixIcon}) => InputDecoration(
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    bool readOnly = false,
    bool obscure = false,
    VoidCallback? onTap,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      obscureText: obscure,
      onTap: onTap,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
      decoration: _inputDeco(label, suffixIcon: suffixIcon),
      validator: validator,
    );
  }

  // ── Build ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isCheckingAccess) {
      return const Scaffold(
        backgroundColor: _kBg,
        body: Center(child: CircularProgressIndicator(color: _kPrimary)),
      );
    }

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kPrimary,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Gestion des utilisateurs', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () {
              AuthService.clearTokens();
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ChefLogin()));
            },
          ),
        ],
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
                          child: const Icon(Icons.person_add, color: Colors.white70, size: 22),
                        ),
                        const Spacer(),
                        const Text(
                          'Créer un\ncompte',
                          style: TextStyle(fontFamily: 'Montserrat', fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Ajoutez un censeur ou un caissier\nà votre établissement.',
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
                child: _isLoading
                    ? const SizedBox(
                        height: 300,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(color: _kPrimary),
                              SizedBox(height: 16),
                              Text('Création du compte...', style: TextStyle(fontFamily: 'Montserrat', color: Colors.grey)),
                            ],
                          ),
                        ),
                      )
                    : Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Create Account', style: TextStyle(fontFamily: 'Montserrat', fontSize: 26, fontWeight: FontWeight.bold, color: _kDark)),
                            const SizedBox(height: 6),
                            Text('Renseignez les informations du nouveau membre', style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[500])),
                            const SizedBox(height: 28),

                            // ── Rôle ──
                            DropdownButtonFormField<String>(
                              value: _selectedRole,
                              decoration: _inputDeco('Rôle *'),
                              style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat', color: Colors.black87),
                              dropdownColor: Colors.white,
                              items: const [
                                DropdownMenuItem(value: 'censeur',  child: Text('Censeur',  style: TextStyle(fontFamily: 'Montserrat'))),
                                DropdownMenuItem(value: 'caissier', child: Text('Caissier', style: TextStyle(fontFamily: 'Montserrat'))),
                              ],
                              onChanged: (v) { if (v != null) setState(() => _selectedRole = v); },
                              validator: (v) => v == null || v.isEmpty ? 'Champ obligatoire' : null,
                            ),
                            const SizedBox(height: 14),

                            // ── Nom + Prénom ──
                            Row(
                              children: [
                                Expanded(child: _buildTextField(controller: _nomController, label: 'Nom *', validator: (v) => v == null || v.isEmpty ? 'Obligatoire' : null)),
                                const SizedBox(width: 14),
                                Expanded(child: _buildTextField(controller: _prenomController, label: 'Prénom *', validator: (v) => v == null || v.isEmpty ? 'Obligatoire' : null)),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // ── Email ──
                            _buildTextField(
                              controller: _emailController,
                              label: 'Email *',
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Obligatoire';
                                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) return 'Email invalide';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            // ── Téléphone + Genre ──
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextField(
                                    controller: _telephoneController,
                                    label: 'Téléphone',
                                    keyboardType: TextInputType.phone,
                                    validator: (v) {
                                      if (v != null && v.isNotEmpty && !RegExp(r'^\+?\d{8,15}$').hasMatch(v)) return 'Numéro invalide';
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    value: _selectedGenre,
                                    decoration: _inputDeco('Genre'),
                                    style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat', color: Colors.black87),
                                    dropdownColor: Colors.white,
                                    items: const [
                                      DropdownMenuItem(value: 'M', child: Text('Masculin', style: TextStyle(fontFamily: 'Montserrat'))),
                                      DropdownMenuItem(value: 'F', child: Text('Féminin',  style: TextStyle(fontFamily: 'Montserrat'))),
                                    ],
                                    onChanged: (v) { if (v != null) setState(() => _selectedGenre = v); },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // ── Date naissance ──
                            _buildTextField(
                              controller: _dateNaissanceController,
                              label: 'Date de naissance',
                              readOnly: true,
                              onTap: _selectDate,
                              suffixIcon: Icon(Icons.calendar_today, size: 18, color: _kAccent),
                            ),
                            const SizedBox(height: 14),

                            // ── Date embauche (censeur / caissier) ──
                            if (_selectedRole == 'censeur' || _selectedRole == 'caissier') ...[
                              _buildTextField(
                                controller: _dateEmbaucheController,
                                label: "Date d'embauche *",
                                readOnly: true,
                                onTap: _selectDateEmbauche,
                                suffixIcon: Icon(Icons.calendar_today, size: 18, color: _kAccent),
                                validator: (v) => (v == null || v.isEmpty) ? 'Obligatoire' : null,
                              ),
                              const SizedBox(height: 14),
                            ],

                            // ── Erreur API ──
                            if (_error != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.red[50],
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.red[200]!),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.error_outline, color: Colors.red[600], size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(_error!, style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.red[700]))),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],

                            // ── Bouton ──
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _createUser,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _kPrimary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                  textStyle: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 14),
                                ),
                                child: const Text('Créer le compte'),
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

// ════════════════════════════════════════════════════════════════
//  DIALOG INFOS UTILISATEUR
// ════════════════════════════════════════════════════════════════
class UserInfoDialog extends StatelessWidget {
  final Map<String, dynamic> userData;
  final String userRole;

  const UserInfoDialog({super.key, required this.userData, required this.userRole});

  String get _roleLabel {
    switch (userRole.toLowerCase()) {
      case 'censeur':  return 'Censeur';
      case 'caissier': return 'Caissier';
      default:         return 'Utilisateur';
    }
  }

  void _copy(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$label copié', style: const TextStyle(fontFamily: 'Montserrat')),
      backgroundColor: Colors.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      duration: const Duration(seconds: 2),
    ));
  }

  void _copyAll(BuildContext context) {
    final info = '''
Informations du $_roleLabel
=====================================
Nom: ${userData['nom'] ?? ''}
Prénom: ${userData['prenom'] ?? ''}
Email: ${userData['email'] ?? ''}
Téléphone: ${userData['telephone'] ?? 'Non fourni'}
Rôle: $_roleLabel
Mot de passe: ${userData['generated_password'] ?? ''}
Code établissement: ${userData['code_etablissement'] ?? ''}
Date d'embauche: ${userData['date_embauche'] ?? ''}
Date de naissance: ${userData['date_naissance'] ?? 'Non fournie'}
Genre: ${userData['genre'] == 'M' ? 'Masculin' : 'Féminin'}
''';
    Clipboard.setData(ClipboardData(text: info));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Toutes les informations copiées', style: TextStyle(fontFamily: 'Montserrat')),
      backgroundColor: Colors.green,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Widget _infoRow(BuildContext context, String label, String? value, {bool isPassword = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 12, color: Colors.black54)),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: isPassword ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4) : EdgeInsets.zero,
                    decoration: isPassword
                        ? BoxDecoration(color: const Color(0xFFFFF8E1), borderRadius: BorderRadius.circular(4), border: Border.all(color: Colors.amber[300]!))
                        : null,
                    child: SelectableText(
                      value ?? '—',
                      style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, fontWeight: isPassword ? FontWeight.bold : FontWeight.w500, color: isPassword ? const Color(0xFF6D4C00) : Colors.black87),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.copy_outlined, size: 16, color: _kAccent),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Copier',
                  onPressed: value != null ? () => _copy(context, value, label) : null,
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.green[50], shape: BoxShape.circle),
            child: const Icon(Icons.check_circle, color: Colors.green, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Compte créé !', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 16, color: _kDark)),
                Text('Compte $_roleLabel', style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[500], fontWeight: FontWeight.normal)),
              ],
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              // Bannière info
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EAF6),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _kPrimary.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 16, color: _kPrimary),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('Conservez ces informations en lieu sûr.', style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: _kDark))),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tableau infos
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: _kBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey[200]!)),
                child: Column(
                  children: [
                    _infoRow(context, 'Nom',              userData['nom']),
                    const Divider(height: 1),
                    _infoRow(context, 'Prénom',           userData['prenom']),
                    const Divider(height: 1),
                    _infoRow(context, 'Email',            userData['email']),
                    const Divider(height: 1),
                    _infoRow(context, 'Téléphone',        userData['telephone'] ?? 'Non fourni'),
                    const Divider(height: 1),
                    _infoRow(context, 'Rôle',             _roleLabel),
                    const Divider(height: 1),
                    _infoRow(context, 'Mot de passe',     userData['generated_password'], isPassword: true),
                    const Divider(height: 1),
                    _infoRow(context, 'Code établissement', userData['code_etablissement']),
                    const Divider(height: 1),
                    _infoRow(context, "Date d'embauche",  userData['date_embauche']),
                    if (userData['date_naissance'] != null) ...[
                      const Divider(height: 1),
                      _infoRow(context, 'Date naissance', userData['date_naissance']),
                    ],
                    const Divider(height: 1),
                    _infoRow(context, 'Genre', userData['genre'] == 'M' ? 'Masculin' : 'Féminin'),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Bannière email
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.green[200]!)),
                child: Row(
                  children: [
                    Icon(Icons.email_outlined, size: 16, color: Colors.green[700]),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Email de confirmation envoyé à ${userData['email'] ?? ''}', style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.green[900]))),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy_all, size: 16, color: _kAccent),
          label: const Text('Tout copier', style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: _kAccent)),
          onPressed: () => _copyAll(context),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: _kPrimary, foregroundColor: Colors.white, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            textStyle: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600),
          ),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}

// ── Painter lignes décoratives ────────────────────────────────────
class _LinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2;

    paint.color = const Color(0xFFE040FB).withOpacity(0.55);
    canvas.drawPath(Path()..moveTo(size.width * 0.1, size.height * 0.15)..lineTo(size.width * 0.85, size.height * 0.45)..lineTo(size.width * 0.5, size.height * 0.85), paint);

    paint.color = const Color(0xFF40C4FF).withOpacity(0.45);
    canvas.drawPath(Path()..moveTo(size.width * 0.7, size.height * 0.05)..lineTo(size.width * 0.15, size.height * 0.55)..lineTo(size.width * 0.8, size.height * 0.9), paint);

    paint.color = Colors.white.withOpacity(0.15);
    canvas.drawPath(Path()..moveTo(size.width * 0.3, 0)..lineTo(size.width * 0.6, size.height * 0.3)..lineTo(size.width * 0.2, size.height * 0.7)..lineTo(size.width * 0.75, size.height), paint);

    paint..color = Colors.white.withOpacity(0.1)..style = PaintingStyle.fill;
    final c1 = Offset(size.width * 0.55, size.height * 0.35);
    canvas.drawPath(Path()..moveTo(c1.dx, c1.dy - 40)..lineTo(c1.dx + 40, c1.dy)..lineTo(c1.dx, c1.dy + 40)..lineTo(c1.dx - 40, c1.dy)..close(), paint);

    paint.color = Colors.white.withOpacity(0.06);
    final c2 = Offset(size.width * 0.3, size.height * 0.65);
    canvas.drawPath(Path()..moveTo(c2.dx, c2.dy - 55)..lineTo(c2.dx + 55, c2.dy)..lineTo(c2.dx, c2.dy + 55)..lineTo(c2.dx - 55, c2.dy)..close(), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}