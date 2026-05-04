import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:school_flutter/administration/Administrateur/enregistrerEtabli.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/app_drawer.dart';

class Etablissement {
  final String id;
  final String nom;
  final String codeEtblissement;
  final String adresse;
  final String? telephone;
  final String type;
  final String? logo;
  final String ville;
  final double longitude;
  final double latitude;

  Etablissement({
    required this.id,
    required this.nom,
    required this.codeEtblissement,
    required this.adresse,
    this.telephone,
    required this.type,
    this.logo,
    required this.ville,
    required this.longitude,
    required this.latitude,
  });

  factory Etablissement.fromJson(Map<String, dynamic> json) {
    return Etablissement(
      id: json['id'].toString(),
      nom: json['nom'] ?? '',
      codeEtblissement: json['code_etablissement'] ?? '',
      adresse: json['adresse'] ?? '',
      telephone: json['telephone'],
      type: json['type'] ?? '',
      logo: json['logo'],
      ville: json['ville'] ?? '',
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      latitude: (json['latitude'] ?? 0.0).toDouble(),
    );
  }
}

class ListeEtablissement extends StatefulWidget {
  const ListeEtablissement({super.key});

  @override
  State<ListeEtablissement> createState() => _ListeEtablissementState();
}

class _ListeEtablissementState extends State<ListeEtablissement> {
  Future<List<Etablissement>>? _futureEtablissements;
  String _searchQuery = '';
  String _filterType = 'tous';

  // ── Design constants ──────────────────────────────────────
  static const Color _primaryColor = Color(0xFF3346A2);
  static const Color _darkColor    = Color(0xFF1A237E);
  static const Color _bgColor      = Color(0xFFF0F2FA);
  static const Color _accentColor  = Color(0xFF7587C2);

  @override
  void initState() {
    super.initState();
    _futureEtablissements = _fetchEtablissements();
  }

