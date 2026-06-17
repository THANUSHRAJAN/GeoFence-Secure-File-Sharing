import 'package:flutter/material.dart';

import 'package:timeencoded/user/senderlogin.dart';
import '../services/service1.dart';
import 'dart:math';

class SignUpView extends StatefulWidget {
  const SignUpView({Key? key}) : super(key: key);

  @override
  State<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<SignUpView> with SingleTickerProviderStateMixin {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _locationController = TextEditingController();
  final _userIdController = TextEditingController();

  var isLoader = false;
  final AuthService authService = AuthService();
  late AnimationController _flickerController;
  late Animation<double> _flickerAnimation;

  @override
  void initState() {
    super.initState();
    _flickerController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500),
    )..repeat(reverse: true);

    _flickerAnimation = Tween<double>(begin: 0.98, end: 1.0).animate(
      CurvedAnimation(
        parent: _flickerController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _flickerController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        isLoader = true;
      });

      var data = {
        "email": _emailController.text,
        "password": _passwordController.text,
        "name": _usernameController.text,
        "contact": _phoneController.text,
        "location": _locationController.text,
        "id": _userIdController.text,
      };

      await authService.createUsers(data, context);

      setState(() {
        isLoader = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ACCESS GRANTED', style: TextStyle(fontFamily: 'Courier', color: Colors.white)),
          backgroundColor: Colors.green[900],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: Colors.greenAccent, width: 1),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => const LoginPage(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
          ),
        );
        return true;
      },
      child: Scaffold(
        body: Stack(
          children: [
            // Dark Matrix Background
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black,
                      Color(0xFF001000),
                      Colors.black,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: [0.0, 0.5, 1.0],
                  ),
                ),
                child: CustomPaint(
                  painter: _MatrixGridPainter(),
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
                              : Colors.greenAccent.withOpacity(0.05),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: AnimatedBuilder(
                  animation: _flickerAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _flickerAnimation.value,
                      child: child,
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(25.0),
                      border: Border.all(
                        color: Colors.greenAccent.withOpacity(0.3),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.greenAccent.withOpacity(0.2),
                          blurRadius: 30.0,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(30.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header with white text
                          Text(
                            'USER SIGN-UP',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Courier',
                              letterSpacing: 3.0,
                              shadows: [
                                Shadow(
                                  blurRadius: 10.0,
                                  color: Colors.greenAccent,
                                  offset: Offset(0, 0),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 30.0),
                          _buildCyberInputField(
                            _emailController,
                            'EMAIL',
                            Icons.email,
                            TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 20.0),
                          _buildCyberInputField(
                            _passwordController,
                            'PASSWORD',
                            Icons.lock,
                            TextInputType.visiblePassword,
                            obscureText: true,
                          ),
                          const SizedBox(height: 20.0),
                          _buildCyberInputField(
                            _usernameController,
                            'NAME',
                            Icons.person,
                            TextInputType.name,
                          ),
                          const SizedBox(height: 20.0),
                          _buildCyberInputField(
                            _userIdController,
                            'USER ID',
                            Icons.confirmation_num,
                            TextInputType.name,
                          ),
                          const SizedBox(height: 20.0),
                          _buildCyberInputField(
                            _phoneController,
                            'CONTACT',
                            Icons.phone,
                            TextInputType.phone,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Contact number is required';
                              }
                              if (value.length != 10 || !RegExp(r'^[0-9]+$').hasMatch(value)) {
                                return 'Enter a valid 10-digit number';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20.0),
                          _buildCyberInputField(
                            _locationController,
                            'LOCATION',
                            Icons.location_on,
                            TextInputType.streetAddress,
                          ),
                          const SizedBox(height: 40.0),

                          // Submit button
                          AnimatedContainer(
                            duration: Duration(milliseconds: 300),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15.0),
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF003000),
                                  Color(0xFF001000),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.greenAccent.withOpacity(0.4),
                                  blurRadius: 10,
                                  spreadRadius: 1,
                                ),
                              ],
                              border: Border.all(
                                color: Colors.greenAccent.withOpacity(0.8),
                                width: 1.5,
                              ),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(15.0),
                                onTap: isLoader ? null : _submitForm,
                                splashColor: Colors.greenAccent.withOpacity(0.2),
                                highlightColor: Colors.greenAccent.withOpacity(0.1),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                                  child: Center(
                                    child: isLoader
                                        ? SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                        : Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.fingerprint,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                        SizedBox(width: 12),
                                        Text(
                                          'INITIALIZE PROTOCOL',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            fontFamily: 'Courier',
                                            letterSpacing: 1.5,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 30.0),

                          // Login link
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  PageRouteBuilder(
                                    pageBuilder: (context, animation, secondaryAnimation) => const LoginPage(),
                                    transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                      return FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      );
                                    },
                                  ),
                                );
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'EXISTING USER? ',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.7),
                                          fontSize: 14,
                                          fontFamily: 'Courier',
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'AUTHENTICATE HERE',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontFamily: 'Courier',
                                          fontWeight: FontWeight.bold,
                                          decoration: TextDecoration.underline,
                                          shadows: [
                                            Shadow(
                                              blurRadius: 5.0,
                                              color: Colors.greenAccent,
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
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCyberInputField(
      TextEditingController controller,
      String label,
      IconData icon,
      TextInputType keyboardType, {
        bool obscureText = false,
        String? Function(String?)? validator,
      }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.greenAccent.withOpacity(0.1),
            blurRadius: 5,
            spreadRadius: 1,
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        style: TextStyle(
          color: Colors.white,
          fontFamily: 'Courier',
          fontSize: 16,
          letterSpacing: 1.2,
        ),
        cursorColor: Colors.greenAccent,
        cursorWidth: 1.5,
        cursorRadius: Radius.circular(2),
        keyboardType: keyboardType,
        obscureText: obscureText,
        validator: validator, // Add validator here
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.black.withOpacity(0.7),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(
              color: Colors.greenAccent.withOpacity(0.3),
              width: 1,
            ),
          ),
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontFamily: 'Courier',
            letterSpacing: 1.5,
          ),
          suffixIcon: Icon(
            icon,
            color: Colors.white.withOpacity(0.7),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(
              color: Colors.greenAccent,
              width: 1.5,
            ),
          ),
          contentPadding: EdgeInsets.symmetric(
            vertical: 18,
            horizontal: 20,
          ),
          errorStyle: TextStyle(
            color: Colors.redAccent,
            fontFamily: 'Courier',
          ),
        ),
      ),
    );
  }
}

class _MatrixGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.green.withOpacity(0.03)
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

    // Draw random dots
    final random = Random();
    for (int i = 0; i < 50; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final dotPaint = Paint()
        ..color = Colors.greenAccent.withOpacity(random.nextDouble() * 0.1)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x, y), random.nextDouble() * 1.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}