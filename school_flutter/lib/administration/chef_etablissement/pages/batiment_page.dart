import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:school_flutter/administration/acceuil/pulic_home_screens.dart';
import 'package:school_flutter/administration/chef_etablissement/template_chef.dart';
import 'package:school_flutter/administration/chef_etablissement/chef_etablissement_bashboard.dart';
import 'package:school_flutter/config/api_config.dart';

// ── Design constants ─────────────────────────────────────────────
const Color _kPrimary = Color(0xFF3346A2);
const Color _kDark    = Color(0xFF1A237E);
const Color _kAccent  = Color(0xFF7587C2);
const Color _kBg      = Color(0xFFF0F2FA);

// ── AuthService (inchangé) ────────────────────────────────────────
class AuthService {
  static String? _accessToken;
  static String? _refreshToken;
  static Map<String, dynamic>? _userInfo;

  static String? get accessToken  => _accessToken;
  static String? get refreshToken => _refreshToken;
  static Map<String, dynamic>? get userInfo => _userInfo;

  static Future<void> saveTokens({required String accessToken, required String refreshToken, Map<String, dynamic>? userInfo}) async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = accessToken; _refreshToken = refreshToken; _userInfo = userInfo;
    await prefs.setString('access_token', accessToken);
    await prefs.setString('refresh_token', refreshToken);
    if (userInfo != null) await prefs.setString('user_info', jsonEncode(userInfo));
  }

  static Future<void> loadTokens() async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken  = prefs.getString('access_token');
    _refreshToken = prefs.getString('refresh_token');
    final s = prefs.getString('user_info');
    if (s != null) _userInfo = jsonDecode(s);
  }

  static Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = _refreshToken = null; _userInfo = null;
    await prefs.remove('access_token'); await prefs.remove('refresh_token'); await prefs.remove('user_info');
  }

  static bool get isLoggedIn => _accessToken != null;
  static Map<String, String> get authHeaders => {'Content-Type': 'application/json', if (_accessToken != null) 'Authorization': 'Bearer $_accessToken'};
}

// ════════════════════════════════════════════════════════════════
//  PAGE BÂTIMENTS
// ════════════════════════════════════════════════════════════════
class BatimentPage extends StatefulWidget {
  const BatimentPage({super.key});

  @override
  State<BatimentPage> createState() => _BatimentPageState();
}

class _BatimentPageState extends State<BatimentPage> {
  List<Map<String, dynamic>> batiments = [];
  bool    _isLoading = false;
  String? _error;
  String  _searchQuery = '';

