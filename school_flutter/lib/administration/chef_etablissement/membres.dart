import 'dart:convert';
import 'dart:math';
import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/config/api_config.dart';

// ── Design constants ─────────────────────────────────────────────
const Color _kPrimary  = Color(0xFF3346A2);
const Color _kDark     = Color(0xFF1A237E);
const Color _kAccent   = Color(0xFF7587C2);
const Color _kBg       = Color(0xFFF0F2FA);

// ── Couleurs par rôle ─────────────────────────────────────────────
enum Role { enseignant, eleve, caissier, censeur }

Color _roleColor(Role role) {
  switch (role) {
    case Role.enseignant: return _kPrimary;
    case Role.eleve:      return const Color(0xFF2E7D32);
    case Role.caissier:   return const Color(0xFFE65100);
    case Role.censeur:    return const Color(0xFF7B1FA2);
  }
}

Color _roleBg(Role role) {
  switch (role) {
    case Role.enseignant: return const Color(0xFFE8EAF6);
    case Role.eleve:      return const Color(0xFFE8F5E9);
    case Role.caissier:   return const Color(0xFFFFF3E0);
    case Role.censeur:    return const Color(0xFFF3E5F5);
  }
}

IconData _roleIcon(Role role) {
  switch (role) {
    case Role.enseignant: return Icons.school;
    case Role.eleve:      return Icons.person;
    case Role.caissier:   return Icons.account_balance_wallet;
    case Role.censeur:    return Icons.assignment_ind;
  }
}

String _roleLabel(Role role) {
  switch (role) {
    case Role.enseignant: return 'Enseignant';
    case Role.eleve:      return 'Élève';
    case Role.caissier:   return 'Caissier';
    case Role.censeur:    return 'Censeur';
  }
}

// ════════════════════════════════════════════════════════════════
//  PAGE MEMBRES
// ════════════════════════════════════════════════════════════════
class MembresPage extends StatefulWidget {
  const MembresPage({super.key});

  @override
  State<MembresPage> createState() => _MembresPageState();
}

