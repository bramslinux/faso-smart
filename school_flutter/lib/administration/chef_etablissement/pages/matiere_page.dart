import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';

// ── Design constants (identiques à SallePage) ─────────────────
const Color _kPrimary = Color(0xFF3346A2);
const Color _kDark    = Color(0xFF1A237E);
const Color _kAccent  = Color(0xFF7587C2);
const Color _kBg      = Color(0xFFF0F2FA);

class MatierePage extends StatefulWidget {
  const MatierePage({Key? key}) : super(key: key);

  @override
  State<MatierePage> createState() => _MatierePageState();
}

class _MatierePageState extends State<MatierePage> {
  List<Map<String, dynamic>> _matieres = [];
  bool    _isLoading   = false;
  String? _error;
  String  _searchQuery = '';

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
    await _fetchMatieres();
  }

  // ── Chargement ────────────────────────────────────────────────
  Future<void> _fetchMatieres() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/scolarite/cours/'),
        headers: AuthService.authHeaders,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> raw = data is List ? data : (data['results'] ?? data['data'] ?? []);
        setState(() {
          _matieres = List<Map<String, dynamic>>.from(raw.map((m) => {
            'id':             m['id'].toString(),
            'libelle':        m['libelle'] ?? 'Inconnu',
            'volume_horaire': m['volume_horaire']?.toString() ?? '0',
          }));
        });
      } else if (response.statusCode == 401) {
        setState(() => _error = 'Non authentifié.');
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
  Future<void> _createMatiere(String libelle, String volumeHoraire) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/scolarite/cours/'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'libelle': libelle,
          'volume_horaire': int.tryParse(volumeHoraire) ?? 0,
        }),
      );
      if (response.statusCode == 201) {
        _showSnack('Matière créée avec succès', Colors.green);
        _fetchMatieres();
      } else {
        _showSnack('Erreur ajout : ${response.statusCode}', Colors.redAccent);
      }
    } catch (e) {
      _showSnack('Erreur : $e', Colors.redAccent);
    }
  }

  Future<void> _updateMatiere(String id, String libelle, String volumeHoraire) async {
    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/scolarite/cours/$id/'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'libelle': libelle,
          'volume_horaire': int.tryParse(volumeHoraire) ?? 0,
        }),
      );
      if (response.statusCode == 200) {
        _showSnack('Matière modifiée avec succès', Colors.green);
        _fetchMatieres();
      } else {
        _showSnack('Erreur modification : ${response.statusCode}', Colors.redAccent);
      }
    } catch (e) {
      _showSnack('Erreur : $e', Colors.redAccent);
    }
  }

  Future<void> _deleteMatiere(int index) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Confirmer la suppression',
          style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 15, color: _kDark),
        ),
        content: Text(
          'Voulez-vous supprimer "${_matieres[index]['libelle']}" ?',
          style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler', style: TextStyle(fontFamily: 'Montserrat', color: _kPrimary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent, elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            child: const Text('Supprimer', style: TextStyle(fontFamily: 'Montserrat')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/api/scolarite/cours/${_matieres[index]['id']}/'),
        headers: AuthService.authHeaders,
      );
      if (response.statusCode == 204) {
        _showSnack('Matière supprimée', Colors.green);
        _fetchMatieres();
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
    final formKey       = GlobalKey<FormState>();
    final matiere       = editIndex != null ? _matieres[editIndex] : null;
    final libelleCtrl   = TextEditingController(text: matiere?['libelle'] ?? '');
    final volumeCtrl    = TextEditingController(text: matiere?['volume_horaire'] ?? '');
    final isEdit        = editIndex != null;

    InputDecoration deco(String label) => InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[500], fontSize: 13, fontFamily: 'Montserrat'),
      floatingLabelStyle: const TextStyle(color: _kPrimary, fontSize: 12, fontFamily: 'Montserrat'),
      border:        OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: _kPrimary, width: 1.5)),
      errorBorder:   OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Colors.redAccent)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      filled: true, fillColor: Colors.white,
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
              child: Icon(isEdit ? Icons.edit_outlined : Icons.book_outlined, color: _kPrimary, size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              isEdit ? 'Modifier la matière' : 'Ajouter une matière',
              style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 15, color: _kDark),
            ),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                // Libellé
                TextFormField(
                  controller: libelleCtrl,
                  style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                  decoration: deco('Libellé de la matière *'),
                  validator: (v) => v == null || v.isEmpty ? 'Champ obligatoire' : null,
                ),
                const SizedBox(height: 14),
                // Volume horaire
                TextFormField(
                  controller: volumeCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                  decoration: deco('Volume horaire (heures) *'),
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
              if (isEdit) {
                _updateMatiere(matiere!['id'], libelleCtrl.text, volumeCtrl.text);
              } else {
                _createMatiere(libelleCtrl.text, volumeCtrl.text);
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
    );
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return _matieres;
    final q = _searchQuery.toLowerCase();
    return _matieres.where((m) =>
      m['libelle'].toString().toLowerCase().contains(q)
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
        title: const Text(
          'Gestion des matières',
          style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _fetchMatieres),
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
                  onRefresh: _fetchMatieres,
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
                              _statCard(Icons.book_outlined, 'Total matières', _matieres.length),
                              const SizedBox(width: 12),
                              _statCard(Icons.timer_outlined, 'Volume total (h)',
                                _matieres.fold<int>(0, (sum, m) => sum + (int.tryParse(m['volume_horaire'] ?? '0') ?? 0))),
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
                              const Text(
                                'Matières',
                                style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 18, color: _kDark),
                              ),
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
                                      Expanded(flex: 5, child: _TH('Matière')),
                                      Expanded(flex: 3, child: _TH('Volume horaire')),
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
                                        Text('Aucune matière trouvée',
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
                                  final m = filtered[index];
                                  final realIndex = _matieres.indexWhere((ml) => ml['id'] == m['id']);
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 24),
                                    child: _MatiereRow(
                                      matiere: m,
                                      isLast: index == filtered.length - 1,
                                      isEven: index.isEven,
                                      onEdit: () => _openFormDialog(editIndex: realIndex),
                                      onDelete: () => _deleteMatiere(realIndex),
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
                              '${filtered.length} résultat(s) sur ${_matieres.length}',
                              style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[500]),
                            ),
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
            onPressed: _fetchMatieres,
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
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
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
    return Text(text,
      style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w700, fontSize: 12, color: _kPrimary, letterSpacing: 0.3));
  }
}

// ── Ligne matière ──────────────────────────────────────────────
class _MatiereRow extends StatelessWidget {
  final Map<String, dynamic> matiere;
  final bool isLast;
  final bool isEven;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MatiereRow({
    required this.matiere,
    required this.isLast,
    required this.isEven,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final libelle       = matiere['libelle'] as String;
    final volumeHoraire = matiere['volume_horaire'] as String;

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
                // Libellé + avatar
                Expanded(
                  flex: 5,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFE8EAF6),
                        child: Text(
                          libelle.isNotEmpty ? libelle[0].toUpperCase() : 'M',
                          style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 14, color: _kPrimary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(libelle,
                          style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87),
                          overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
                // Volume horaire badge
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFE8EAF6), borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.timer_outlined, size: 13, color: _kPrimary),
                            const SizedBox(width: 4),
                            Text('$volumeHoraire h',
                              style: const TextStyle(fontFamily: 'Montserrat', fontSize: 11, fontWeight: FontWeight.w600, color: _kPrimary)),
                          ],
                        ),
                      ),
                    ],
                  ),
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
                        onPressed: onEdit,
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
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