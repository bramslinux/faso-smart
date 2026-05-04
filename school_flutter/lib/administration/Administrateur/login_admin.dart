import 'package:flutter/material.dart';
import 'admin_bashboard.dart';

class LoginAdministrateur extends StatefulWidget {
  const LoginAdministrateur({super.key});

  @override
  State<LoginAdministrateur> createState() => _LoginAdministrateurState();
}

class _LoginAdministrateurState extends State<LoginAdministrateur> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  // --- Identifiants en dur ---
  final String _adminEmail = "admin@gmail.com";
  final String _adminPassword = "admin123";

  // ── Design constants ──────────────────────────────────────
  static const Color _primaryColor = Color(0xFF3346A2);
  static const Color _darkColor    = Color(0xFF1A237E);
  static const Color _bgColor      = Color(0xFFF0F2FA);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() {
    if (_formKey.currentState!.validate()) {
      final email    = _emailController.text.trim();
      final password = _passwordController.text;

      if (email == _adminEmail && password == _adminPassword) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdministrateurDashboard()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email ou mot de passe incorrect'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  InputDecoration _inputDecoration(String label, {Widget? prefixIcon, Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[500], fontSize: 13, fontFamily: 'Montserrat'),
      floatingLabelStyle: const TextStyle(color: _primaryColor, fontSize: 12, fontFamily: 'Montserrat'),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: _primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      filled: true,
      fillColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: Row(
        children: [
          // ── PANNEAU GAUCHE — formulaire ──────────────────────
          Expanded(
            flex: 6,
            child: Container(
              color: Colors.white,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 40),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Titre
                        const Text(
                          'Login',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: _darkColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Veuillez saisir vos identifiants pour vous connecter',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // ── Email ────────────────────────────────
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                          decoration: _inputDecoration(
                            'Email',
                            prefixIcon: Icon(Icons.email_outlined, size: 20, color: Colors.grey[400]),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Veuillez saisir votre email';
                            if (!v.contains('@')) return 'Email invalide';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // ── Mot de passe ─────────────────────────
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: const TextStyle(fontSize: 14, fontFamily: 'Montserrat'),
                          decoration: _inputDecoration(
                            'Mot de passe',
                            prefixIcon: Icon(Icons.lock_outline, size: 20, color: Colors.grey[400]),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                size: 20,
                                color: Colors.grey[400],
                              ),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Veuillez saisir votre mot de passe';
                            if (v.length < 6) return 'Au moins 6 caractères requis';
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),

                        // ── Mot de passe oublié ──────────────────
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {},
                            style: TextButton.styleFrom(
                              foregroundColor: _primaryColor,
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Mot de passe oublié ?',
                              style: TextStyle(fontFamily: 'Montserrat', fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // ── Bouton Se connecter ──────────────────
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton(
                            onPressed: _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primaryColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'Montserrat',
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                letterSpacing: 0.5,
                              ),
                            ),
                            child: const Text('Log in'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── PANNEAU DROIT — décoratif ────────────────────────
          Expanded(
            flex: 4,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1A237E), Color(0xFF3346A2), Color(0xFF5C6BC0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _AbstractLinePainter())),
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 40),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white38, width: 1.5),
                          ),
                          child: const Icon(Icons.admin_panel_settings, color: Colors.white70, size: 22),
                        ),
                        const Spacer(),
                        const Text(
                          "Welcome\nback!",
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Connectez-vous pour accéder\nau tableau de bord.',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 13,
                            color: Colors.white.withOpacity(0.7),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Peinture décorative panneau droit ─────────────────────────
class _AbstractLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2;

    paint.color = const Color(0xFFE040FB).withOpacity(0.55);
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.1, size.height * 0.15)
        ..lineTo(size.width * 0.85, size.height * 0.45)
        ..lineTo(size.width * 0.5, size.height * 0.85),
      paint,
    );

    paint.color = const Color(0xFF40C4FF).withOpacity(0.45);
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.7, size.height * 0.05)
        ..lineTo(size.width * 0.15, size.height * 0.55)
        ..lineTo(size.width * 0.8, size.height * 0.9),
      paint,
    );

    paint.color = Colors.white.withOpacity(0.15);
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.3, 0)
        ..lineTo(size.width * 0.6, size.height * 0.3)
        ..lineTo(size.width * 0.2, size.height * 0.7)
        ..lineTo(size.width * 0.75, size.height),
      paint,
    );

    paint
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.fill;
    final c1 = Offset(size.width * 0.55, size.height * 0.35);
    canvas.drawPath(
      Path()
        ..moveTo(c1.dx, c1.dy - 40)
        ..lineTo(c1.dx + 40, c1.dy)
        ..lineTo(c1.dx, c1.dy + 40)
        ..lineTo(c1.dx - 40, c1.dy)
        ..close(),
      paint,
    );

    paint.color = Colors.white.withOpacity(0.06);
    final c2 = Offset(size.width * 0.3, size.height * 0.65);
    canvas.drawPath(
      Path()
        ..moveTo(c2.dx, c2.dy - 55)
        ..lineTo(c2.dx + 55, c2.dy)
        ..lineTo(c2.dx, c2.dy + 55)
        ..lineTo(c2.dx - 55, c2.dy)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}