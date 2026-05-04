import 'package:flutter/material.dart';
import 'package:school_flutter/administration/Administrateur/enregistrerEtabli.dart';
import 'package:school_flutter/administration/Administrateur/listeEtablissement.dart';
import 'package:school_flutter/administration/Administrateur/creationchef.dart';
import 'package:school_flutter/administration/Administrateur/ajouterAdministrateur.dart';
import 'package:school_flutter/administration/Administrateur/admin_profil_update.dart';
import 'package:school_flutter/administration/chef_etablissement/template_chef.dart';
import 'package:school_flutter/administration/Administrateur/statistique_dash.dart';
import 'package:school_flutter/administration/Administrateur/admin_bashboard.dart';
class AppDrawer extends StatelessWidget {
  /// Identifiant de la page active pour mettre en surbrillance l'item courant.
  /// Valeurs possibles : 'accueil', 'enregistrer', 'liste', 'chef', 'admin', 'profil'
  final String activeItem;

  const AppDrawer({Key? key, required this.activeItem}) : super(key: key);

  static const Color _primaryColor = Color(0xFF3346A2);
  static const Color _darkColor    = Color(0xFF1A237E);

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          // ── En-tête ──────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 52, bottom: 28, left: 20, right: 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_darkColor, _primaryColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white38, width: 1.5),
                  ),
                  child: const Icon(Icons.school, color: Colors.white70, size: 26),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Administration',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Gestion scolaire',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.65),
                  ),
                ),
              ],
            ),
          ),

          // ── Items de navigation ──────────────────────────────
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _item(
                  context,
                  icon: Icons.bar_chart,
                  label: 'Accueil',
                  key: 'accueil',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const AdministrateurDashboard()),
                    );
                  },
                ),
                _item(
                  context,
                  icon: Icons.school,
                  label: 'Enregistrer établissement',
                  key: 'enregistrer',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const EnregistrerEtablissement()),
                    );
                  },
                ),
                _item(
                  context,
                  icon: Icons.list,
                  label: 'Liste établissements',
                  key: 'liste',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ListeEtablissement()),
                    );
                  },
                ),
                _item(
                  context,
                  icon: Icons.person_add_alt_1,
                  label: 'Création compte chef',
                  key: 'chef',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CreationCompteChef()),
                    );
                  },
                ),
                _item(
                  context,
                  icon: Icons.admin_panel_settings,
                  label: 'Ajouter administrateur',
                  key: 'admin',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AjouterAdministrateur()),
                    );
                  },
                ),
                const Divider(indent: 16, endIndent: 16),
                _item(
                  context,
                  icon: Icons.account_circle,
                  label: 'Mon Profil',
                  key: 'profil',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AdminProfileUpdatePage()),
                    );
                  },
                ),
              ],
            ),
          ),

          // ── Déconnexion ──────────────────────────────────────
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent, size: 22),
            title: const Text(
              'Déconnexion',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.redAccent,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const TemplateChefLogin()),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _item(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String key,
    required VoidCallback onTap,
  }) {
    final isActive = activeItem == key;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isActive ? _primaryColor.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(icon, color: isActive ? _primaryColor : Colors.black54, size: 22),
        title: Text(
          label,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 13,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            color: isActive ? _primaryColor : Colors.black87,
          ),
        ),
        onTap: onTap,
        horizontalTitleGap: 8,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        // Barre latérale bleue sur l'item actif
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
