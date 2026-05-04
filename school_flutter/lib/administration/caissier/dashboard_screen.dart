import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? stats;
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchStats();
  }

  Future<void> fetchStats() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/scolarite/stats/"),
        headers: {
          ...AuthService.authHeaders,
          'ngrok-skip-browser-warning': 'true',
          'User-Agent': 'Flutter-App',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          stats = json.decode(response.body);
          isLoading = false;
        });
      } else {
        throw Exception("Erreur serveur : ${response.statusCode}");
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = "Impossible de charger les statistiques. Vérifiez votre connexion.";
      });
      debugPrint("Erreur lors du chargement des stats: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text("Tableau de bord"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: fetchStats,
            tooltip: "Actualiser",
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text("Chargement des statistiques..."),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: fetchStats,
                icon: const Icon(Icons.refresh),
                label: const Text("Réessayer"),
              ),
            ],
          ),
        ),
      );
    }

    if (stats == null) {
      return const Center(
        child: Text("Aucune donnée disponible."),
      );
    }

    return RefreshIndicator(
      onRefresh: fetchStats,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Détermine si on est sur mobile, tablette ou desktop
          final isMobile = constraints.maxWidth < 600;
          final isTablet = constraints.maxWidth >= 600 && constraints.maxWidth < 1024;
          
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(isMobile ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummarySection(isMobile, isTablet),
                SizedBox(height: isMobile ? 20 : 32),
                _buildInscriptionsChart(isMobile),
                SizedBox(height: isMobile ? 20 : 32),
                _buildDemandesSection(isMobile),
                SizedBox(height: isMobile ? 20 : 32),
                _buildOtherStatsSection(isMobile, isTablet),
              ],
            ),
          );
        },
      ),
    );
  }

  // === Section Résumé ===
  Widget _buildSummarySection(bool isMobile, bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Vue d'ensemble",
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: isMobile ? 20 : 24,
              ),
        ),
        SizedBox(height: isMobile ? 12 : 16),
        // Version mobile : colonne
        if (isMobile)
          Column(
            children: [
              StatCard(
                title: "Cours",
                value: stats!["total_cours"]?.toString() ?? "0",
                icon: Icons.book,
                color: Colors.deepPurple,
                isMobile: isMobile,
              ),
              const SizedBox(height: 12),
              StatCard(
                title: "Classes",
                value: stats!["total_classes"]?.toString() ?? "0",
                icon: Icons.class_,
                color: Colors.orange,
                isMobile: isMobile,
              ),
              const SizedBox(height: 12),
              StatCard(
                title: "Élèves",
                value: stats!["total_eleves"]?.toString() ?? "0",
                icon: Icons.people,
                color: Colors.green,
                isMobile: isMobile,
              ),
            ],
          )
        // Version tablette/desktop : ligne
        else
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: "Cours",
                  value: stats!["total_cours"]?.toString() ?? "0",
                  icon: Icons.book,
                  color: Colors.deepPurple,
                  isMobile: isMobile,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: "Classes",
                  value: stats!["total_classes"]?.toString() ?? "0",
                  icon: Icons.class_,
                  color: Colors.orange,
                  isMobile: isMobile,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: "Élèves",
                  value: stats!["total_eleves"]?.toString() ?? "0",
                  icon: Icons.people,
                  color: Colors.green,
                  isMobile: isMobile,
                ),
              ),
            ],
          ),
      ],
    );
  }

  // === Graphique Inscriptions ===
  Widget _buildInscriptionsChart(bool isMobile) {
    final inscriptionsParStatut =
        (stats!["inscriptions_par_statut"] ?? []) as List<dynamic>;

    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.bar_chart,
                  color: Colors.blueAccent,
                  size: isMobile ? 20 : 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Inscriptions ",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: isMobile ? 16 : 20,
                        ),
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 12 : 16),
            if (inscriptionsParStatut.isNotEmpty)
              SizedBox(
                height: isMobile ? 250 : 300,
                child: BarChart(
                  BarChartData(
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: Colors.grey.withOpacity(0.2),
                        strokeWidth: 1,
                      ),
                    ),
                    titlesData: FlTitlesData(
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: isMobile ? 35 : 40,
                          getTitlesWidget: (value, meta) {
                            if (value.toInt() < inscriptionsParStatut.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  inscriptionsParStatut[value.toInt()]["statut"]
                                      .toString(),
                                  style: TextStyle(
                                    fontSize: isMobile ? 9 : 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            }
                            return const Text("");
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: isMobile ? 35 : 40,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              value.toInt().toString(),
                              style: TextStyle(fontSize: isMobile ? 9 : 11),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(
                      inscriptionsParStatut.length,
                      (i) => BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: (inscriptionsParStatut[i]["count"] as num)
                                .toDouble(),
                            color: Colors.blueAccent,
                            width: isMobile ? 16 : 24,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: true,
                              color: Colors.grey.withOpacity(0.1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              Padding(
                padding: EdgeInsets.all(isMobile ? 24 : 32),
                child: const Center(
                  child: Text("Aucune donnée d'inscription disponible."),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // === Section Demandes ===
  Widget _buildDemandesSection(bool isMobile) {
    final demandesParStatut =
        (stats!["demandes_par_statut"] ?? []) as List<dynamic>;

    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.request_page,
                  color: Colors.deepOrange,
                  size: isMobile ? 20 : 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Demandes par statut",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: isMobile ? 16 : 20,
                        ),
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 12 : 16),
            if (demandesParStatut.isNotEmpty)
              ...demandesParStatut.map((item) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: isMobile ? 6 : 8),
                  child: Row(
                    children: [
                      Container(
                        width: isMobile ? 6 : 8,
                        height: isMobile ? 6 : 8,
                        decoration: BoxDecoration(
                          color: _getColorForStatus(item["statut"]),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: isMobile ? 8 : 12),
                      Expanded(
                        child: Text(
                          item["statut"].toString(),
                          style: TextStyle(fontSize: isMobile ? 14 : 16),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 8 : 12,
                          vertical: isMobile ? 2 : 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getColorForStatus(item["statut"])
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item["count"].toString(),
                          style: TextStyle(
                            fontSize: isMobile ? 14 : 16,
                            fontWeight: FontWeight.bold,
                            color: _getColorForStatus(item["statut"]),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList()
            else
              Padding(
                padding: EdgeInsets.all(isMobile ? 24 : 32),
                child: const Center(
                  child: Text("Aucune donnée de demande disponible."),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // === Autres statistiques ===
  Widget _buildOtherStatsSection(bool isMobile, bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Autres statistiques",
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: isMobile ? 20 : 24,
              ),
        ),
        SizedBox(height: isMobile ? 12 : 16),
        StatCard(
          title: "Anciens élèves",
          value: stats!["total_anciens_eleves"]?.toString() ?? "0",
          icon: Icons.history_edu,
          color: Colors.indigo,
          isMobile: isMobile,
        ),
      ],
    );
  }

  Color _getColorForStatus(String status) {
    final statusLower = status.toLowerCase();
    if (statusLower.contains("validé") || statusLower.contains("actif")) {
      return Colors.green;
    } else if (statusLower.contains("en attente") ||
        statusLower.contains("pending")) {
      return Colors.orange;
    } else if (statusLower.contains("rejeté") ||
        statusLower.contains("inactif")) {
      return Colors.red;
    }
    return Colors.grey;
  }
}

// =======================
// Widget StatCard responsive
// =======================
class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool isMobile;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.isMobile = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withOpacity(0.1),
              color.withOpacity(0.05),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: EdgeInsets.all(isMobile ? 6 : 8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: isMobile ? 20 : 24,
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 8 : 12),
            Text(
              value,
              style: TextStyle(
                fontSize: isMobile ? 24 : 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: isMobile ? 12 : 14,
                color: Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}