  final List<String> etablissementsDisponibles = ['Etablissement 1', 'Etablissement 2'];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await AuthService.loadTokens();
    if (!AuthService.isLoggedIn) {
      setState(() => _error = 'Non authentifié. Veuillez vous connecter.');
      return;
    }
    await _loadBatiments();
  }

  Future<void> _loadBatiments() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/administration/batiments/'), headers: AuthService.authHeaders);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final raw = data is List ? data : (data['results'] ?? []);
        setState(() {
          batiments = List<Map<String, dynamic>>.from(raw.map((b) => {
            'id':            b['id']?.toString() ?? '',
            'nom':           b['nom']?.toString() ?? 'Inconnu',
            'type':          b['type']?.toString() ?? 'Non spécifié',
            'etablissement': b['etablissement']?.toString() ?? '1',
          }));
        });
      } else if (response.statusCode == 401) {
        setState(() => _error = 'Authentification échouée.');
        _redirectToLogin();
      } else {
        setState(() => _error = 'Erreur serveur (${response.statusCode})');
      }
    } catch (e) {
      setState(() => _error = 'Erreur de connexion : $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _redirectToLogin() => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ChefLogin()));

  // ── Ajouter ───────────────────────────────────────────────────
  Future<void> _ajouterBatiment(String nom, String type, String etablissement) async {
    setState(() => _isLoading = true);
    try {
      final etablissementId = int.tryParse(etablissement.split(' ').last) ?? 1;
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/administration/batiments/'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'nom': nom, 'type': type, 'etablissement': etablissementId}),
      );
      if (response.statusCode == 201) {
        await _loadBatiments();
        _showSnack('Bâtiment ajouté avec succès', Colors.green);
      } else {
        _showSnack('Erreur lors de l\'ajout : ${response.statusCode}', Colors.redAccent);
      }
    } catch (e) {
      _showSnack('Erreur : $e', Colors.redAccent);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── Modifier ──────────────────────────────────────────────────
  Future<void> _modifierBatiment(int index, String nom, String type, String etablissement) async {
    setState(() => _isLoading = true);
    try {
      final etablissementId = int.tryParse(etablissement.split(' ').last) ?? 1;
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/administration/batiments/${batiments[index]['id']}/'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'nom': nom, 'type': type, 'etablissement': etablissementId}),
      );
      if (response.statusCode == 200) {
        await _loadBatiments();
        _showSnack('Bâtiment modifié avec succès', Colors.green);
      } else {
        _showSnack('Erreur lors de la modification : ${response.statusCode}', Colors.redAccent);
      }
    } catch (e) {
      _showSnack('Erreur : $e', Colors.redAccent);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── Supprimer ─────────────────────────────────────────────────
  Future<void> _supprimerBatiment(int index) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Confirmer la suppression', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 15, color: _kDark)),
        content: Text('Voulez-vous supprimer "${batiments[index]['nom']}" ?', style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler', style: TextStyle(fontFamily: 'Montserrat', color: _kPrimary))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
            child: const Text('Supprimer', style: TextStyle(fontFamily: 'Montserrat')),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _isLoading = true);
    try {
      final response = await http.delete(Uri.parse('${ApiConfig.baseUrl}/api/administration/batiments/${batiments[index]['id']}/'), headers: AuthService.authHeaders);
      if (response.statusCode == 204) {
        await _loadBatiments();
        _showSnack('Bâtiment supprimé', Colors.green);
      } else {
        _showSnack('Erreur suppression : ${response.statusCode}', Colors.redAccent);
      }
    } catch (e) {
      _showSnack('Erreur : $e', Colors.redAccent);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Montserrat')),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ));
  }

  // ── Dialog ajout / édition ────────────────────────────────────
  void _openFormDialog({int? editIndex}) {
    final formKey          = GlobalKey<FormState>();
    final nomCtrl          = TextEditingController(text: editIndex != null ? batiments[editIndex]['nom'] : '');
    final typeCtrl         = TextEditingController(text: editIndex != null ? batiments[editIndex]['type'] : '');
    String? selectedEtab   = editIndex != null ? 'Etablissement ${batiments[editIndex]['etablissement']}' : null;
    final isEdit           = editIndex != null;

    InputDecoration deco(String label, {Widget? suffix}) => InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[500], fontSize: 13, fontFamily: 'Montserrat'),
      floatingLabelStyle: const TextStyle(color: _kPrimary, fontSize: 12, fontFamily: 'Montserrat'),
      border:             OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder:      OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
      focusedBorder:      OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: _kPrimary, width: 1.5)),
      errorBorder:        OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Colors.redAccent)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFE8EAF6), shape: BoxShape.circle),
                child: Icon(isEdit ? Icons.edit_outlined : Icons.add_business_outlined, color: _kPrimary, size: 20),
              ),
              const SizedBox(width: 12),
              Text(isEdit ? 'Modifier le bâtiment' : 'Ajouter un bâtiment',
                style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 15, color: _kDark)),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  // Nom
                  TextFormField(
                    controller: nomCtrl,
                    style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                    decoration: deco('Nom du bâtiment *'),
                    validator: (v) => v == null || v.isEmpty ? 'Champ obligatoire' : null,
                  ),
                  const SizedBox(height: 14),
                  // Type
                  TextFormField(
                    controller: typeCtrl,
                    style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                    decoration: deco('Type *'),
                    validator: (v) => v == null || v.isEmpty ? 'Champ obligatoire' : null,
                  ),
                  const SizedBox(height: 14),
                  // Établissement
                  DropdownButtonFormField<String>(
                    value: selectedEtab,
                    decoration: deco('Établissement *'),
                    style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat', color: Colors.black87),
                    dropdownColor: Colors.white,
                    items: etablissementsDisponibles.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontFamily: 'Montserrat')))).toList(),
                    onChanged: (v) => setDlgState(() => selectedEtab = v),
                    validator: (v) => v == null ? 'Champ obligatoire' : null,
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler', style: TextStyle(fontFamily: 'Montserrat', color: _kAccent)),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(ctx);
                if (isEdit) {
                  _modifierBatiment(editIndex!, nomCtrl.text, typeCtrl.text, selectedEtab!);
                } else {
                  _ajouterBatiment(nomCtrl.text, typeCtrl.text, selectedEtab!);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary, foregroundColor: Colors.white, elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                textStyle: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600),
              ),
              child: Text(isEdit ? 'Enregistrer' : 'Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Filtrage ──────────────────────────────────────────────────
  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return batiments;
    final q = _searchQuery.toLowerCase();
    return batiments.where((b) =>
      b['nom'].toString().toLowerCase().contains(q) ||
      b['type'].toString().toLowerCase().contains(q)
    ).toList();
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
        title: const Text('Gestion des bâtiments', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _loadBatiments, tooltip: 'Actualiser'),
          const SizedBox(width: 8),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openFormDialog(),
        backgroundColor: _kPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600)),
      ),

      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _kPrimary))
          : _error != null
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off, size: 64, color: _kAccent),
          const SizedBox(height: 16),
          Text('Erreur de connexion', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 18, color: Colors.grey[700])),
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.grey[500]), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton.icon(
                onPressed: _loadBatiments,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer', style: TextStyle(fontFamily: 'Montserrat')),
                style: ElevatedButton.styleFrom(backgroundColor: _kPrimary, foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _redirectToLogin,
                icon: const Icon(Icons.login, color: _kPrimary),
                label: const Text('Se connecter', style: TextStyle(fontFamily: 'Montserrat', color: _kPrimary)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: _kPrimary), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final filtered = _filtered;
    return RefreshIndicator(
      onRefresh: _loadBatiments,
      color: _kPrimary,
      child: CustomScrollView(
        slivers: [
          // ── Stats ──
          SliverToBoxAdapter(
            child: Container(
              color: _kPrimary,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Row(
                children: [
                  _statCard(Icons.business, 'Total', batiments.length),
                  const SizedBox(width: 12),
                  _statCard(Icons.search, 'Résultats', filtered.length),
                  const SizedBox(width: 12),
                  _statCard(Icons.domain, 'Établissements', etablissementsDisponibles.length),
                ],
              ),
            ),
          ),

          // ── Titre + recherche ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Row(
                children: [
                  const Text('Bâtiments', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 18, color: _kDark)),
                  const Spacer(),
                  SizedBox(
                    width: 220,
                    height: 40,
                    child: TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      style: const TextStyle(fontSize: 13, fontFamily: 'Montserrat'),
                      decoration: InputDecoration(
                        hintText: 'Rechercher...',
                        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13, fontFamily: 'Montserrat'),
                        prefixIcon: Icon(Icons.search, size: 18, color: Colors.grey[400]),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                        border:         OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                        enabledBorder:  OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                        focusedBorder:  OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _kPrimary)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── En-tête tableau ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      decoration: BoxDecoration(color: _kBg, borderRadius: const BorderRadius.vertical(top: Radius.circular(12))),
                      child: const Row(
                        children: [
                          Expanded(flex: 4, child: _TH('Bâtiment')),
                          Expanded(flex: 3, child: _TH('Type')),
                          Expanded(flex: 3, child: _TH('Établissement')),
                          SizedBox(width: 80),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                ),
              ),
            ),
          ),

          // ── Lignes ou vide ──
          filtered.isEmpty
              ? SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Container(
                      color: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.search_off, size: 48, color: Colors.grey[300]),
                            const SizedBox(height: 12),
                            Text('Aucun bâtiment trouvé', style: TextStyle(fontFamily: 'Montserrat', color: Colors.grey[500], fontSize: 14)),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final b = filtered[index];
                      final isLast = index == filtered.length - 1;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: _BatimentRow(
                          batiment: b,
                          isLast: isLast,
                          isEven: index.isEven,
                          onEdit: () => _openFormDialog(editIndex: batiments.indexOf(b)),
                          onDelete: () => _supprimerBatiment(batiments.indexOf(b)),
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),

          // ── Pied tableau ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: Text(
                  '${filtered.length} résultat(s) sur ${batiments.length}',
                  style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[500]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(IconData icon, String label, int value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white24)),
        child: Row(
          children: [
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle), child: Icon(icon, color: Colors.white, size: 18)),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$value', style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 20, color: Colors.white)),
                Text(label, style: TextStyle(fontFamily: 'Montserrat', fontSize: 11, color: Colors.white.withOpacity(0.75))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── En-tête colonne ────────────────────────────────────────────
class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w700, fontSize: 12, color: _kPrimary, letterSpacing: 0.3));
  }
}

