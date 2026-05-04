import 'package:flutter/material.dart';
import 'package:school_flutter/administration/chef_etablissement/importation.dart';
import 'package:school_flutter/administration/chef_etablissement/notification.dart';
import 'package:school_flutter/administration/chef_etablissement/utilisateur.dart';
import 'package:school_flutter/administration/chef_etablissement/pages/salle_page.dart';
import 'package:school_flutter/administration/chef_etablissement/pages/classe_service.dart';
import 'package:school_flutter/administration/chef_etablissement/pages/matiere_page.dart';
import 'package:school_flutter/administration/chef_etablissement/pages/periode_page.dart';
import 'gestion_note.dart';
import 'package:school_flutter/administration/chef_etablissement/pages/enseignant_add.dart';
import 'package:school_flutter/administration/acceuil/pulic_home_screens.dart';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/administration/chef_etablissement/membres.dart';
import 'dart:convert';
import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'package:school_flutter/config/api_config.dart';

// ── Design constants ─────────────────────────────────────────────
const Color _kPrimary = Color(0xFF3346A2);
const Color _kDark    = Color(0xFF1A237E);
const Color _kAccent  = Color(0xFF7587C2);
const Color _kBg      = Color(0xFFF0F2FA);

// ── MyApp ────────────────────────────────────────────────────────
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SchoolMap',
      theme: ThemeData(
        primaryColor: _kPrimary,
        fontFamily: 'Montserrat',
        colorScheme: ColorScheme.fromSeed(seedColor: _kPrimary),
      ),
      home: const ChefLogin(),
    );
  }
}

// ── PAGE DE CONNEXION ─────────────────────────────────────────────
class ChefLogin extends StatefulWidget {
  const ChefLogin({super.key});

  @override
  State<ChefLogin> createState() => _ChefLoginState();
}

class _ChefLoginState extends State<ChefLogin> {
  final _formKey = GlobalKey<FormState>();
  final _subscriptionCodeController = TextEditingController();
  bool _obscureCode = true;
  bool _isLoading = false;

  Future<void> _verifySubscription() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final code = _subscriptionCodeController.text.trim();
    final uri  = Uri.parse('${ApiConfig.baseUrl}/api/administration/souscriptions/');
    try {
      final response = await http.get(uri);
      if (response.statusCode != 200) throw Exception('Erreur serveur');
      final List<dynamic> data = jsonDecode(response.body);
      final validCodes = <String>[for (final s in data) s['code_souscription'] as String];
      if (!validCodes.contains(code)) {
        _showSnack('Code de souscription invalide', Colors.redAccent);
        setState(() => _isLoading = false);
        return;
      }
      await AuthService.loadTokens();
      if (AuthService.isLoggedIn &&
          AuthService.userInfo?['role']?.toString().toLowerCase() == 'chef') {
        if (mounted) {
          Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const ChefEtablissementDashboard()));
        }
      } else {
        if (mounted) _showSnack("Veuillez d'abord vous authentifier", Colors.redAccent);
      }
    } catch (_) {
      _showSnack('Impossible de vérifier le code', Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isLoading = false);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8)],
            ),
            child: const Icon(Icons.arrow_back, color: _kDark, size: 18),
          ),
          onPressed: () => Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const PublicHomeScreen())),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE8EAF6), _kBg],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 400),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 24, offset: const Offset(0, 8))],
                ),
                padding: const EdgeInsets.all(32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Logo
                      Container(
                        width: 64, height: 64,
                        decoration: BoxDecoration(color: const Color(0xFFE8EAF6), shape: BoxShape.circle),
                        child: const Icon(Icons.school_outlined, color: _kPrimary, size: 32),
                      ),
                      const SizedBox(height: 20),
                      const Text('SchoolMap',
                          style: TextStyle(fontFamily: 'Montserrat', fontSize: 22, fontWeight: FontWeight.bold, color: _kDark)),
                      const SizedBox(height: 6),
                      Text("Souscription – Chef d'Établissement",
                          style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.grey[500]),
                          textAlign: TextAlign.center),
                      const SizedBox(height: 32),
                      // Champ code
                      TextFormField(
                        controller: _subscriptionCodeController,
                        obscureText: _obscureCode,
                        style: const TextStyle(fontFamily: 'Montserrat', fontSize: 14),
                        decoration: InputDecoration(
                          labelText: 'Code de souscription',
                          labelStyle: TextStyle(fontFamily: 'Montserrat', color: Colors.grey[500], fontSize: 13),
                          floatingLabelStyle: const TextStyle(fontFamily: 'Montserrat', color: _kPrimary, fontSize: 12),
                          filled: true, fillColor: const Color(0xFFF8F9FF),
                          border:        OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey[300]!)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey[300]!)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _kPrimary, width: 1.5)),
                          errorBorder:   OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.redAccent)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          suffixIcon: IconButton(
                            icon: Icon(_obscureCode ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                color: Colors.grey[400], size: 20),
                            onPressed: () => setState(() => _obscureCode = !_obscureCode),
                          ),
                        ),
                        validator: (v) => v == null || v.isEmpty ? 'Veuillez entrer le code de souscription' : null,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _verifySubscription,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kPrimary, foregroundColor: Colors.white, elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            textStyle: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 15),
                          ),
                          child: _isLoading
                              ? const SizedBox(width: 20, height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Valider'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _subscriptionCodeController.dispose();
    super.dispose();
  }
}

