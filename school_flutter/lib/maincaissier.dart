import 'package:flutter/material.dart';
import 'administration/caissier/financier_login_screen.dart';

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
      
     
      home: FinancierLoginScreen(),
    

    );
  }

}