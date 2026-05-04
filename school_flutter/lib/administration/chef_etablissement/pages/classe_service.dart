import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';

// ── Design constants ─────────────────────────────────────────────
const Color _kPrimary = Color(0xFF3346A2);
const Color _kDark    = Color(0xFF1A237E);
const Color _kAccent  = Color(0xFF7587C2);
const Color _kBg      = Color(0xFFF0F2FA);

class ClassePage extends StatefulWidget {
  const ClassePage({super.key});

  @override
  State<ClassePage> createState() => _ClassePageState();
}

class _ClassePageState extends State<ClassePage> {
  List<Map<String, dynamic>> classes = [];
  bool    _isLoading   = false;
  String? _error;
  String  _searchQuery = '';

  final String baseUrl = '${ApiConfig.baseUrl}/api/administration/classes/';

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await AuthService.loadUserInfo();
    if (AuthService.token == null) {
      setState(() => _error = 'Aucun token trouvé. Veuillez vous reconnecter.');
      return;
    }
    _fetchClasses();
  }

  // ── Chargement ────────────────────────────────────────────────
  Future<void> _fetchClasses() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final response = await http.get(Uri.parse(baseUrl), headers: AuthService.authHeaders);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          classes = (data is List) ? List<Map<String, dynamic>>.from(data) : [];
        });
      } else if (response.statusCode == 401) {
        await AuthService.clear();
        setState(() => _error = 'Token expiré. Veuillez vous reconnecter.');
      } else {
        setState(() => _error = 'Erreur serveur (${response.statusCode})');
      }
    } catch (e) {
      setState(() => _error = 'Erreur : $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── CRUD ─────────────────────────────────────────────────────
  Future<void> _saveClasse(String niveau, {int? id}) async {
    try {
      final url  = id == null ? baseUrl : '$baseUrl$id/';
      final body = jsonEncode({'niveau': niveau});
      final response = id == null
          ? await http.post(Uri.parse(url), headers: AuthService.authHeaders, body: body)
          : await http.put(Uri.parse(url),  headers: AuthService.authHeaders, body: body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        _showSnack(id == null ? 'Niveau ajouté avec succès' : 'Niveau modifié avec succès', Colors.green);
        _fetchClasses();
      } else if (response.statusCode == 401) {
        await AuthService.clear();
        setState(() => _error = 'Token expiré.');
      } else {
        _showSnack('Erreur : ${response.statusCode}', Colors.redAccent);
      }
    } catch (e) {
      _showSnack('Erreur : $e', Colors.redAccent);
    }
  }

  Future<void> _deleteClasse(int index) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Confirmer la suppression',
            style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 15, color: _kDark)),
        content: Text('Voulez-vous supprimer le niveau "${classes[index]['niveau']}" ?',
            style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler', style: TextStyle(fontFamily: 'Montserrat', color: _kPrimary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent, elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
            child: const Text('Supprimer', style: TextStyle(fontFamily: 'Montserrat')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl${classes[index]['id']}/'),
        headers: AuthService.authHeaders,
      );
      if (response.statusCode == 204) {
        _showSnack('Niveau supprimé', Colors.green);
        _fetchClasses();
      } else {
        _showSnack('Erreur suppression : ${response.statusCode}', Colors.redAccent);
      }
    } catch (e) {
      _showSnack('Erreur : $e', Colors.redAccent);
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

  // ── Dialog formulaire ─────────────────────────────────────────
  void _openFormDialog({int? editIndex}) {
    final formKey    = GlobalKey<FormState>();
    final c          = editIndex != null ? classes[editIndex] : null;
    final niveauCtrl = TextEditingController(text: c?['niveau'] ?? '');
    final isEdit     = editIndex != null;

    InputDecoration deco(String label) => InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[500], fontSize: 13, fontFamily: 'Montserrat'),
      floatingLabelStyle: const TextStyle(color: _kPrimary, fontSize: 12, fontFamily: 'Montserrat'),
      border:        OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: _kPrimary, width: 1.5)),
      errorBorder:   OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Colors.redAccent)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      filled: true,
      fillColor: Colors.white,
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(color: Color(0xFFE8EAF6), shape: BoxShape.circle),
              child: Icon(isEdit ? Icons.edit_outlined : Icons.layers_outlined, color: _kPrimary, size: 20),
            ),
            const SizedBox(width: 12),
            Text(isEdit ? 'Modifier le niveau' : 'Ajouter un niveau',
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
                TextFormField(
                  controller: niveauCtrl,
                  style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                  decoration: deco('Niveau de la classe *'),
                  validator: (v) => v == null || v.isEmpty ? 'Champ obligatoire' : null,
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
              _saveClasse(niveauCtrl.text, id: c?['id']);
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
    );
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return classes;
    final q = _searchQuery.toLowerCase();
    return classes.where((c) =>
      c['niveau'].toString().toLowerCase().contains(q)
    ).toList();
  }

  // ── Build ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kPrimary,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Gestion des niveaux',
            style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _fetchClasses),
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
              : RefreshIndicator(
                  onRefresh: _fetchClasses,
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
                              _statCard(Icons.layers_outlined, 'Total niveaux', classes.length),
                              const SizedBox(width: 12),
                              _statCard(Icons.school_outlined, 'Établissement',
                                  classes.where((c) => c['etablissement'] != null).length),
                              const SizedBox(width: 12),
                              _statCard(Icons.search, 'Résultats', filtered.length),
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
                              const Text('Niveaux',
                                  style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 18, color: _kDark)),
                              const Spacer(),
                              SizedBox(
                                width: 220, height: 40,
                                child: TextField(
                                  onChanged: (v) => setState(() => _searchQuery = v),
                                  style: const TextStyle(fontSize: 13, fontFamily: 'Montserrat'),
                                  decoration: InputDecoration(
                                    hintText: 'Rechercher...',
                                    hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13, fontFamily: 'Montserrat'),
                                    prefixIcon: Icon(Icons.search, size: 18, color: Colors.grey[400]),
                                    filled: true, fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                                    border:        OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _kPrimary)),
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
                                  decoration: const BoxDecoration(color: _kBg, borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
                                  child: const Row(
                                    children: [
                                      Expanded(flex: 5, child: _TH('Niveau')),
                                      Expanded(flex: 4, child: _TH('Établissement')),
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

                      // ── Lignes ──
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
                                        Text('Aucun niveau trouvé',
                                            style: TextStyle(fontFamily: 'Montserrat', color: Colors.grey[500], fontSize: 14)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final c = filtered[index];
                                  final realIndex = classes.indexWhere((cl) => cl['id'] == c['id']);
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 24),
                                    child: _NiveauRow(
                                      classe: c,
                                      isLast: index == filtered.length - 1,
                                      isEven: index.isEven,
                                      onEdit: () => _openFormDialog(editIndex: realIndex),
                                      onDelete: () => _deleteClasse(realIndex),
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
                            child: Text('${filtered.length} résultat(s) sur ${classes.length}',
                                style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[500])),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off, size: 64, color: _kAccent),
          const SizedBox(height: 16),
          Text('Erreur de connexion',
              style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 18, color: Colors.grey[700])),
          const SizedBox(height: 8),
          Text(_error!,
              style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.grey[500]),
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _fetchClasses,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer', style: TextStyle(fontFamily: 'Montserrat')),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary, foregroundColor: Colors.white, elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white24)),
        child: Row(
          children: [
            Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 18)),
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

  @override
  void dispose() {
    super.dispose();
  }
}