// ── DASHBOARD ─────────────────────────────────────────────────────
enum PageType {
  accueil, utilisateur, enseignant, membres,
  salles, periodes, classes, matieres,
  gestionNotes, notification, importation
}

class ChefEtablissementDashboard extends StatefulWidget {
  const ChefEtablissementDashboard({super.key});

  @override
  State<ChefEtablissementDashboard> createState() => _ChefEtablissementDashboardState();
}

class _ChefEtablissementDashboardState extends State<ChefEtablissementDashboard> {
  PageType _currentPage = PageType.accueil;

  List<Map<String, dynamic>> _teachers = [];
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _cashiers = [];
  List<Map<String, dynamic>> _censors  = [];
  bool _isLoading = true;

  int get _total => _teachers.length + _students.length + _cashiers.length + _censors.length;

  @override
  void initState() {
    super.initState();
    _loadAllStats();
  }

  Future<void> _loadAllStats() async {
    setState(() => _isLoading = true);
    await Future.wait([_loadTeachers(), _loadStudents(), _loadCashiers(), _loadCensors()]);
    setState(() => _isLoading = false);
  }

  Future<void> _loadTeachers() async => _fetchList('${ApiConfig.baseUrl}/api/utilisateurs/profilEnseignant/', (d) => _teachers = d);
  Future<void> _loadStudents() async => _fetchList('${ApiConfig.baseUrl}/api/scolarite/inscriptions/', (d) => _students = d);
  Future<void> _loadCashiers() async => _fetchList('${ApiConfig.baseUrl}/api/utilisateurs/caissiers/', (d) => _cashiers = d);
  Future<void> _loadCensors()  async => _fetchList('${ApiConfig.baseUrl}/api/utilisateurs/censeurs/',  (d) => _censors  = d);

  Future<void> _fetchList(String endpoint, Function(List<Map<String, dynamic>>) onSuccess) async {
    try {
      final resp = await http.get(Uri.parse(endpoint), headers: AuthService.authHeaders);
      if (resp.statusCode != 200) throw Exception('Code ${resp.statusCode}');
      final body = jsonDecode(resp.body);
      final raw  = body is List ? body : (body['results'] ?? body['enseignants'] ?? body['eleves'] ?? body['caissiers'] ?? body['censeurs'] ?? []);
      onSuccess(List<Map<String, dynamic>>.from(raw));
    } catch (e) {
      debugPrint('❌ $endpoint → $e');
    }
  }

  String _getTitle(PageType page) {
    const titles = {
      PageType.accueil:      'Accueil',
      PageType.utilisateur:  'Utilisateur',
      PageType.enseignant:   'Enseignant',
      PageType.membres:      'Membres',
      PageType.salles:       'Salles',
      PageType.periodes:     'Périodes',
      PageType.classes:      'Niveaux',
      PageType.matieres:     'Matières',
      PageType.gestionNotes: 'Gestion des Notes',
      PageType.notification: 'Notification',
      PageType.importation:  'Importation',
    };
    return titles[page] ?? '';
  }

