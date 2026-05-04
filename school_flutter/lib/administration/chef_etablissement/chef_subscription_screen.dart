import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:school_flutter/administration/chef_etablissement/chef_etablissement_bashboard.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/chef_etablissement/payment_success_screen.dart';
import 'package:school_flutter/administration/chef_etablissement/template_chef.dart';

class ChefSubscriptionScreen extends StatefulWidget {
  final String codeEtablissement;
  const ChefSubscriptionScreen({super.key, required this.codeEtablissement});

  @override
  State<ChefSubscriptionScreen> createState() => _ChefSubscriptionScreenState();
}

/* -------------------------------------------------
   DESIGN TOKENS
-------------------------------------------------- */
const Color _blue = Color(0xFF4373FF);
const Color _blueLight = Color(0xFFE5EEFF);
const Color _grey = Color(0xFFF5F7FA);
const double _radius = 16;
const Duration _duration = Duration(milliseconds: 350);

class _ChefSubscriptionScreenState extends State<ChefSubscriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  //final _confirmCtrl = TextEditingController();

  bool _obscurePass = true;
  //bool _obscureConfirm = true;
  bool _isLoading = false;

  Map<String, dynamic>? _etab;
  bool _etabLoaded = false;
  String? _etabError;

  @override
  void initState() {
    super.initState();
    _fetchEtablissement();
  }

  Future<void> _fetchEtablissement() async {
    try {
      final res = await http.get(Uri.parse(
          '${ApiConfig.baseUrl}/api/administration/etablissements/'));
      if (res.statusCode != 200) throw Exception('Erreur serveur');
      final list = jsonDecode(res.body) as List;
      final found = list.firstWhere(
          (e) => e['code_etablissement'] == widget.codeEtablissement,
          orElse: () => null);
      if (!mounted) return;
      setState(() {
        _etab = found != null
            ? {'nom': found['nom'], 'adresse': found['adresse']}
            : null;
        _etabError = found == null ? 'Établissement introuvable' : null;
        _etabLoaded = true;
      });
    } catch (e) {
      print('Erreur réseau: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  Future<void> _initierPaiement() async {

    

    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final rep = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/administration/souscriptions/initier-paiement/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'code_etablissement': widget.codeEtablissement,
          'email': _usernameCtrl.text.trim(),
          'password': _passwordCtrl.text.trim(),
        }),
      );

      print('Réponse serveur: ${rep.body}');
      if (!mounted) return;

      if (rep.statusCode == 200) {
        _usernameCtrl.clear();
  _passwordCtrl.clear();
 // _confirmCtrl.clear();
        final data = jsonDecode(rep.body);
        final redirect = data['redirect_url'];
        final codeSouscription = data['code_souscription']?.toString() ?? '';
        final isPending = data['statut'] == 'pending';

        if (redirect == null || redirect.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Lien de paiement manquant")),
          );
          return;
        }

        // 🎉 AFFICHER LE CODE DE SOUSCRIPTION
        if (codeSouscription.isNotEmpty) {
          final bool? continuerVersPayDunya = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) {
              return AlertDialog(
                title: Text(
                  isPending ? '⏳ Code temporaire généré' : '✅ Code activé',
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isPending) ...[
                      const Text(
                        'Ce code sera activé après confirmation du paiement',
                        style: TextStyle(fontSize: 12, color: Colors.orange),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      const Icon(Icons.pending, color: Colors.orange, size: 40),
                    ],
                    const SizedBox(height: 15),
                    const Text('Code de souscription:'),
                    const SizedBox(height: 5),
                    SelectableText(
                      codeSouscription,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isPending ? Colors.orange : Colors.green,
                      ),
                    ),
                    const SizedBox(height: 15),
                    if (isPending)
                      const Text(
                        '⚠️ Conservez ce code ! Il s\'activera automatiquement après paiement.',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    if (data['etablissement'] != null) ...[
                      const SizedBox(height: 10),
                      Text('Établissement: ${data['etablissement']}'),
                    ],
                    if (data['expires_at'] != null)
                      Text('Expire le: ${_formatDate(data['expires_at'])}'),
                  ],
                ),
                actions: [
                  // ✅ Bouton RETOUR
                  TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(false); // Retourne false
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => ChefLogin(),
                        ),
                        (Route<dynamic> route) => false,
                      );
                    },
                    child: const Text('Retour', style: TextStyle(color: Colors.grey)),
                  ),

                  // ✅ Bouton COPIER
                  TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: codeSouscription));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('📋 Code copié!')),
                      );
                    },
                    child: const Text('Copier'),
                  ),

                  // ✅ Bouton PAYER
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(true); // Retourne true
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 67, 115, 255),
                    ),
                    child: const Text('💳 Continuer vers PayDunya'),
                  ),
                ],
              );
            },
          );

          // ✅ Ne continuer que si l'utilisateur a cliqué sur "Continuer vers PayDunya"
          if (continuerVersPayDunya != true) {
            return; // Arrête l'exécution si retour ou fermeture
          }
          _usernameCtrl.clear();
          _passwordCtrl.clear();
          //_confirmCtrl.clear();
        }

        // Ouvre PayDunya uniquement si l'utilisateur a confirmé
        if (await canLaunchUrl(Uri.parse(redirect))) {
          await launchUrl(Uri.parse(redirect), mode: LaunchMode.externalApplication);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Impossible d'ouvrir le lien PayDunya")),
          );
        }

      } else {
        final msg = jsonDecode(rep.body)['error'] ?? 'Erreur inconnue';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      print('Erreur réseau: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erreur: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Fonction utilitaire pour formater les dates
  String _formatDate(String? isoDate) {
    if (isoDate == null) return '';
    try {
      final date = DateTime.parse(isoDate);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    } catch (e) {
      return isoDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.white),
      child: Scaffold(
        backgroundColor: _grey,
        body: !_etabLoaded
            ? const Center(child: CircularProgressIndicator(color: _blue))
            : _etabError != null
                ? Center(
                    child: Text(_etabError!,
                        style: const TextStyle(color: Colors.red)))
                : SafeArea(
                    child: Column(
                      children: [
                        /* ---------------------------------
                           HEADER ILLUSTRATION
                          --------------------------------- */
                        _Header(),

                        /* ---------------------------------
                           FORM
                          --------------------------------- */
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 24),

                                  /* --- carte établissement --- */
                                  _EtabCard(
                                      nom: _etab!['nom'],
                                      adresse: _etab!['adresse']),
                                  const SizedBox(height: 24),

                                  /* --- champs --- */
                                  _Field(
                                    label: 'Email',
                                    controller: _usernameCtrl,
                                    icon: Icons.person_outline,
                                  ),
                                  const SizedBox(height: 16),
                                  _Field(
                                    label: 'Mot de passe',
                                    controller: _passwordCtrl,
                                    icon: Icons.lock_outline,
                                    obscure: _obscurePass,
                                    toggle: () => setState(
                                        () => _obscurePass = !_obscurePass),
                                  ),
                                  const SizedBox(height: 16),
                                  
                                 
                                ],
                              ),
                            ),
                          ),
                        ),

                        /* ---------------------------------
                           CTA FLOTTANT
                          --------------------------------- */
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                            child: SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _blue,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(_radius)),
                                  elevation: 0,
                                ),
                                onPressed:
                                    _isLoading ? null : _initierPaiement,
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white))
                                    : const Text('Souscrire',
                                        style: TextStyle(fontSize: 16)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

/* ==========================================================
   WIDGETS PRIVÉS
========================================================== */
class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: _blue),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(height: 16),
          const Text('Souscription',
              style: TextStyle(
                  fontSize: 28, fontWeight: FontWeight.bold, color: _blue)),
          const SizedBox(height: 8),
          Text('Finalisez votre établissement',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

class _EtabCard extends StatelessWidget {
  final String nom;
  final String adresse;
  const _EtabCard({required this.nom, required this.adresse});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _blueLight,
        borderRadius: BorderRadius.circular(_radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.apartment, color: _blue),
              const SizedBox(width: 12),
              Expanded(
                child: Text(nom,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: _blue)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(adresse,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade700)),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final bool obscure;
  final VoidCallback? toggle;
  final String? Function(String?)? validator;
  const _Field(
      {required this.label,
      required this.controller,
      required this.icon,
      this.obscure = false,
      this.toggle,
      this.validator});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      validator: validator ?? (v) => v!.isEmpty ? '$label requis' : null,
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        labelText: label,
        prefixIcon: Icon(icon, color: _blue),
        suffixIcon: toggle == null
            ? null
            : IconButton(
                icon: Icon(obscure ? Icons.visibility_off : Icons.visibility,
                    color: Colors.grey),
                onPressed: toggle,
              ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: const BorderSide(color: _blue, width: 1.5),
        ),
      ),
    );
  }
}