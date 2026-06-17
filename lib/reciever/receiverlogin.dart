import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animated_text_kit/animated_text_kit.dart';

import 'package:timeencoded/reciever/receiverreg.dart';
import '../main.dart';
import '../services/service2.dart';
import 'dart:math';

class HLoginPage extends StatefulWidget {
  const HLoginPage({super.key});

  @override
  State<HLoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<HLoginPage> with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final HAuthService authService = HAuthService();
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 2),
    )..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please fill in all fields', style: TextStyle(fontFamily: 'Courier')),
          backgroundColor: Colors.blue[900],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: Colors.blueAccent, width: 1),
          ),
        ),
      );
      return;
    }

    var data = {
      "email": _emailController.text.trim(),
      "password": _passwordController.text,
    };

    await authService.reclogin(data, context);
  }

  Future<bool> _onWillPop() async {
    await Navigator.pushReplacement(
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
        body: Stack(
          children: [
            // Blue Matrix Background
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black,
                      const Color(0xFF000820),
                      Colors.black,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: CustomPaint(
                  painter: _BlueMatrixGridPainter(),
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
                              : Colors.blueAccent.withOpacity(0.05),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Main Content
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated Header
                    SizedBox(
                      height: 80,
                      child: AnimatedTextKit(
                        animatedTexts: [
                          TyperAnimatedText(
                            'RECEIVER ACCESS',
                            textStyle: GoogleFonts.sourceCodePro(
                              fontSize: 24.0,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueAccent,
                              letterSpacing: 3.0,
                            ),
                            speed: const Duration(milliseconds: 100),
                          ),
                          TyperAnimatedText(
                            'AUTHENTICATION REQUIRED',
                            textStyle: GoogleFonts.sourceCodePro(
                              fontSize: 24.0,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueAccent,
                              letterSpacing: 3.0,
                            ),
                            speed: const Duration(milliseconds: 100),
                          ),
                          TyperAnimatedText(
                            'ENTER CREDENTIALS',
                            textStyle: GoogleFonts.sourceCodePro(
                              fontSize: 24.0,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueAccent,
                              letterSpacing: 3.0,
                            ),
                            speed: const Duration(milliseconds: 100),
                          ),
                        ],
                        repeatForever: true,
                      ),
                    ),

                    const SizedBox(height: 20.0),

                    // Login Card
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(20.0),
                        border: Border.all(
                          color: Colors.blueAccent.withOpacity(0.5),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blueAccent.withOpacity(0.3),
                            blurRadius: 30.0,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(25.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'RECEIVER LOGIN',
                            style: GoogleFonts.sourceCodePro(
                              fontSize: 22.0,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 3.0,
                              shadows: [
                                Shadow(
                                  blurRadius: 10.0,
                                  color: Colors.blueAccent,
                                  offset: Offset(0, 0),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 25.0),

                          _buildCyberInputField(
                            controller: _emailController,
                            label: 'EMAIL',
                            icon: Icons.email,
                            keyboardType: TextInputType.emailAddress,
                          ),

                          const SizedBox(height: 20.0),

                          _buildCyberInputField(
                            controller: _passwordController,
                            label: 'PASSWORD',
                            icon: Icons.lock,
                            obscureText: true,
                          ),

                          const SizedBox(height: 30.0),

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
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF0066FF),
                                    Color(0xFF003399),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                    Colors.blueAccent.withOpacity(0.6),
                                    blurRadius: 15.0,
                                    spreadRadius: 2.0,
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(15.0),
                                  onTap: _submitForm,
                                  splashColor:
                                  Colors.blueAccent.withOpacity(0.3),
                                  highlightColor:
                                  Colors.blueAccent.withOpacity(0.2),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16.0,
                                      horizontal: 30.0,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.login,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                        const SizedBox(width: 12),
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

                          const SizedBox(height: 20.0),

                          // Sign up link
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  PageRouteBuilder(
                                    pageBuilder: (context, animation,
                                        secondaryAnimation) =>
                                        SignUpVieww(),
                                    transitionsBuilder: (context, animation,
                                        secondaryAnimation, child) {
                                      return FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      );
                                    },
                                  ),
                                );
                              },
                              child: Padding(
                                padding:
                                const EdgeInsets.symmetric(vertical: 10),
                                child: RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'NEW RECEIVER? ',
                                        style: GoogleFonts.sourceCodePro(
                                          color:
                                          Colors.white.withOpacity(0.7),
                                          fontSize: 14.0,
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'REGISTER HERE',
                                        style: GoogleFonts.sourceCodePro(
                                          color: Colors.white,
                                          fontSize: 14.0,
                                          fontWeight: FontWeight.bold,
                                          decoration:
                                          TextDecoration.underline,
                                          shadows: [
                                            Shadow(
                                              blurRadius: 5.0,
                                              color: Colors.blueAccent,
                                              offset: Offset(0, 0),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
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
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.blueAccent.withOpacity(0.1),
            blurRadius: 5,
            spreadRadius: 1,
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: GoogleFonts.sourceCodePro(
          color: Colors.white,
          fontSize: 16.0,
          letterSpacing: 1.2,
        ),
        cursorColor: Colors.blueAccent,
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
              color: Colors.blueAccent.withOpacity(0.3),
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(
              color: Colors.blueAccent,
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

class _BlueMatrixGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue.withOpacity(0.03)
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

    // Draw random blue dots
    final random = Random();
    for (int i = 0; i < 50; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final dotPaint = Paint()
        ..color = Colors.blueAccent.withOpacity(random.nextDouble() * 0.1)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x, y), random.nextDouble() * 1.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}