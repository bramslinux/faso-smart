import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';

// ── Design constants ─────────────────────────────────────────────
const Color _kPrimary = Color(0xFF3346A2);
const Color _kDark    = Color(0xFF1A237E);
const Color _kAccent  = Color(0xFF7587C2);
const Color _kBg      = Color(0xFFF0F2FA);

class PeriodePage extends StatefulWidget {
  const PeriodePage({super.key});

  @override
  State<PeriodePage> createState() => _PeriodePageState();
}

class _PeriodePageState extends State<PeriodePage> {
  List<Map<String, dynamic>> periodes = [];
  bool    _isLoading   = false;
  String  _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadPeriodes();
  }

  // ── Chargement ────────────────────────────────────────────────
  Future<void> _loadPeriodes() async {
    setState(() => _isLoading = true);
    await AuthService.loadTokens();
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/administration/periodes/'),
        headers: AuthService.authHeaders,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          periodes = (data is List ? data : data['results'])
              .map<Map<String, dynamic>>((p) => {
                    'id':             p['id'],
                    'annee_scolaire': p['annee_scolaire'] ?? '',
                    'debut':          p['debut'] ?? '',
                    'fin':            p['fin'] ?? '',
                    'etablissement':  p['etablissement'],
                  })
              .toList();
        });
      } else {
        debugPrint('Erreur GET: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      debugPrint('Erreur périodes : $e');
    }
    setState(() => _isLoading = false);
  }

  // ── CRUD ─────────────────────────────────────────────────────
  Future<void> _ajouterPeriode(String anneeScolaire, String debut, String fin) async {
    final etablissementId = AuthService.userInfo?['etablissement'] ?? 1;
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/administration/periodes/'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'annee_scolaire':   anneeScolaire,
          'debut':            debut,
          'fin':              fin,
          'etablissement_id': etablissementId,
        }),
      );
      if (response.statusCode == 201) {
        _showSnack('Période ajoutée avec succès', Colors.green);
        _loadPeriodes();
      } else {
        _showSnack('Erreur : ${response.statusCode}', Colors.redAccent);
      }
    } catch (e) {
      _showSnack('Erreur : $e', Colors.redAccent);
    }
  }

  Future<void> _modifierPeriode(int index, String anneeScolaire, String debut, String fin) async {
    final etablissementId = AuthService.userInfo?['etablissement'] ?? 1;
    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/administration/periodes/${periodes[index]['id']}/'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'annee_scolaire':   anneeScolaire,
          'debut':            debut,
          'fin':              fin,
          'etablissement_id': etablissementId,
        }),
      );
      if (response.statusCode == 200) {
        _showSnack('Période modifiée avec succès', Colors.green);
        _loadPeriodes();
      } else {
        _showSnack('Erreur : ${response.statusCode}', Colors.redAccent);
      }
    } catch (e) {
      _showSnack('Erreur : $e', Colors.redAccent);
    }
  }

  Future<void> _supprimerPeriode(int index) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Confirmer la suppression',
            style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 15, color: _kDark)),
        content: Text('Voulez-vous supprimer la période "${periodes[index]['annee_scolaire']}" ?',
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
        Uri.parse('${ApiConfig.baseUrl}/api/administration/periodes/${periodes[index]['id']}/'),
        headers: AuthService.authHeaders,
      );
      if (response.statusCode == 204) {
        _showSnack('Période supprimée', Colors.green);
        _loadPeriodes();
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
    final p             = editIndex != null ? periodes[editIndex] : null;
    final anneeCtrl     = TextEditingController(text: p?['annee_scolaire'] ?? '');
    final debutCtrl     = TextEditingController(text: p?['debut'] ?? '');
    final finCtrl       = TextEditingController(text: p?['fin'] ?? '');
    final isEdit        = editIndex != null;

    InputDecoration deco(String label, {Widget? suffix}) => InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[500], fontSize: 13, fontFamily: 'Montserrat'),
      floatingLabelStyle: const TextStyle(color: _kPrimary, fontSize: 12, fontFamily: 'Montserrat'),
      border:        OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: _kPrimary, width: 1.5)),
      errorBorder:   OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Colors.redAccent)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
    );

    Future<void> pickDate(BuildContext ctx, TextEditingController ctrl) async {
      final date = await showDatePicker(
        context: ctx,
        initialDate: DateTime.tryParse(ctrl.text) ?? DateTime.now(),
        firstDate: DateTime(2020),
        lastDate: DateTime(2035),
        builder: (ctx, child) => Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(primary: _kPrimary),
          ),
          child: child!,
        ),
      );
      if (date != null) ctrl.text = date.toIso8601String().split('T')[0];
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Color(0xFFE8EAF6), shape: BoxShape.circle),
                child: Icon(isEdit ? Icons.edit_outlined : Icons.date_range_outlined, color: _kPrimary, size: 20),
              ),
              const SizedBox(width: 12),
              Text(isEdit ? 'Modifier la période' : 'Ajouter une période',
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
                  // Année scolaire
                  TextFormField(
                    controller: anneeCtrl,
                    style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                    decoration: deco('Année scolaire *'),
                    validator: (v) => v == null || v.isEmpty ? 'Champ obligatoire' : null,
                  ),
                  const SizedBox(height: 14),
                  // Date début
                  TextFormField(
                    controller: debutCtrl,
                    readOnly: true,
                    style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                    decoration: deco('Date de début *',
                        suffix: const Icon(Icons.calendar_today_outlined, size: 18, color: _kAccent)),
                    onTap: () => pickDate(ctx, debutCtrl),
                    validator: (v) => v == null || v.isEmpty ? 'Champ obligatoire' : null,
                  ),
                  const SizedBox(height: 14),
                  // Date fin
                  TextFormField(
                    controller: finCtrl,
                    readOnly: true,
                    style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                    decoration: deco('Date de fin *',
                        suffix: const Icon(Icons.calendar_today_outlined, size: 18, color: _kAccent)),
                    onTap: () => pickDate(ctx, finCtrl),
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
                  _modifierPeriode(editIndex!, anneeCtrl.text, debutCtrl.text, finCtrl.text);
                } else {
                  _ajouterPeriode(anneeCtrl.text, debutCtrl.text, finCtrl.text);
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

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return periodes;
    final q = _searchQuery.toLowerCase();
    return periodes.where((p) =>
      p['annee_scolaire'].toString().toLowerCase().contains(q) ||
      p['debut'].toString().toLowerCase().contains(q) ||
      p['fin'].toString().toLowerCase().contains(q)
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
        title: const Text('Gestion des périodes',
            style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _loadPeriodes),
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
          : RefreshIndicator(
              onRefresh: _loadPeriodes,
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
                          _statCard(Icons.date_range_outlined, 'Total périodes', periodes.length),
                          const SizedBox(width: 12),
                          _statCard(Icons.calendar_today_outlined, 'En cours',
                            periodes.where((p) {
                              try {
                                final now = DateTime.now();
                                final debut = DateTime.parse(p['debut']);
                                final fin   = DateTime.parse(p['fin']);
                                return now.isAfter(debut) && now.isBefore(fin);
                              } catch (_) { return false; }
                            }).length),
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
                          const Text('Périodes',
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
                                  Expanded(flex: 4, child: _TH('Année scolaire')),
                                  Expanded(flex: 3, child: _TH('Début')),
                                  Expanded(flex: 3, child: _TH('Fin')),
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
                                    Text('Aucune période trouvée',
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
                              final p = filtered[index];
                              final realIndex = periodes.indexWhere((pl) => pl['id'] == p['id']);
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: _PeriodeRow(
                                  periode: p,
                                  isLast: index == filtered.length - 1,
                                  isEven: index.isEven,
                                  onEdit: () => _openFormDialog(editIndex: realIndex),
                                  onDelete: () => _supprimerPeriode(realIndex),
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
                        child: Text('${filtered.length} résultat(s) sur ${periodes.length}',
                            style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[500])),
                      ),
                    ),
                  ),
                ],
              ),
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

// ── Ligne période ──────────────────────────────────────────────
class _PeriodeRow extends StatelessWidget {
  final Map<String, dynamic> periode;
  final bool isLast;
  final bool isEven;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PeriodeRow({
    required this.periode,
    required this.isLast,
    required this.isEven,
    required this.onEdit,
    required this.onDelete,
  });

  bool get _isActive {
    try {
      final now   = DateTime.now();
      final debut = DateTime.parse(periode['debut']);
      final fin   = DateTime.parse(periode['fin']);
      return now.isAfter(debut) && now.isBefore(fin);
    } catch (_) { return false; }
  }

  @override
  Widget build(BuildContext context) {
    final annee = periode['annee_scolaire'] as String;
    final debut = periode['debut'] as String;
    final fin   = periode['fin']   as String;
    final active = _isActive;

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
                // Année scolaire + avatar
                Expanded(
                  flex: 4,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFE8EAF6),
                        child: Text(
                          annee.isNotEmpty ? annee[0].toUpperCase() : 'P',
                          style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 14, color: _kPrimary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(annee,
                                style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87),
                                overflow: TextOverflow.ellipsis),
                            if (active)
                              Container(
                                margin: const EdgeInsets.only(top: 3),
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10)),
                                child: Text('En cours',
                                    style: TextStyle(fontFamily: 'Montserrat', fontSize: 10, fontWeight: FontWeight.w600, color: Colors.green.shade700)),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Début badge
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      const Icon(Icons.play_circle_outline, size: 14, color: _kAccent),
                      const SizedBox(width: 4),
                      Text(debut,
                          style: const TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.black54)),
                    ],
                  ),
                ),
                // Fin badge
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      const Icon(Icons.stop_circle_outlined, size: 14, color: _kAccent),
                      const SizedBox(width: 4),
                      Text(fin,
                          style: const TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.black54)),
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