// ── Ligne bâtiment ─────────────────────────────────────────────
class _BatimentRow extends StatelessWidget {
  final Map<String, dynamic> batiment;
  final bool isLast;
  final bool isEven;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BatimentRow({required this.batiment, required this.isLast, required this.isEven, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final nom  = batiment['nom']  as String;
    final type = batiment['type'] as String;
    final etab = batiment['etablissement'] as String;

    return Container(
      decoration: BoxDecoration(
        color: isEven ? Colors.white : const Color(0xFFFAFBFF),
        borderRadius: isLast ? const BorderRadius.vertical(bottom: Radius.circular(12)) : BorderRadius.zero,
        boxShadow: isLast ? [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))] : null,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                // Nom + avatar
                Expanded(
                  flex: 4,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFE8EAF6),
                        child: Text(nom.isNotEmpty ? nom[0].toUpperCase() : 'B',
                          style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 14, color: _kPrimary)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(nom,
                          style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87),
                          overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
                // Type
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFE8EAF6), borderRadius: BorderRadius.circular(20)),
                    child: Text(type, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 11, fontWeight: FontWeight.w600, color: _kPrimary), textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
                  ),
                ),
                // Établissement
                Expanded(
                  flex: 3,
                  child: Text('Établissement $etab',
                    style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.black54),
                    overflow: TextOverflow.ellipsis),
                ),
                // Actions
                SizedBox(
                  width: 80,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18, color: _kPrimary),
                        tooltip: 'Modifier',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: onEdit,
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                        tooltip: 'Supprimer',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: onDelete,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!isLast) const Divider(height: 1, indent: 20, endIndent: 20),
        ],
      ),
    );
  }
}