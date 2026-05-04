import 'package:flutter/material.dart';
import 'package:school_flutter/administration/Administrateur/admin_profil_update.dart';
import 'package:school_flutter/administration/Administrateur/enregistrerEtabli.dart';
import 'package:school_flutter/administration/Administrateur/listeEtablissement.dart';
import 'package:school_flutter/administration/Administrateur/creationchef.dart';
import 'package:school_flutter/administration/Administrateur/ajouterAdministrateur.dart';
import 'package:school_flutter/administration/chef_etablissement/template_chef.dart';
import 'package:school_flutter/app_drawer.dart';

// ═══════════════════════════════════════════════════════════════
//  DASHBOARD PRINCIPAL
// ═══════════════════════════════════════════════════════════════
class AdministrateurDashboard extends StatelessWidget {
  const AdministrateurDashboard({super.key});

  static const Color _primaryColor = Color(0xFF3346A2);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2FA),
      appBar: AppBar(
        backgroundColor: _primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Dashboard Administrateur',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            onPressed: () {},
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16, left: 4),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white24,
              child: Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
      drawer: const AppDrawer(activeItem: 'accueil'),
      body: const DashboardPage(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  CONTENU DU DASHBOARD
// ═══════════════════════════════════════════════════════════════
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static const Color _primaryColor = Color(0xFF3346A2);
  static const Color _darkColor    = Color(0xFF1A237E);
  static const Color _accentColor  = Color(0xFF7587C2);
  static const Color _bgColor      = Color(0xFFF0F2FA);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Titre section ──────────────────────────────
          Row(
            children: [
              const Text(
                'Vue d\'ensemble',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: _darkColor,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 14, color: _accentColor),
                    const SizedBox(width: 6),
                    Text(
                      "Aujourd'hui",
                      style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.grey[400]),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── KPI Cards ─────────────────────────────────
          Row(
            children: [
              _KpiCard(
                icon: Icons.business,
                label: 'Établissements',
                value: '12',
                color: const Color(0xFF3346A2),
                bgColor: const Color(0xFFE8EAF6),
              ),
              const SizedBox(width: 16),
              _KpiCard(
                icon: Icons.supervisor_account,
                label: 'Chefs d\'établ.',
                value: '8',
                color: const Color(0xFF7B1FA2),
                bgColor: const Color(0xFFF3E5F5),
              ),
              const SizedBox(width: 16),
              _KpiCard(
                icon: Icons.people,
                label: 'Administrateurs',
                value: '3',
                color: const Color(0xFF00838F),
                bgColor: const Color(0xFFE0F7FA),
              ),
              const SizedBox(width: 16),
              _KpiCard(
                icon: Icons.school,
                label: 'Établ. publics',
                value: '7',
                color: const Color(0xFF2E7D32),
                bgColor: const Color(0xFFE8F5E9),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Ligne du milieu : Résumé + Répartition ────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Résumé activité
              Expanded(
                flex: 6,
                child: _SectionCard(
                  title: 'Résumé des activités',
                  trailing: _filterChip(),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _DonutStat(label: 'Public', percent: '58%', color: _primaryColor),
                          _DonutStat(label: 'Privé', percent: '42%', color: const Color(0xFF7B1FA2)),
                          _DonutStat(label: 'Actifs', percent: '91%', color: const Color(0xFF2E7D32)),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Répartition par ville
              Expanded(
                flex: 4,
                child: _SectionCard(
                  title: 'Répartition par ville',
                  trailing: TextButton(
                    onPressed: () {},
                    child: Text('Voir tout', style: TextStyle(fontFamily: 'Montserrat', fontSize: 11, color: _primaryColor)),
                  ),
                  child: Column(
                    children: const [
                      _CityRow(city: 'Ouagadougou', count: 5, color: Color(0xFF3346A2)),
                      _CityRow(city: 'Bobo-Dioulasso', count: 3, color: Color(0xFF7B1FA2)),
                      _CityRow(city: 'Koudougou', count: 2, color: Color(0xFF00838F)),
                      _CityRow(city: 'Banfora', count: 1, color: Color(0xFF2E7D32)),
                      _CityRow(city: 'Autres', count: 1, color: Color(0xFFE65100)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Ligne basse : Derniers établissements + Actions rapides ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Derniers établissements
              Expanded(
                flex: 7,
                child: _SectionCard(
                  title: 'Derniers établissements',
                  trailing: TextButton(
                    onPressed: () {},
                    child: Text('Voir tout', style: TextStyle(fontFamily: 'Montserrat', fontSize: 11, color: _primaryColor)),
                  ),
                  child: Column(
                    children: [
                      _EtabTableHeader(),
                      const Divider(height: 1),
                      _EtabTableRow(nom: 'Lycée Philippe Zinda', ville: 'Ouagadougou', code: 'LPZ-001', type: 'public'),
                      const Divider(height: 1),
                      _EtabTableRow(nom: 'Collège Saint-Joseph', ville: 'Bobo-Dioulasso', code: 'CSJ-002', type: 'prive'),
                      const Divider(height: 1),
                      _EtabTableRow(nom: 'École Nationale', ville: 'Koudougou', code: 'ENK-003', type: 'public'),
                      const Divider(height: 1),
                      _EtabTableRow(nom: 'Institut Privé ISIG', ville: 'Ouagadougou', code: 'IPI-004', type: 'prive'),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Actions rapides
              Expanded(
                flex: 3,
                child: _SectionCard(
                  title: 'Actions rapides',
                  child: Builder(
                    builder: (context) => Column(
                      children: [
                        const SizedBox(height: 4),
                        _QuickAction(
                          icon: Icons.add_business,
                          label: 'Enregistrer un établissement',
                          color: _primaryColor,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EnregistrerEtablissement())),
                        ),
                        const SizedBox(height: 10),
                        _QuickAction(
                          icon: Icons.person_add_alt_1,
                          label: 'Créer un compte chef',
                          color: const Color(0xFF7B1FA2),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreationCompteChef())),
                        ),
                        const SizedBox(height: 10),
                        _QuickAction(
                          icon: Icons.list_alt,
                          label: 'Liste des établissements',
                          color: const Color(0xFF00838F),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ListeEtablissement())),
                        ),
                        const SizedBox(height: 10),
                        _QuickAction(
                          icon: Icons.admin_panel_settings,
                          label: 'Ajouter un administrateur',
                          color: const Color(0xFF2E7D32),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AjouterAdministrateur())),
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2FA),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Ce mois', style: TextStyle(fontFamily: 'Montserrat', fontSize: 11, color: Colors.grey[600])),
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down, size: 14, color: Colors.grey[400]),
        ],
      ),
    );
  }
}

// ── Carte KPI ──────────────────────────────────────────────────
class _KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color bgColor;

  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(fontFamily: 'Montserrat', fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Carte section ──────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF1A237E),
                ),
              ),
              const Spacer(),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

// ── Donut stat (cercle %) ──────────────────────────────────────
class _DonutStat extends StatelessWidget {
  final String label;
  final String percent;
  final Color color;

  const _DonutStat({required this.label, required this.percent, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 6),
          ),
          child: Center(
            child: Text(
              percent,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }
}

// ── Ligne ville ────────────────────────────────────────────────
class _CityRow extends StatelessWidget {
  final String city;
  final int count;
  final Color color;

  const _CityRow({required this.city, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(city, style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.black87)),
          ),
          Text(
            '$count',
            style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.bold, fontSize: 13, color: color),
          ),
          const SizedBox(width: 8),
          // Barre de progression
          SizedBox(
            width: 60,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: count / 5,
                backgroundColor: color.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── En-tête tableau établissements ────────────────────────────
class _EtabTableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: const [
          Expanded(flex: 4, child: _TH('Établissement')),
          Expanded(flex: 3, child: _TH('Ville')),
          Expanded(flex: 2, child: _TH('Code')),
          Expanded(flex: 2, child: _TH('Type')),
        ],
      ),
    );
  }
}

class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'Montserrat',
        fontWeight: FontWeight.w700,
        fontSize: 11,
        color: Color(0xFF3346A2),
        letterSpacing: 0.3,
      ),
    );
  }
}

// ── Ligne tableau établissement ────────────────────────────────
class _EtabTableRow extends StatelessWidget {
  final String nom;
  final String ville;
  final String code;
  final String type;

  const _EtabTableRow({
    required this.nom,
    required this.ville,
    required this.code,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    final isPublic = type == 'public';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: const Color(0xFFE8EAF6),
                  child: Text(
                    nom[0],
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Color(0xFF3346A2),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    nom,
                    style: const TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.black87),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(ville, style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[600])),
          ),
          Expanded(
            flex: 2,
            child: Text(code, style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[500])),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isPublic ? const Color(0xFFE8F5E9) : const Color(0xFFF3E5F5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isPublic ? 'Public' : 'Privé',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isPublic ? Colors.green[700] : Colors.purple[700],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Action rapide ──────────────────────────────────────────────
class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 12, color: color.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }
}