  Future<List<Etablissement>> _fetchEtablissements() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/administration/etablissements/');
      final response = await http.get(uri, headers: {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
        'User-Agent': 'Flutter-App',
      });
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Etablissement.fromJson(json)).toList();
      } else {
        throw Exception('Erreur de chargement: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  void _refresh() {
    setState(() {
      _futureEtablissements = _fetchEtablissements();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Liste des établissements',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Actualiser',
            onPressed: _refresh,
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: const AppDrawer(activeItem: 'liste'),

      // ── Corps ─────────────────────────────────────────────
      body: FutureBuilder<List<Etablissement>>(
        future: _futureEtablissements,
        builder: (context, snapshot) {
          // ── Chargement ──
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _primaryColor),
            );
          }

          // ── Erreur ──
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off, size: 64, color: _accentColor),
                  const SizedBox(height: 16),
                  Text(
                    'Erreur de connexion',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.error}',
                    style: TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer', style: TextStyle(fontFamily: 'Montserrat')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            );
          }

          final allEtabs = snapshot.data ?? [];

          // ── Filtrage ──
          final filtered = allEtabs.where((e) {
            final matchSearch = _searchQuery.isEmpty ||
                e.nom.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                e.ville.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                e.codeEtblissement.toLowerCase().contains(_searchQuery.toLowerCase());
            final matchType = _filterType == 'tous' || e.type == _filterType;
            return matchSearch && matchType;
          }).toList();

          final totalPublic = allEtabs.where((e) => e.type == 'public').length;
          final totalPrive  = allEtabs.where((e) => e.type == 'prive').length;

          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            color: _primaryColor,
            child: CustomScrollView(
              slivers: [
                // ── Bande supérieure avec stats ──────────────
                SliverToBoxAdapter(
                  child: Container(
                    color: _primaryColor,
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                    child: Row(
                      children: [
                        _statCard(
                          icon: Icons.business,
                          label: 'Total',
                          value: '${allEtabs.length}',
                          color: Colors.white,
                        ),
                        const SizedBox(width: 12),
                        _statCard(
                          icon: Icons.account_balance,
                          label: 'Public',
                          value: '$totalPublic',
                          color: Colors.white,
                        ),
                        const SizedBox(width: 12),
                        _statCard(
                          icon: Icons.domain,
                          label: 'Privé',
                          value: '$totalPrive',
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Barre recherche + filtre ─────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    child: Row(
                      children: [
                        // Titre section
                        const Text(
                          'Établissements',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: _darkColor,
                          ),
                        ),
                        const Spacer(),
                        // Barre de recherche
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
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: Colors.grey[300]!),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: Colors.grey[300]!),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: _primaryColor),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Filtre type
                        Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _filterType,
                              style: const TextStyle(fontSize: 13, fontFamily: 'Montserrat', color: Colors.black87),
                              items: const [
                                DropdownMenuItem(value: 'tous',   child: Text('Tous')),
                                DropdownMenuItem(value: 'public', child: Text('Public')),
                                DropdownMenuItem(value: 'prive',  child: Text('Privé')),
                              ],
                              onChanged: (v) => setState(() => _filterType = v!),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── En-tête du tableau ───────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Header row
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            decoration: BoxDecoration(
                              color: _bgColor,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                            ),
                            child: const Row(
                              children: [
                                Expanded(flex: 3, child: _HeaderCell('Établissement')),
                                Expanded(flex: 2, child: _HeaderCell('Ville')),
                                Expanded(flex: 2, child: _HeaderCell('Code')),
                                Expanded(flex: 2, child: _HeaderCell('Téléphone')),
                                Expanded(flex: 1, child: _HeaderCell('Type')),
                                SizedBox(width: 40),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Lignes du tableau ────────────────────────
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
                                  Text(
                                    'Aucun résultat trouvé',
                                    style: TextStyle(fontFamily: 'Montserrat', color: Colors.grey[500], fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final etab = filtered[index];
                            final isLast = index == filtered.length - 1;
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: _EtabRow(
                                etab: etab,
                                isLast: isLast,
                                isEven: index.isEven,
                              ),
                            );
                          },
                          childCount: filtered.length,
                        ),
                      ),

                // ── Pied de tableau ──────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
                        ],
                      ),
                      child: Row(
                        children: [
                          Text(
                            '${filtered.length} résultat(s) sur ${allEtabs.length}',
                            style: TextStyle(fontFamily: 'Montserrat', fontSize: 12, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),

      // ── FAB Ajouter ──────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const EnregistrerEtablissement()),
          ).then((_) => _refresh());
        },
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'Ajouter',
          style: TextStyle(fontFamily: 'Montserrat', fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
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
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    color: Colors.white,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.75),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── En-tête colonne ────────────────────────────────────────────
class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'Montserrat',
        fontWeight: FontWeight.w700,
        fontSize: 12,
        color: Color(0xFF3346A2),
        letterSpacing: 0.3,
      ),
    );
  }
}

// ── Ligne du tableau ───────────────────────────────────────────
class _EtabRow extends StatelessWidget {
  final Etablissement etab;
  final bool isLast;
  final bool isEven;

  const _EtabRow({
    required this.etab,
    required this.isLast,
    required this.isEven,
  });

  static const Color _primaryColor = Color(0xFF3346A2);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isEven ? Colors.white : const Color(0xFFFAFBFF),
        borderRadius: isLast
            ? const BorderRadius.vertical(bottom: Radius.circular(12))
            : BorderRadius.zero,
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
                // ── Nom + logo ──
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      _logoWidget(etab),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              etab.nom,
                              style: const TextStyle(
                                fontFamily: 'Montserrat',
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: Colors.black87,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              etab.adresse,
                              style: TextStyle(fontFamily: 'Montserrat', fontSize: 11, color: Colors.grey[500]),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // ── Ville ──
                Expanded(
                  flex: 2,
                  child: Text(
                    etab.ville,
                    style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.black87),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // ── Code ──
                Expanded(
                  flex: 2,
                  child: Text(
                    etab.codeEtblissement,
                    style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.black54),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // ── Téléphone ──
                Expanded(
                  flex: 2,
                  child: Text(
                    etab.telephone ?? '—',
                    style: const TextStyle(fontFamily: 'Montserrat', fontSize: 13, color: Colors.black87),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // ── Type badge ──
                Expanded(
                  flex: 1,
                  child: _typeBadge(etab.type),
                ),
                // ── Actions ──
                SizedBox(
                  width: 40,
                  child: IconButton(
                    icon: const Icon(Icons.more_vert, size: 18, color: Colors.black45),
                    onPressed: () => _showActions(context, etab),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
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

  Widget _logoWidget(Etablissement etab) {
    if (etab.logo != null && etab.logo!.isNotEmpty) {
      return CircleAvatar(
        radius: 20,
        backgroundColor: const Color(0xFFE8EAF6),
        backgroundImage: NetworkImage('${ApiConfig.baseUrl}${etab.logo}'),
        onBackgroundImageError: (_, __) {},
        child: null,
      );
    }
    return CircleAvatar(
      radius: 20,
      backgroundColor: const Color(0xFFE8EAF6),
      child: Text(
        etab.nom.isNotEmpty ? etab.nom[0].toUpperCase() : 'E',
        style: const TextStyle(
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.bold,
          color: _primaryColor,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _typeBadge(String type) {
    final isPublic = type == 'public';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isPublic
            ? const Color(0xFFE8F5E9)
            : const Color(0xFFF3E5F5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isPublic ? 'Public' : 'Privé',
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isPublic ? Colors.green[700] : Colors.purple[700],
        ),
      ),
    );
  }

  void _showActions(BuildContext context, Etablissement etab) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              etab.nom,
              style: const TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xFF1A237E),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.visibility_outlined, color: Color(0xFF3346A2)),
              title: const Text('Voir les détails', style: TextStyle(fontFamily: 'Montserrat', fontSize: 14)),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: Color(0xFF3346A2)),
              title: const Text('Modifier', style: TextStyle(fontFamily: 'Montserrat', fontSize: 14)),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: const Text('Supprimer', style: TextStyle(fontFamily: 'Montserrat', fontSize: 14, color: Colors.redAccent)),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}