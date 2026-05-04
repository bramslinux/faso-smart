import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:school_flutter/administration/chef_etablissement/chef_subscription_screen.dart';
import 'package:school_flutter/administration/chef_etablissement/chef_etablissement_bashboard.dart';
import 'package:school_flutter/administration/censeur/censeur_workspace_screen.dart';
import 'package:school_flutter/administration/caissier/financier_workspace_screen.dart';
import 'package:school_flutter/administration/acceuil/pulic_home_screens.dart';
import 'package:school_flutter/administration/Administrateur/admin_bashboard.dart';
import 'package:school_flutter/administration/enseignant/register_enseignant.dart';
import 'package:school_flutter/administration/eleve/student_subscription_screen.dart';
import 'package:school_flutter/administration/parent/parent_registration_screen.dart';
import 'package:school_flutter/administration/parent/dasboard_basique_parent.dart';
import 'package:school_flutter/administration/enseignant/template_enseignant.dart';
import 'package:school_flutter/administration/eleve/student_workspace_screen.dart';
import 'package:school_flutter/config/api_config.dart';
import 'package:school_flutter/administration/authservice.dart';
import 'package:school_flutter/services/subscription_service.dart';
import 'package:school_flutter/administration/chef_etablissement/chef_etablissement_profil_update.dart';
 import 'package:school_flutter/utils/window_helper.dart';
class ChefEtablissementbashboardTemplate extends StatefulWidget {
  const ChefEtablissementbashboardTemplate({super.key});

  @override
  State<ChefEtablissementbashboardTemplate> createState() =>
      _ChefEtablissementbashboardTemplateState();
}

class _ChefEtablissementbashboardTemplateState
    extends State<ChefEtablissementbashboardTemplate> {
  
  void _deconnexion(BuildContext context) {
    AuthService.clearTokens();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const TemplateChefLogin()),
    );
  }

  //void _navigateToChefEtablissementWorkspace() {
    //Navigator.push(
      //context,
      //MaterialPageRoute(builder: (context) => const ChefLogin()),
    //);
  //}

  void _navigateToChefEtablissementWorkspace() async {
  // Afficher un loader
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => const Center(
      child: CircularProgressIndicator(color: Color(0xFF4373FF)),
    ),
  );

  try {
    // Vérifier la souscription
    final result = await SubscriptionService.checkChefSubscription();
    
    if (!mounted) return;
    Navigator.pop(context); // Fermer le loader

    if (result['is_active'] == true) {
      // Souscription active, redirection directe
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const ChefEtablissementDashboard(),
        ),
      );
    } else if (result['is_expired'] == true) {
      // Souscription expirée
     // _showExpiredSubscriptionDialog();
     Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const ChefEtablissementDashboard(),
        ),
      );
    } else {
      // Pas de souscription ou non payée
     // _showSubscriptionCodeDialog();
     Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const ChefEtablissementDashboard(),
        ),
      );
    }
  } catch (e) {
    if (!mounted) return;
    Navigator.pop(context);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Erreur: ${e.toString()}'),
        backgroundColor: Colors.red[400],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

void _showExpiredSubscriptionDialog() {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.warning_amber_rounded, color: Colors.orange[700], size: 28),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Souscription expirée',
              style: TextStyle(fontSize: 18),
            ),
          ),
        ],
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Votre souscription a expiré.',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 8),
          Text(
            'Veuillez renouveler votre abonnement pour continuer à utiliser l\'application.',
            style: TextStyle(fontSize: 14),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            // Rediriger vers la page de souscription
            // Adaptez selon votre logique pour récupérer le code_etablissement
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ChefSubscriptionScreen(
                  codeEtablissement: 'VOTRE_CODE',
                ),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4373FF),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Renouveler'),
        ),
      ],
    ),
  );
}

