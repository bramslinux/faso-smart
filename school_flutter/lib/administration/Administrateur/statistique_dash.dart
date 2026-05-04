import 'package:flutter/material.dart';
import 'package:school_flutter/administration/Administrateur/statistique.dart';
import 'package:fl_chart/fl_chart.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool showBarChart = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildStatCard(String titre, int valeur, IconData icon, Color couleur, int index) {
    return Card(
      key: ValueKey('stat_card_$index'),
      elevation: 2,
      shadowColor: couleur.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              couleur.withOpacity(0.08),
              couleur.withOpacity(0.03),
            ],
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: couleur.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: couleur, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    titre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$valeur',
                    style: TextStyle(
                      fontSize: 28,
                      color: couleur,
                      fontWeight: FontWeight.bold,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(Map<String, int> stats) {
    final total = stats['total'] ?? 0;
    return Card(
      key: const ValueKey('summary_card'),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.school, color: Colors.white, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Total Utilisateurs',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$total',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 48,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart(Map<String, int> stats) {
    final data = [
      {'label': 'Élèves', 'value': stats['eleves'] ?? 0, 'color': Colors.green},
      {'label': 'Enseignants', 'value': stats['enseignants'] ?? 0, 'color': Colors.orange},
      {'label': 'Caissiers', 'value': stats['caissiers'] ?? 0, 'color': Colors.purple},
      {'label': 'Censeurs', 'value': stats['censeurs'] ?? 0, 'color': Colors.teal},
      {'label': 'Chefs étab.', 'value': stats['chefsEtablissement'] ?? 0, 'color': Colors.brown},
      {'label': 'Parents', 'value': stats['parents'] ?? 0, 'color': Colors.pink},
      {'label': 'Admins', 'value': stats['administrateurs'] ?? 0, 'color': Colors.red},
    ];

    final maxValue = data.map((e) => e['value'] as int).reduce((a, b) => a > b ? a : b).toDouble();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child:
                 Text(
                  'Répartition par catégorie',
                  style: TextStyle(
                     fontSize: MediaQuery.of(context).size.width < 275 ? 12 : 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ),
                IconButton(
                  icon: Icon(showBarChart ? Icons.pie_chart : Icons.bar_chart),
                  onPressed: () {
                    setState(() {
                      showBarChart = !showBarChart;
                    });
                  },
                  tooltip: showBarChart ? 'Voir graphique circulaire' : 'Voir graphique en barres',
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 300,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                child: showBarChart
                    ? BarChart(
                        key: const ValueKey('bar'),
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: maxValue > 0 ? maxValue * 1.2 : 10,
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                return BarTooltipItem(
                                  '${data[group.x]['label']}\n${rod.toY.toInt()}',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  if (value.toInt() >= 0 && value.toInt() < data.length) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        data[value.toInt()]['label'] as String,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey[700],
                                          fontWeight: FontWeight.w600,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    );
                                  }
                                  return const SizedBox();
                                },
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    value.toInt().toString(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[600],
                                    ),
                                  );
                                },
                              ),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: maxValue > 0 ? maxValue / 5 : 2,
                            getDrawingHorizontalLine: (value) {
                              return FlLine(
                                color: Colors.grey[300],
                                strokeWidth: 1,
                              );
                            },
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: List.generate(data.length, (index) {
                            return BarChartGroupData(
                              x: index,
                              barRods: [
                                BarChartRodData(
                                  toY: (data[index]['value'] as int).toDouble(),
                                  color: data[index]['color'] as Color,
                                  width: 20,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      (data[index]['color'] as Color).withOpacity(0.7),
                                      data[index]['color'] as Color,
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      )
                    : PieChart(
                        key: const ValueKey('pie'),
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 60,
                          sections: List.generate(data.length, (index) {
                            final value = data[index]['value'] as int;
                            final color = data[index]['color'] as Color;
                            final total = data.fold<int>(0, (sum, item) => sum + (item['value'] as int));
                            final percentage = total > 0 ? (value / total * 100) : 0;
                            
                            return PieChartSectionData(
                              color: color,
                              value: value.toDouble(),
                              title: value > 0 ? '${percentage.toStringAsFixed(1)}%' : '',
                              radius: 80,
                              titleStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            );
                          }),
                        ),
                      ),
              ),
            ),
            if (!showBarChart) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: data.map((item) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: item['color'] as Color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${item['label']} (${item['value']})',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;
    final crossAxisCount = isTablet ? 2 : 1;

    return Scaffold(
      
      body: FutureBuilder<Map<String, int>>(
        future: StatistiquesService.fetchStats(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Theme.of(context).primaryColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Chargement des statistiques...',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    'Erreur de chargement',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => setState(() {}),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }

          final stats = snapshot.data ?? {};
          
          return RefreshIndicator(
            onRefresh: () async {
              setState(() {});
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSummaryCard(stats),
                  const SizedBox(height: 24),
                  
                  _buildBarChart(stats),
                  const SizedBox(height: 24),
                  
                  if (isTablet)
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 3.5,
                      children: [
                        _buildStatCard('Élèves', stats['eleves'] ?? 0, 
                          Icons.person, Colors.green, 1),
                        _buildStatCard('Enseignants', stats['enseignants'] ?? 0, 
                          Icons.school, Colors.orange, 2),
                        _buildStatCard('Caissiers', stats['caissiers'] ?? 0, 
                          Icons.account_balance_wallet, Colors.purple, 3),
                        _buildStatCard('Censeurs', stats['censeurs'] ?? 0, 
                          Icons.admin_panel_settings, Colors.teal, 4),
                        _buildStatCard('Chefs d\'établissement', stats['chefsEtablissement'] ?? 0, 
                          Icons.business_center, Colors.brown, 5),
                        _buildStatCard('Parents', stats['parents'] ?? 0, 
                          Icons.family_restroom, Colors.pink, 6),
                        _buildStatCard('Administrateurs', stats['administrateurs'] ?? 0, 
                          Icons.supervisor_account, Colors.red, 7),
                      ],
                    )
                  else
                    Column(
                      children: [
                        _buildStatCard('Élèves', stats['eleves'] ?? 0, 
                          Icons.person, Colors.green, 1),
                        const SizedBox(height: 10),
                        _buildStatCard('Enseignants', stats['enseignants'] ?? 0, 
                          Icons.school, Colors.orange, 2),
                        const SizedBox(height: 10),
                        _buildStatCard('Caissiers', stats['caissiers'] ?? 0, 
                          Icons.account_balance_wallet, Colors.purple, 3),
                        const SizedBox(height: 10),
                        _buildStatCard('Censeurs', stats['censeurs'] ?? 0, 
                          Icons.admin_panel_settings, Colors.teal, 4),
                        const SizedBox(height: 10),
                        _buildStatCard('Chefs d\'établissement', stats['chefsEtablissement'] ?? 0, 
                          Icons.business_center, Colors.brown, 5),
                        const SizedBox(height: 10),
                        _buildStatCard('Parents', stats['parents'] ?? 0, 
                          Icons.family_restroom, Colors.pink, 6),
                        const SizedBox(height: 10),
                        _buildStatCard('Administrateurs', stats['administrateurs'] ?? 0, 
                          Icons.supervisor_account, Colors.red, 7),
                      ],
                    ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}