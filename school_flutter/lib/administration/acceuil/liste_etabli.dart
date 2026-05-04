import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:school_flutter/administration/Administrateur/enregistrerEtabli.dart';
import 'package:school_flutter/config/api_config.dart';
class Etablissement {
  final String id; // Pour l'édition, assumé comme PK
  final String nom;
  final String codeEtblissement;
  final String adresse;
  final String? telephone;
  final String type;
  final String? logo; // URL du logo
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
      logo: json['logo'], // Assumé comme URL relative ou absolue
      ville: json['ville'] ?? '',
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      latitude: (json['latitude'] ?? 0.0).toDouble(),
    );
  }
}

// ----------------- PAGE LISTE ÉTABLISSEMENTS -----------------
class ListeEtablissement extends StatefulWidget {
  const ListeEtablissement({super.key});

  @override
  State<ListeEtablissement> createState() => _ListeEtablissementState();
}

class _ListeEtablissementState extends State<ListeEtablissement> {
  Future<List<Etablissement>>? _futureEtablissements;

  @override
  void initState() {
    super.initState();
    _futureEtablissements = _fetchEtablissements();
  }

  Future<List<Etablissement>> _fetchEtablissements() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/administration/etablissements/');
      final response = await http.get(uri,
       headers: {
    'Content-Type': 'application/json','ngrok-skip-browser-warning': 'true',
    'User-Agent': 'Flutter-App',
  },
      );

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Liste établissement"),
        backgroundColor: Color.fromARGB(255, 67, 115, 255),
      ),
      body: FutureBuilder<List<Etablissement>>(
        future: _futureEtablissements,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Erreur: ${snapshot.error}'),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _futureEtablissements = _fetchEtablissements();
                      });
                    },
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Aucun établissement trouvé.'));
          }

          final etablissements = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _futureEtablissements = _fetchEtablissements();
              });
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: etablissements.length,
              itemBuilder: (context, index) {
                final etab = etablissements[index];
                return Card(
                  child: ListTile(
                    leading: etab.logo != null
                        ? CircleAvatar(
                            backgroundImage: kIsWeb
                                ? NetworkImage('${ApiConfig.baseUrl}${etab.logo}')
                                : NetworkImage('${ApiConfig.baseUrl}${etab.logo}'), // Adapter pour émulateur
                            child: const Icon(Icons.school), // Fallback
                          )
                        : const CircleAvatar(child: Icon(Icons.school)),
                    title: Text(etab.nom),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ville: ${etab.ville}'),
                        Text('Type: ${etab.type == "public" ? "Public" : "Privé"}'),
                        if (etab.telephone != null) Text('Téléphone: ${etab.telephone}'),
                      ],
                    ),
                  
                  ),
                );
              },
            ),
          );
        },
      ),
    
    );
  }
}