void _showSubscriptionCodeDialog() {
  final codeController = TextEditingController();
  bool isLoading = false;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4373FF), Color(0xFF6B9FFF)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.vpn_key, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Code de souscription',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Veuillez entrer votre code de souscription pour accéder à l\'espace de travail.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: codeController,
              textCapitalization: TextCapitalization.characters,
              maxLength: 8,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
              ),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: 'XXXXXXXX',
                hintStyle: TextStyle(color: Colors.grey[400]),
                prefixIcon: const Icon(Icons.qr_code, color: Color(0xFF4373FF)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF4373FF), width: 2),
                ),
                counterText: '',
                filled: true,
                fillColor: const Color(0xFFF8F9FD),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: isLoading ? null : () => Navigator.pop(context),
            child: Text(
              'Annuler',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton(
            onPressed: isLoading
                ? null
                : () async {
                    final code = codeController.text.trim().toUpperCase();
                    if (code.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Veuillez entrer un code'),
                          backgroundColor: Colors.orange[400],
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      return;
                    }

                    if (code.length != 8) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Le code doit contenir 8 caractères'),
                          backgroundColor: Colors.orange[400],
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      return;
                    }

                    setState(() => isLoading = true);

                    final result = await SubscriptionService.verifySubscriptionCode(code);

                    setState(() => isLoading = false);

                    if (result['success'] == true) {
                      Navigator.pop(context);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ChefEtablissementDashboard(),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(result['message'] ?? 'Code invalide'),
                          backgroundColor: Colors.red[400],
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4373FF),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Valider'),
          ),
        ],
      ),
    ),
  );
}

  Future<void> _showCodeEtablissementDialog() async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    // 🔍 Appel API pour récupérer la liste des établissements
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/administration/etablissements/');
    final http.Response resp = await http.get(uri);

    if (resp.statusCode != 200) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de charger la liste des établissements')),
      );
      return;
    }

    final List<dynamic> etabs = jsonDecode(resp.body);
    final validCodes = <String>{for (final e in etabs) e['code_etablissement'] as String};

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.transparent,
        content: Container(
          width: isSmallScreen ? MediaQuery.of(context).size.width * 0.9 : 380,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.2),
                Colors.white.withOpacity(0.05),
              ],
            ),
            border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 20 : 28),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: isSmallScreen ? 60 : 70,
                    height: isSmallScreen ? 60 : 70,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: [
                          const Color.fromARGB(255, 0, 145, 150).withOpacity(0.8),
                          const Color.fromARGB(255, 0, 170, 212).withOpacity(0.6),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color.fromARGB(255, 0, 15, 150).withOpacity(0.4),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.business_rounded,
                      size: isSmallScreen ? 30 : 35,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 15 : 20),
                  Text(
                    'Souscription Chef d\'Établissement',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isSmallScreen ? 18 : 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: isSmallScreen ? 8 : 12),
                  Text(
                    'Entrez le code d\'établissement fourni par l\'administrateur',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: isSmallScreen ? 12 : 14,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: isSmallScreen ? 20 : 28),
                  // 🔧 FIX : TextFormField sans Container bloquant
                  TextFormField(
                    controller: controller,
                    keyboardType: TextInputType.text,
                    autofocus: true,
                    textCapitalization: TextCapitalization.characters,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isSmallScreen ? 14 : 16,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Ex: LSO2025',
                      hintStyle: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: isSmallScreen ? 12 : 14,
                      ),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.1),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(
                          color: Colors.white.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(
                          color: Colors.white.withOpacity(0.6),
                          width: 2,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(
                          color: Colors.red.withOpacity(0.6),
                          width: 1,
                        ),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(
                          color: Colors.red.withOpacity(0.8),
                          width: 2,
                        ),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 16 : 20,
                        vertical: isSmallScreen ? 16 : 18,
                      ),
                      prefixIcon: Icon(
                        Icons.tag_rounded,
                        color: Colors.white.withOpacity(0.7),
                        size: isSmallScreen ? 18 : 20,
                      ),
                    ),
                    validator: (value) {
                      if (value?.isEmpty ?? true) return 'Code obligatoire';
                      if (!validCodes.contains(value!.trim())) {
                        return 'Code établissement inconnu';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: isSmallScreen ? 24 : 32),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: isSmallScreen ? 45 : 50,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            color: Colors.white.withOpacity(0.1),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                              width: 1,
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () => Navigator.pop(context),
                              child: Center(
                                child: Text(
                                  'Annuler',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isSmallScreen ? 14 : 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: isSmallScreen ? 12 : 16),
                      Expanded(
                        child: Container(
                          height: isSmallScreen ? 45 : 50,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            gradient: LinearGradient(
                              colors: [
                                const Color.fromARGB(255, 0, 140, 150).withOpacity(0.9),
                                const Color.fromARGB(255, 0, 134, 212).withOpacity(0.7),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color.fromARGB(255, 0, 70, 150).withOpacity(0.4),
                                blurRadius: 15,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () {
                                if (formKey.currentState!.validate()) {
                                  Navigator.pop(context);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChefSubscriptionScreen(
                                        codeEtablissement: controller.text.trim(),
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Center(
                                child: Text(
                                  'Continuer',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isSmallScreen ? 14 : 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Chef Établissement'),
        backgroundColor: Colors.blue,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.blue,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.person,
                      size: 40,
                      color: Color(0xFF2D3748),
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Chef d\'établissement',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Accueil'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.subscriptions),
              title: const Text('Souscription'),
              onTap: () {
                Navigator.pop(context);
                _showCodeEtablissementDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.work),
              title: const Text('Espace de travail'),
              onTap: () {
                Navigator.pop(context);
                _navigateToChefEtablissementWorkspace();
              },
            ),
            
            const Divider(),
            // Dans votre Drawer ou menu
ListTile(
  leading: const Icon(Icons.account_circle),
  title: const Text('Mon Profil'),
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChefEtablissementProfileUpdatePage(),
      ),
    );
  },
),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Déconnexion'),
              onTap: () => _deconnexion(context),
            ),
          ],
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.dashboard,
              size: 80,
              color: Color(0xFF2D3748),
            ),
            SizedBox(height: 20),
            Text(
              'Bienvenue Chef d\'établissement',
              style: TextStyle(
                fontSize: MediaQuery.of(context).size.width < 600 ? 14 : 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3748),
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Utilisez le menu pour naviguer',
              style: TextStyle(
                fontSize: MediaQuery.of(context).size.width < 600 ? 14 : 20,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TemplateChefLogin extends StatefulWidget {
  const TemplateChefLogin({super.key});

  @override
  State<TemplateChefLogin> createState() => _TemplateChefLoginState();
}

class _TemplateChefLoginState extends State<TemplateChefLogin> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final url = Uri.parse("${ApiConfig.baseUrl}/api/utilisateurs/login/");
    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json",'ngrok-skip-browser-warning': 'true',
    'User-Agent': 'Flutter-App'},
        body: jsonEncode({
          "email": _emailController.text.trim(),
          "password": _passwordController.text.trim(),
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["access"] != null) {
        // Enregistrer les tokens et les infos utilisateur avec AuthService
        await AuthService.saveTokens(
          accessToken: data["access"],
          refreshToken: data["refresh"],
          userInfo: data["user"],
        );

        // Extraire le rôle depuis les infos utilisateur
        final role = data["user"]?["role"]?.toString().toLowerCase();

        // Rediriger selon le rôle
        Widget destination;
        switch (role) {
          case "chef":
            destination = const ChefEtablissementbashboardTemplate();
            break;
          case "censeur":
            destination = const CenseurWorkspaceScreen();
            break;
          case "caissier":
            destination = const FinancierWorkspaceScreen();
            break;
          case "administrateur":
            destination = const AdministrateurDashboard();
            break;
            case "eleve":
            destination = const StudentWorkspaceScreen();
            break;
            case "enseignant":
            destination = const TeacherHomeScreen();
            break;
            case "parent":
            destination = const ParentLoginScreen();
            break;
          default:
            destination = const PublicHomeScreen();
            break;
        }

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => destination),
          );
        }
      } else {
        final errorMsg = data["detail"] ?? "Identifiants incorrects";
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor: Colors.red[400],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _emailController.clear();
          _passwordController.clear();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Impossible de se connecter au serveur"),
            backgroundColor: Colors.red[400],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _goBack() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const PublicHomeScreen()),
      (Route<dynamic> route) => false,
    );
  }
  void _goToRegister(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 300),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Créer un compte",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3748),
              ),
            ),
            const SizedBox(height: 20),

            // Bouton Élève
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color.fromARGB(255, 67, 115, 255),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.pop(context); // fermer le dialog
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const StudentSubscriptionScreen(),
                    ),
                  );
                },
                child: const Text(
                  "Élève",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Bouton Enseignant
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TeacherRegisterScreen(),
                    ),
                  );
                },
                child: const Text(
                  "Enseignant",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Bouton Parent
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ParentRegistrationScreen(),
                    ),
                  );
                },
                child: const Text(
                  "Parent",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.arrow_back,
              color: Color(0xFF1a202c),
              size: 22,
            ),
          ),
          onPressed: _goBack,
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
             const Color.fromARGB(255, 67, 115, 255),
             const Color.fromARGB(255, 67, 115, 255),
             const Color.fromARGB(255, 67, 115, 255)
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Card(
                elevation: 20,
                shadowColor: Colors.black.withOpacity(0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 440),
                  padding: const EdgeInsets.all(40.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Logo ou icône
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF667eea),  Color.fromARGB(255, 67, 115, 255)],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color.fromARGB(255, 67, 115, 255).withOpacity(0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.lock_person_rounded,
                            size: 48,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          "Bienvenue !",
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1a202c),
                            letterSpacing: -0.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Connectez-vous à votre compte",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w400,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 40),
 /*
ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text("Nouvelle fenêtre")),
          body: const Center(child: Text("Contenu de la fenêtre simulée")),
        ),
      ),
    );
  },
  child: const Text("Ouvrir une fenêtre"),
),
*/
                        // Champ Email
                        TextFormField(
                          controller: _emailController,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFF1a202c),
                          ),
                          decoration: InputDecoration(
                            labelText: "Email",
                            labelStyle: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                            hintText: "votre@gmail.com",
                            hintStyle: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 15,
                            ),
                            prefixIcon: Container(
                              margin: const EdgeInsets.all(12),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF667eea), const Color.fromARGB(255, 67, 115, 255)],
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.email_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            filled: true,
                            fillColor: Colors.grey[50],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: Colors.grey[200]!,
                                width: 2,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: Color(0xFF667eea),
                                width: 2.5,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: Colors.red,
                                width: 2,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 18,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Veuillez entrer un email';
                            }
                            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                                .hasMatch(value)) {
                              return 'Veuillez entrer un email valide';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        
                        // Champ Mot de passe
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFF1a202c),
                          ),
                          decoration: InputDecoration(
                            labelText: "Mot de passe",
                            labelStyle: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                            hintText: "••••••••",
                            hintStyle: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 15,
                            ),
                            prefixIcon: Container(
                              margin: const EdgeInsets.all(12),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF667eea), const Color.fromARGB(255, 67, 115, 255)],
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.lock_outline,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            filled: true,
                            fillColor: Colors.grey[50],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: Colors.grey[200]!,
                                width: 2,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: Color(0xFF667eea),
                                width: 2.5,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: Colors.red,
                                width: 2,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 18,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: Colors.grey[600],
                                size: 22,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Veuillez entrer un mot de passe';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 32),
                        
                        // Bouton de connexion
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Ink(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF667eea), const Color.fromARGB(255, 67, 115, 255)],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0xFF667eea).withOpacity(0.4),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Container(
                                alignment: Alignment.center,
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  Colors.white),
                                        ),
                                      )
                                    : const Text(
                                        "Se connecter",
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        
                        // Divider
                        Row(
                          children: [
                            Expanded(child: Divider(color: Colors.grey[300], thickness: 1)),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                "OU",
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w600,
                              fontSize: MediaQuery.of(context).size.width < 600 ? 12 : 16,                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: Colors.grey[300], thickness: 1)),
                          ],
                        ),
                        const SizedBox(height: 32),
                        
                        // Bouton d'inscription
                    SizedBox(
                    width: double.infinity, // 🔹 Le bouton prend toute la largeur disponible
                    child: OutlinedButton(
                      onPressed: () => _goToRegister(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF667eea),
                        side: const BorderSide(
                          color: Color(0xFF667eea),
                          width: 2,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 16, // 🔹 Padding vertical constant
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center, // 🔹 Centre le contenu
                        mainAxisSize: MainAxisSize.min,
                        children:  [
                         Icon(
                          Icons.person,
                          size: MediaQuery.of(context).size.width < 350
                              ? 6 // très petit écran (ex: vieux téléphones)
                              : MediaQuery.of(context).size.width < 600
                                  ? 14 // écran moyen (smartphone standard)
                                  : 20, // grand écran (tablette, desktop)
                        ),
                          SizedBox(width: 8),
                          Flexible(
                           child:
                         Text(
                            MediaQuery.of(context).size.width < 350 ? "Compte" : "Créer un compte",
                            style: TextStyle(
                              fontSize: MediaQuery.of(context).size.width < 350 ? 12 : 14,
                              fontWeight: FontWeight.bold,
                            ),
                              overflow: TextOverflow.ellipsis, // coupe avec "..." si trop long
                             softWrap: false,
                          ),
                          )
                        ],
                      ),
                    ),
                  )


                      ],
                    ),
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
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}