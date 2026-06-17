import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import '../main.dart';
import 'adminui.dart';
import 'dart:math';

class AdminLogin extends StatefulWidget {
  @override
  _AdminLoginState createState() => _AdminLoginState();
}

class _AdminLoginState extends State<AdminLogin> with SingleTickerProviderStateMixin {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  bool _isLoading = false;

  // Hardcoded Admin Credentials
  final String adminEmail = "admin@gmail.com";
  final String adminPassword = "123456";

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 2),
    )..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  void login() async {
    setState(() => _isLoading = true);

    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (userCredential.user != null && userCredential.user!.email == adminEmail) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => AdminDashboard(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
          ),
        );
      } else {
        await _auth.signOut();
        showSnackbar("UNAUTHORIZED ACCESS DENIED");
      }
    } catch (e) {
      showSnackbar("SECURITY BREACH DETECTED: ${e.toString()}");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontFamily: 'Courier')),
        backgroundColor: Colors.red[900],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: Colors.redAccent, width: 1),
        ),
      ),
    );
  }

  Future<bool> _onWillPop() async {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => HackerHomePage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    );
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // Red Matrix Background
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black,
                      Color(0xFF200000),
                      Colors.black,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: CustomPaint(
                  painter: _RedMatrixGridPainter(),
                ),
              ),
            ),

            // Scan lines effect
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.05,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: List.generate(
                          30,
                              (index) => index % 2 == 0
                              ? Colors.transparent
                              : Colors.redAccent.withOpacity(0.05),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated Header
                    SizedBox(
                      height: 80,
                      child: AnimatedTextKit(
                        animatedTexts: [
                          TyperAnimatedText(
                            'ADMIN PORTAL',
                            textStyle: GoogleFonts.sourceCodePro(
                              fontSize: 24.0,
                              fontWeight: FontWeight.bold,
                              color: Colors.redAccent,
                              letterSpacing: 3.0,
                            ),
                            speed: Duration(milliseconds: 100),
                          ),
                          TyperAnimatedText(
                            'RESTRICTED ACCESS',
                            textStyle: GoogleFonts.sourceCodePro(
                              fontSize: 24.0,
                              fontWeight: FontWeight.bold,
                              color: Colors.redAccent,
                              letterSpacing: 3.0,
                            ),
                            speed: Duration(milliseconds: 100),
                          ),
                          TyperAnimatedText(
                            'AUTHENTICATION REQUIRED',
                            textStyle: GoogleFonts.sourceCodePro(
                              fontSize: 24.0,
                              fontWeight: FontWeight.bold,
                              color: Colors.redAccent,
                              letterSpacing: 3.0,
                            ),
                            speed: Duration(milliseconds: 100),
                          ),
                        ],
                        repeatForever: true,
                      ),
                    ),

                    SizedBox(height: 20.0),

                    // Login Card
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(20.0),
                        border: Border.all(
                          color: Colors.redAccent.withOpacity(0.5),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.redAccent.withOpacity(0.3),
                            blurRadius: 30.0,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      padding: EdgeInsets.all(25.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'ADMIN LOGIN',
                            style: GoogleFonts.sourceCodePro(
                              fontSize: 22.0,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 3.0,
                              shadows: [
                                Shadow(
                                  blurRadius: 10.0,
                                  color: Colors.redAccent,
                                  offset: Offset(0, 0),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 25.0),

                          _buildCyberInputField(
                            controller: emailController,
                            label: 'ADMIN EMAIL',
                            icon: Icons.admin_panel_settings,
                          ),

                          SizedBox(height: 20.0),

                          _buildCyberInputField(
                            controller: passwordController,
                            label: 'SECURITY KEY',
                            icon: Icons.lock,
                            obscureText: true,
                          ),

                          SizedBox(height: 30.0),

                          // Glowing Login Button
                          AnimatedBuilder(
                            animation: _glowAnimation,
                            builder: (context, child) {
                              return Transform.scale(
                                scale: _glowAnimation.value,
                                child: child,
                              );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15.0),
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFCC0000),
                                    Color(0xFF660000),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.redAccent.withOpacity(0.6),
                                    blurRadius: 15.0,
                                    spreadRadius: 2.0,
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(15.0),
                                  onTap: _isLoading ? null : login,
                                  splashColor: Colors.redAccent.withOpacity(0.3),
                                  highlightColor: Colors.redAccent.withOpacity(0.2),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16.0, horizontal: 30.0),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        if (_isLoading)
                                          SizedBox(
                                            height: 24,
                                            width: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                            ),
                                          )
                                        else
                                          Icon(
                                            Icons.security,
                                            color: Colors.white,
                                            size: 24,
                                          ),
                                        if (!_isLoading) SizedBox(width: 12),
                                        if (!_isLoading)
                                          Text(
                                            'AUTHENTICATE',
                                            style: GoogleFonts.sourceCodePro(
                                              fontSize: 16.0,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                              letterSpacing: 1.5,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCyberInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.redAccent.withOpacity(0.1),
            blurRadius: 5,
            spreadRadius: 1,
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        style: GoogleFonts.sourceCodePro(
          color: Colors.white,
          fontSize: 16.0,
          letterSpacing: 1.2,
        ),
        cursorColor: Colors.redAccent,
        cursorWidth: 1.5,
        cursorRadius: Radius.circular(2),
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.black.withOpacity(0.7),
          labelText: label,
          labelStyle: GoogleFonts.sourceCodePro(
            color: Colors.white.withOpacity(0.7),
            fontSize: 14.0,
          ),
          prefixIcon: Icon(
            icon,
            color: Colors.white.withOpacity(0.7),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(
              color: Colors.redAccent.withOpacity(0.3),
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(
              color: Colors.redAccent,
              width: 1.5,
            ),
          ),
          contentPadding: EdgeInsets.symmetric(
            vertical: 18,
            horizontal: 20,
          ),
        ),
      ),
    );
  }
}

class _RedMatrixGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.red.withOpacity(0.03)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    // Draw vertical lines
    for (double i = 0; i < size.width; i += 20) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }

    // Draw horizontal lines
    for (double i = 0; i < size.height; i += 20) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }

    // Draw random red dots
    final random = Random();
    for (int i = 0; i < 50; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final dotPaint = Paint()
        ..color = Colors.redAccent.withOpacity(random.nextDouble() * 0.1)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x, y), random.nextDouble() * 1.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}