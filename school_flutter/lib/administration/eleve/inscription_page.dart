import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/config/api_config.dart';

class InscriptionPage extends StatefulWidget {
  final int? eleveId;
  final int? etablissementId;
  final int? demandeId;

  const InscriptionPage({
    Key? key,
    required this.eleveId,
    required this.etablissementId,
    required this.demandeId,
  }) : super(key: key);

  @override
  _InscriptionPageState createState() => _InscriptionPageState();
}

class _InscriptionPageState extends State<InscriptionPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  int? _planId;
  int? _niveauId; // récupéré automatiquement
  List<dynamic> plans = [];

  final String baseUrl = "${ApiConfig.baseUrl}/api/scolarite/";

  @override
  void initState() {
    super.initState();
    _fetchFormData();
  }

  // --------- Charge les plans et le niveau depuis la demande ----------
  Future<void> _fetchFormData() async {
    try {
      if (AuthService.accessToken == null) {
        throw Exception("Aucun token disponible. Veuillez vous reconnecter.");
      }

      // Récupère les plans de paiement
      final plansResponse = await http.get(
        Uri.parse("${baseUrl}plans/?etablissement_id=${widget.etablissementId}"),
        headers: AuthService.authHeaders,
      );

      // Récupère la demande pour obtenir le niveau
      final demandeResponse = await http.get(
        Uri.parse("${baseUrl}demandes/${widget.demandeId}/"),
        headers: AuthService.authHeaders,
      );

      if (plansResponse.statusCode == 200 && demandeResponse.statusCode == 200) {
        final demandeData = json.decode(demandeResponse.body);
        final niveauId = demandeData["niveau"] ?? demandeData["niveau_id"];

        setState(() {
          plans = json.decode(plansResponse.body);
          _niveauId = niveauId;
        });
      } else {
        throw Exception("Erreur lors du chargement des données");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur réseau ou session expirée : $e")),
      );
    }
  }

  // --------- Soumet l'inscription ----------
  Future<void> _soumettreInscription() async {
    if (!_formKey.currentState!.validate()) return;
    if (_niveauId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible de déterminer le niveau.")),
      );
      return;
    }

    setState(() => _isLoading = true);

    final data = {
      "eleve": widget.eleveId,
      "niveau": _niveauId,
      "demande": widget.demandeId,
      "plan": _planId,
      "etablissement": widget.etablissementId
    };

    try {
      final response = await http.post(
        Uri.parse("${baseUrl}inscriptions/"),
        headers: {
          ...AuthService.authHeaders,
          "Content-Type": "application/json",
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Inscription réussie !")),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur (${response.statusCode}) : ${response.body}")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Une erreur s’est produite : $e")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Formulaire d’inscription"),
        backgroundColor: const Color.fromARGB(255, 67, 115, 255),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                const SizedBox(height: 20),

                // Plan de paiement
                DropdownButtonFormField<int>(
                  decoration: InputDecoration(
                    labelText: "Plan de paiement",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.payment),
                  ),
                  value: (_planId != null && plans.any((p) => p['id'] == _planId)) ? _planId : null,
                  onChanged: (value) => setState(() => _planId = value),
                  items: plans
                      .where((plan) => plan['id'] != null)
                      .map<DropdownMenuItem<int>>(
                        (plan) => DropdownMenuItem<int>(
                          value: plan['id'],
                          child: Text(plan['libele'] ?? 'Plan inconnu'),
                        ),
                      )
                      .toList(),
                  validator: (value) => value == null ? "Sélectionne un plan" : null,
                ),
                const SizedBox(height: 30),

                // Bouton soumettre
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 67, 115, 255),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isLoading ? null : _soumettreInscription,
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            "Soumettre",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