// ── En-tête colonne ────────────────────────────────────────────
class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w700, fontSize: 12, color: _kPrimary, letterSpacing: 0.3));
  }
}

// ── Ligne niveau ───────────────────────────────────────────────
class _NiveauRow extends StatelessWidget {
  final Map<String, dynamic> classe;
  final bool isLast;
  final bool isEven;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _NiveauRow({
    required this.classe,
    required this.isLast,
    required this.isEven,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final niveau        = classe['niveau']?.toString() ?? '';
    final etablissement = classe['etablissement']?.toString();

    return Container(
      decoration: BoxDecoration(
        color: isEven ? Colors.white : const Color(0xFFFAFBFF),
        borderRadius: isLast ? const BorderRadius.vertical(bottom: Radius.circular(12)) : BorderRadius.zero,
        boxShadow: isLast
            ? [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))]
            : null,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                // Niveau + avatar
                Expanded(
                  flex: 5,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFE8EAF6),
                        child: Text(
                          niveau.isNotEmpty ? niveau[0].toUpperCase() : 'N',
                          style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 14, color: _kPrimary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(niveau,
                            style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
                // Établissement badge
                Expanded(
                  flex: 4,
                  child: etablissement != null
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: const Color(0xFFE8EAF6), borderRadius: BorderRadius.circular(20)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.school_outlined, size: 13, color: _kPrimary),
                              const SizedBox(width: 4),
                              Text('Étab. $etablissement',
                                  style: const TextStyle(fontFamily: 'Montserrat', fontSize: 11, fontWeight: FontWeight.w600, color: _kPrimary)),
                            ],
                          ),
                        )
                      : Text('—', style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.grey[400])),
                ),
                // Actions
                SizedBox(
                  width: 80,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18, color: _kPrimary),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: onEdit),
                      const SizedBox(width: 12),
                      IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: onDelete),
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