  void _navigateToPage(PageType page) {
    if (page == PageType.accueil) {
      Navigator.pop(context);
      setState(() => _currentPage = page);
      return;
    }
    final widget = _buildPage(page);
    if (widget is! Container) {
      Navigator.push(context, PageRouteBuilder(
        pageBuilder: (_, __, ___) => widget,
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween(begin: const Offset(1, 0), end: Offset.zero)
              .chain(CurveTween(curve: Curves.easeInOutCubic))
              .animate(anim),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 300),
      ));
    }
  }

  Widget _buildPage(PageType page) {
    switch (page) {
      case PageType.utilisateur:  return const UtilisateurPage();
      case PageType.enseignant:   return AjouterProfilEnseignantPage();
      case PageType.salles:       return const SallePage();
      case PageType.periodes:     return const PeriodePage();
      case PageType.classes:      return const ClassePage();
      case PageType.matieres:     return const MatierePage();
      case PageType.gestionNotes: return const NotesPage();
      case PageType.notification: return const NotificationPage();
      case PageType.importation:  return const ImportationPage();
      case PageType.membres:      return const MembresPage();
      default:                    return Container();
    }
  }

  // ── Contenu Accueil ──────────────────────────────────────────
  Widget _buildHomeContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _kPrimary));
    }

    return RefreshIndicator(
      onRefresh: _loadAllStats,
      color: _kPrimary,
      child: CustomScrollView(
        slivers: [
          // ── Bannière header ──
          SliverToBoxAdapter(
            child: Container(
              color: _kPrimary,
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bonjour 👋',
                      style: TextStyle(fontFamily: 'Montserrat', fontSize: 14, color: Colors.white.withOpacity(0.8))),
                  const SizedBox(height: 4),
                  const Text('Tableau de bord',
                      style: TextStyle(fontFamily: 'Montserrat', fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text("Vue d'ensemble de votre établissement",
                      style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.white.withOpacity(0.7))),
                  const SizedBox(height: 24),
                  // Stat cards dans le header
                  Row(
                    children: [
                      _headerStatCard(Icons.school_outlined,   'Enseignants', _teachers.length, Colors.white.withOpacity(0.2)),
                      const SizedBox(width: 10),
                      _headerStatCard(Icons.people_outline,    'Élèves',      _students.length, Colors.white.withOpacity(0.2)),
                      const SizedBox(width: 10),
                      _headerStatCard(Icons.groups_outlined,   'Total',       _total,           Colors.white.withOpacity(0.3)),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Cartes stat détaillées ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Membres par rôle',
                      style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 16, color: _kDark)),
                  const SizedBox(height: 14),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.55,
                    children: [
                      _roleCard('Enseignants', _teachers.length, const Color(0xFF3346A2), Icons.school_outlined,        () => _navigateToPage(PageType.membres)),
                      _roleCard('Élèves',      _students.length, const Color(0xFF2E7D32), Icons.person_outline,         () => _navigateToPage(PageType.membres)),
                      _roleCard('Caissiers',   _cashiers.length, const Color(0xFFE65100), Icons.account_balance_wallet_outlined, () => _navigateToPage(PageType.membres)),
                      _roleCard('Censeurs',    _censors.length,  const Color(0xFF6A1B9A), Icons.assignment_ind_outlined, () => _navigateToPage(PageType.membres)),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Graphiques ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Statistiques',
                      style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 16, color: _kDark)),
                  const SizedBox(height: 14),
                  _buildPieChart(),
                  const SizedBox(height: 16),
                  _buildBarChart(),
                  const SizedBox(height: 16),
                  _buildLineChart(),
                ],
              ),
            ),
          ),

          // ── Actions rapides ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Actions rapides',
                      style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 16, color: _kDark)),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      children: [
                        _quickAction(Icons.person_add_outlined, 'Ajouter un membre', Colors.blue.shade700,   () => _navigateToPage(PageType.utilisateur)),
                        const Divider(height: 1, indent: 68),
                        _quickAction(Icons.people_outline,      'Consulter les membres', Colors.orange.shade700, () => _navigateToPage(PageType.membres)),
                        const Divider(height: 1, indent: 68),
                        _quickAction(Icons.assignment_outlined, 'Gestion des notes', Colors.green.shade700,  () => _navigateToPage(PageType.gestionNotes)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerStatCard(IconData icon, String label, int value, Color bg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white24)),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$value', style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
                Text(label, style: TextStyle(fontFamily: 'Montserrat', fontSize: 10, color: Colors.white.withOpacity(0.75))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleCard(String label, int value, Color color, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 20),
            ),
            const Spacer(),
            Text('$value',
                style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 28, color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(label, style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w500, fontSize: 14, color: Colors.black87)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: _kAccent),
      onTap: onTap,
    );
  }

  // ── Graphiques ───────────────────────────────────────────────
  Widget _buildPieChart() {
    final sections = [
      PieChartSectionData(value: _teachers.length.toDouble(), title: '${_teachers.length}', color: _kPrimary,              radius: 55, titleStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white, fontFamily: 'Montserrat')),
      PieChartSectionData(value: _students.length.toDouble(), title: '${_students.length}', color: const Color(0xFF2E7D32), radius: 55, titleStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white, fontFamily: 'Montserrat')),
      PieChartSectionData(value: _cashiers.length.toDouble(), title: '${_cashiers.length}', color: const Color(0xFFE65100), radius: 55, titleStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white, fontFamily: 'Montserrat')),
      PieChartSectionData(value: _censors.length.toDouble(),  title: '${_censors.length}',  color: const Color(0xFF6A1B9A), radius: 55, titleStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white, fontFamily: 'Montserrat')),
    ];

    return _chartCard(
      title: 'Répartition des membres',
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: PieChart(PieChartData(sections: sections, centerSpaceRadius: 40, sectionsSpace: 3)),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16, runSpacing: 8, alignment: WrapAlignment.center,
            children: [
              _legendItem('Enseignants', _kPrimary),
              _legendItem('Élèves',      const Color(0xFF2E7D32)),
              _legendItem('Caissiers',   const Color(0xFFE65100)),
              _legendItem('Censeurs',    const Color(0xFF6A1B9A)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart() {
    final groups = [
      _barGroup(0, _teachers.length.toDouble(), _kPrimary),
      _barGroup(1, _students.length.toDouble(), const Color(0xFF2E7D32)),
      _barGroup(2, _cashiers.length.toDouble(), const Color(0xFFE65100)),
      _barGroup(3, _censors.length.toDouble(),  const Color(0xFF6A1B9A)),
    ];
    const labels = ['Enseignants', 'Élèves', 'Caissiers', 'Censeurs'];

    return _chartCard(
      title: 'Effectifs par rôle',
      child: SizedBox(
        height: 200,
        child: BarChart(BarChartData(
          barGroups: groups,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          titlesData: FlTitlesData(
            leftTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36)),
            rightTitles:  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) => Text(
                labels[v.toInt()],
                style: const TextStyle(fontFamily: 'Montserrat', fontSize: 11, fontWeight: FontWeight.w500),
              ),
            )),
          ),
        )),
      ),
    );
  }

  BarChartGroupData _barGroup(int x, double y, Color color) => BarChartGroupData(
    x: x,
    barRods: [BarChartRodData(toY: y, color: color, width: 28, borderRadius: BorderRadius.circular(6))],
  );

  Widget _buildLineChart() {
    final rand  = Random(42);
    final spots = List.generate(12, (i) => FlSpot(i.toDouble(), rand.nextInt(30).toDouble() + 10));
    const months = ['Jan','Fév','Mar','Avr','Mai','Jun','Jul','Aoû','Sep','Oct','Nov','Déc'];

    return _chartCard(
      title: 'Évolution des inscriptions',
      child: SizedBox(
        height: 200,
        child: LineChart(LineChartData(
          lineBarsData: [
            LineChartBarData(
              spots: spots, isCurved: true, color: _kPrimary, barWidth: 3,
              dotData: FlDotData(getDotPainter: (_, __, ___, ____) =>
                  FlDotCirclePainter(radius: 4, color: Colors.white, strokeWidth: 2, strokeColor: _kPrimary)),
              belowBarData: BarAreaData(show: true, color: _kPrimary.withOpacity(0.08)),
            ),
          ],
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          titlesData: FlTitlesData(
            leftTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36)),
            rightTitles:  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(sideTitles: SideTitles(
              showTitles: true, interval: 1,
              getTitlesWidget: (v, _) => Text(
                v.toInt() < months.length ? months[v.toInt()] : '',
                style: const TextStyle(fontFamily: 'Montserrat', fontSize: 10),
              ),
            )),
          ),
        )),
      ),
    );
  }

  Widget _chartCard({required String title, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 15, color: _kDark)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 12)),
      ],
    );
  }

  // ── Drawer item ──────────────────────────────────────────────
  Widget _drawerItem(IconData icon, String label, PageType page, {bool isRed = false}) {
    final selected = _currentPage == page;
    return ListTile(
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: isRed ? Colors.red.withOpacity(0.1) : (selected ? const Color(0xFFE8EAF6) : Colors.transparent),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: isRed ? Colors.red : (selected ? _kPrimary : Colors.grey[600])),
      ),
      title: Text(label,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: isRed ? Colors.red : (selected ? _kPrimary : Colors.black87),
          )),
      selected: selected,
      selectedTileColor: const Color(0xFFF0F2FA),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      onTap: () => _navigateToPage(page),
    );
  }

  String _drawerSectionLabel(String label) => label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kPrimary,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('SchoolMap – ${_getTitle(_currentPage)}',
            style: const TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white)),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white.withOpacity(0.2),
              child: const Icon(Icons.person_outline, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: Column(
          children: [
            // Header drawer
            Container(
              width: double.infinity,
              color: _kPrimary,
              padding: const EdgeInsets.fromLTRB(20, 50, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                    child: const Icon(Icons.school_outlined, size: 28, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  const Text('SchoolMap',
                      style: TextStyle(fontFamily: 'Montserrat', color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text("Chef d'établissement",
                      style: TextStyle(fontFamily: 'Montserrat', color: Colors.white.withOpacity(0.7), fontSize: 12)),
                ],
              ),
            ),
            // Menu items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                children: [
                  _drawerItem(Icons.home_outlined,        'Accueil',             PageType.accueil),
                  const SizedBox(height: 4),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 0, 4),
                    child: Text('GESTION', style: TextStyle(fontFamily: 'Montserrat', fontSize: 10, fontWeight: FontWeight.w700, color: Colors.grey[400], letterSpacing: 1.2)),
                  ),
                  _drawerItem(Icons.person_add_outlined,  'Ajouter un membre',   PageType.utilisateur),
                  _drawerItem(Icons.school_outlined,      'Ajouter enseignant',  PageType.enseignant),
                  _drawerItem(Icons.people_outline,       'Consulter membres',   PageType.membres),
                  _drawerItem(Icons.meeting_room_outlined,'Salles',              PageType.salles),
                  const SizedBox(height: 4),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 0, 4),
                    child: Text('PÉDAGOGIE', style: TextStyle(fontFamily: 'Montserrat', fontSize: 10, fontWeight: FontWeight.w700, color: Colors.grey[400], letterSpacing: 1.2)),
                  ),
                  Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                      leading: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(color: Colors.transparent, borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.menu_book_outlined, size: 18, color: Colors.grey[600]),
                      ),
                      title: Text('Pédagogie',
                          style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w500, color: Colors.grey[700])),
                      children: [
                        _drawerItem(Icons.schedule_outlined, 'Périodes', PageType.periodes),
                        _drawerItem(Icons.layers_outlined,   'Niveaux',  PageType.classes),
                        _drawerItem(Icons.book_outlined,     'Matières', PageType.matieres),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 0, 4),
                    child: Text('OUTILS', style: TextStyle(fontFamily: 'Montserrat', fontSize: 10, fontWeight: FontWeight.w700, color: Colors.grey[400], letterSpacing: 1.2)),
                  ),
                  _drawerItem(Icons.assignment_outlined,    'Gestion des Notes', PageType.gestionNotes),
                  _drawerItem(Icons.notifications_outlined, 'Notification',      PageType.notification),
                  _drawerItem(Icons.file_upload_outlined,   'Importation',       PageType.importation),
                ],
              ),
            ),
            // Déconnexion
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              child: ListTile(
                leading: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.logout, size: 18, color: Colors.red),
                ),
                title: const Text('Déconnexion',
                    style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w500, color: Colors.red)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacement(context,
                      MaterialPageRoute(builder: (_) => const PublicHomeScreen()));
                },
              ),
            ),
          ],
        ),
      ),
      body: _currentPage == PageType.accueil
          ? _buildHomeContent()
          : Center(
              child: Text('Bienvenue dans ${_getTitle(_currentPage)}',
                  style: const TextStyle(fontFamily: 'Montserrat', fontSize: 20, fontWeight: FontWeight.bold))),
    );
  }
}