class _MembresPageState extends State<MembresPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Map<String, dynamic>> _teachers = [];
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _cashiers = [];
  List<Map<String, dynamic>> _censors  = [];

  bool _isLoadingTeachers = true;
  bool _isLoadingStudents = true;
  bool _isLoadingCashiers = true;
  bool _isLoadingCensors  = true;

  String _searchQuery = '';

  int get _total => _teachers.length + _students.length + _cashiers.length + _censors.length;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadTeachers(), _loadStudents(), _loadCashiers(), _loadCensors()]);
  }

  Future<void> _loadTeachers() async => _fetchList('${ApiConfig.baseUrl}/api/utilisateurs/profilEnseignant/', (d) => _teachers = d, () => _isLoadingTeachers = false);
  Future<void> _loadStudents()  async => _fetchList('${ApiConfig.baseUrl}/api/scolarite/inscriptions/', (d) => _students = d, () => _isLoadingStudents = false);
  Future<void> _loadCashiers()  async => _fetchList('${ApiConfig.baseUrl}/api/utilisateurs/caissiers/', (d) => _cashiers = d, () => _isLoadingCashiers = false);
  Future<void> _loadCensors()   async => _fetchList('${ApiConfig.baseUrl}/api/utilisateurs/censeurs/', (d) => _censors = d, () => _isLoadingCensors = false);

  Future<void> _fetchList(String endpoint, Function(List<Map<String, dynamic>>) onSuccess, Function() onFinish) async {
    try {
      final resp = await http.get(Uri.parse(endpoint), headers: AuthService.authHeaders);
      if (resp.statusCode != 200) throw Exception('Code ${resp.statusCode}');
      final body = jsonDecode(resp.body);
      final raw = body is List ? body : (body['results'] ?? body['enseignants'] ?? body['eleves'] ?? body['caissiers'] ?? body['censeurs'] ?? []);
      onSuccess(List<Map<String, dynamic>>.from(raw));
    } catch (e) {
      debugPrint('❌ $endpoint → $e');
    } finally {
      if (mounted) setState(onFinish);
    }
  }

  // ── Suppression ───────────────────────────────────────────────
  Future<void> _deleteMember(Map<String, dynamic> item, Role role) async {
    final endpoint = {
      Role.enseignant: '${ApiConfig.baseUrl}/api/utilisateurs/profilEnseignant/${item['profil_id']}/',
      Role.eleve:      '${ApiConfig.baseUrl}/api/utilisateurs/eleves/${item['id']}/',
      Role.caissier:   '${ApiConfig.baseUrl}/api/utilisateurs/caissiers/${item['id']}/',
      Role.censeur:    '${ApiConfig.baseUrl}/api/utilisateurs/censeurs/${item['id']}/',
    }[role]!;

    try {
      final resp = await http.delete(Uri.parse(endpoint), headers: AuthService.authHeaders);
      if (resp.statusCode == 204) {
        setState(() {
          if (role == Role.enseignant) _teachers.remove(item);
          if (role == Role.eleve)      _students.remove(item);
          if (role == Role.caissier)   _cashiers.remove(item);
          if (role == Role.censeur)    _censors.remove(item);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Membre supprimé'), backgroundColor: Colors.green),
        );
      } else {
        throw Exception('Erreur ${resp.statusCode}');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Suppression échouée : $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _handleMenu(String value, Map<String, dynamic> item, Role role) async {
    if (value == 'delete') {
      final bool? ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text('Supprimer ce membre ?', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, color: _kDark)),
          content: Text('${item['prenom']} ${item['nom']} sera définitivement retiré.', style: const TextStyle(fontFamily: 'Montserrat')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ANNULER', style: TextStyle(fontFamily: 'Montserrat', color: _kPrimary))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('SUPPRIMER', style: TextStyle(fontFamily: 'Montserrat')),
            ),
          ],
        ),
      );
      if (ok == true) _deleteMember(item, role);
    }
  }

  // ── Filtrage ──────────────────────────────────────────────────
  List<Map<String, dynamic>> _filter(List<Map<String, dynamic>> list) {
    if (_searchQuery.isEmpty) return list;
    final q = _searchQuery.toLowerCase();
    return list.where((item) {
      final name = '${item['prenom'] ?? ''} ${item['nom'] ?? ''}'.toLowerCase();
      final email = (item['email'] ?? '').toString().toLowerCase();
      return name.contains(q) || email.contains(q);
    }).toList();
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
        title: const Text('Membres', style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              setState(() {
                _isLoadingTeachers = true;
                _isLoadingStudents = true;
                _isLoadingCashiers = true;
                _isLoadingCensors  = true;
              });
              _loadAll();
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontFamily: 'Montserrat', fontSize: 12),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: [
            _tab('Enseignants', _teachers.length, Role.enseignant),
            _tab('Élèves', _students.length, Role.eleve),
            _tab('Caissiers', _cashiers.length, Role.caissier),
            _tab('Censeurs', _censors.length, Role.censeur),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTabContent(_teachers, _isLoadingTeachers, Role.enseignant),
          _buildTabContent(_students, _isLoadingStudents, Role.eleve),
          _buildTabContent(_cashiers, _isLoadingCashiers, Role.caissier),
          _buildTabContent(_censors,  _isLoadingCensors,  Role.censeur),
        ],
      ),
    );
  }

  Tab _tab(String label, int count, Role role) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_roleIcon(role), size: 14),
          const SizedBox(width: 5),
          Text(label),
          const SizedBox(width: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
            child: Text('$count', style: const TextStyle(fontSize: 10, fontFamily: 'Montserrat', fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ── Contenu d'un onglet ───────────────────────────────────────
  Widget _buildTabContent(List<Map<String, dynamic>> list, bool isLoading, Role role) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: _kPrimary));
    }

    final filtered = _filter(list);

    return CustomScrollView(
      slivers: [
        // ── Bande stats ──
        SliverToBoxAdapter(
          child: Container(
            color: _kPrimary,
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Row(
              children: [
                _statCard(Icons.people, 'Total membres', _total),
                const SizedBox(width: 12),
                _statCard(_roleIcon(role), _roleLabel(role) + 's', list.length),
                const SizedBox(width: 12),
                _statCard(Icons.search, 'Résultats', filtered.length),
              ],
            ),
          ),
        ),

        // ── Barre recherche + titre ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Row(
              children: [
                Text(
                  '${_roleLabel(role)}s',
                  style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 18, color: _kDark),
                ),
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
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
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
                    decoration: BoxDecoration(color: _kBg, borderRadius: const BorderRadius.vertical(top: Radius.circular(12))),
                    child: Row(
                      children: [
                        Expanded(flex: 4, child: _headerCell('Nom & Prénom')),
                        if (role != Role.eleve) Expanded(flex: 3, child: _headerCell('Email')),
                        if (role == Role.eleve) Expanded(flex: 3, child: _headerCell('Classe')),
                        Expanded(flex: 2, child: _headerCell('Rôle')),
                        const SizedBox(width: 40),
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
                          Text('Aucun résultat', style: TextStyle(fontFamily: 'Montserrat', color: Colors.grey[500], fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = filtered[index];
                    final isLast = index == filtered.length - 1;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _MemberRow(
                        item: item,
                        role: role,
                        isLast: isLast,
                        isEven: index.isEven,
                        onMenu: (value) => _handleMenu(value, item, role),
                      ),
                    );
                  },
                  childCount: filtered.length,
                ),
              ),

        // ── Pied tableau ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
              ),
              child: Text(
                '${filtered.length} résultat(s) sur ${list.length}',
                style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[500]),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Stat card (bande bleue) ───────────────────────────────────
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

  Widget _headerCell(String text) {
    return Text(
      text,
      style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w700, fontSize: 12, color: _kPrimary, letterSpacing: 0.3),
    );
  }
}

