import 'package:flutter/material.dart';
import 'administration/Administrateur/login_admin.dart';



void main() {
  runApp(const SchoolManagementApp ());
}

class SchoolManagementApp extends StatelessWidget {
  const SchoolManagementApp({super.key});

 @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Plateforme de Gestion Scolaire',
      debugShowCheckedModeBanner: false,
      
      home: LoginAdministrateur(),
      
    

    );
  }

}