// ════════════════════════════════════════════════════════════════
//  LIGNE DU TABLEAU
// ════════════════════════════════════════════════════════════════
class _MemberRow extends StatelessWidget {
  final Map<String, dynamic> item;
  final Role role;
  final bool isLast;
  final bool isEven;
  final Function(String) onMenu;

  const _MemberRow({
    required this.item,
    required this.role,
    required this.isLast,
    required this.isEven,
    required this.onMenu,
  });

  String _firstChar(String s) => s.isEmpty ? '' : s.characters.first;

  @override
  Widget build(BuildContext context) {
    final first = item['prenom'] ?? '';
    final last  = item['nom']    ?? '';
    final email = item['email']  ?? '—';
    final classe = item['classe'] ?? '—';
    final color = _roleColor(role);
    final bg    = _roleBg(role);

    return Container(
      decoration: BoxDecoration(
        color: isEven ? Colors.white : const Color(0xFFFAFBFF),
        borderRadius: isLast ? const BorderRadius.vertical(bottom: Radius.circular(12)) : BorderRadius.zero,
        boxShadow: isLast ? [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))] : null,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
            child: Row(
              children: [
                // Avatar initiales
                Expanded(
                  flex: 4,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: bg,
                        child: Text(
                          '${_firstChar(first)}${_firstChar(last)}',
                          style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 13, color: color),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$first $last',
                              style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (role == Role.enseignant)
                              Text(item['specialite'] ?? '', style: TextStyle(fontFamily: 'Montserrat', fontSize: 11, color: Colors.grey[500]), overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Email ou Classe
                Expanded(
                  flex: 3,
                  child: Text(
                    role == Role.eleve ? classe : email,
                    style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.black54),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Badge rôle
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      _roleLabel(role),
                      style: TextStyle(fontFamily: 'Montserrat', fontSize: 11, fontWeight: FontWeight.w600, color: color),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                // Menu ⋮
                SizedBox(
                  width: 40,
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 18, color: Colors.black45),
                    padding: EdgeInsets.zero,
                    onSelected: onMenu,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'view',
                        child: Row(children: [Icon(Icons.visibility_outlined, size: 16, color: _kPrimary), const SizedBox(width: 8), const Text('Voir détail', style: TextStyle(fontFamily: 'Montserrat', fontSize: 13))]),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(children: [Icon(Icons.edit_outlined, size: 16, color: _kPrimary), const SizedBox(width: 8), const Text('Modifier', style: TextStyle(fontFamily: 'Montserrat', fontSize: 13))]),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(children: [const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent), const SizedBox(width: 8), const Text('Supprimer', style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.redAccent))]),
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