import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';

import 'admin/adminlogin.dart';
import 'authgate/auth1.dart';
import 'authgate/auth2.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GeoCrypt',
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Courier New',
        primarySwatch: Colors.green,
      ),
      home: HackerHomePage(),
    );
  }
}

class HackerHomePage extends StatefulWidget {
  @override
  _HackerHomePageState createState() => _HackerHomePageState();
}

class _HackerHomePageState extends State<HackerHomePage> with SingleTickerProviderStateMixin {
  String _displayText = '';
  String _finalText = 'GEOCRYPT SECURE ACCESS';
  late AnimationController _glitchController;
  late Animation<double> _glitchAnimation;

  @override
  void initState() {
    super.initState();
    _typeWriterEffect();

    _glitchController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 2),
    )..repeat(reverse: true);

    _glitchAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _glitchController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _glitchController.dispose();
    super.dispose();
  }

  void _typeWriterEffect() async {
    await Future.delayed(Duration(milliseconds: 500));

    for (int i = 0; i <= _finalText.length; i++) {
      await Future.delayed(Duration(milliseconds: 50 + Random().nextInt(30)));
      setState(() {
        _displayText = _finalText.substring(0, i);
      });
    }

    // Add terminal cursor blinking effect
    while (mounted) {
      await Future.delayed(Duration(milliseconds: 500));
      setState(() {
        _displayText = _finalText + (Random().nextDouble() > 0.5 ? '_' : '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _buildMatrixBackground(),
          _buildScanLines(),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedBuilder(
                    animation: _glitchAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          0,
                          (Random().nextDouble() * 4 * _glitchAnimation.value) - 2,
                        ),
                        child: child,
                      );
                    },
                    child: Text(
                      _displayText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.greenAccent,
                        letterSpacing: 3.0,
                        shadows: [
                          Shadow(
                            color: Colors.green.withOpacity(0.8),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 50.0),
                  _buildHackerButton('USER', Colors.greenAccent, AuthGate(), Icons.send),
                  /*SizedBox(height: 20.0),
                  _buildHackerButton('RECEIVER', Colors.blueAccent, AuthGated(), Icons.download),*/
                  SizedBox(height: 20.0),
                  _buildHackerButton('ADMIN', Colors.redAccent, AdminLogin(), Icons.admin_panel_settings),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                'SECURE MESSAGE TRANSMISSION SYSTEM',
                style: TextStyle(
                  color: Colors.grey.withOpacity(0.5),
                  fontSize: 12,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHackerButton(String text, Color color, Widget page, IconData icon) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 10,
            spreadRadius: 0,
            offset: Offset(0, 0),
          ),
        ],
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.black,
            Colors.black,
            color.withOpacity(0.1),
          ],
        ),
        border: Border.all(
          color: color,
          width: 1.5,
        ),
      ),
      child: ElevatedButton(
        onPressed: () {
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => page,
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
              transitionDuration: Duration(milliseconds: 500),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: EdgeInsets.symmetric(vertical: 18.0, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            SizedBox(width: 15),
            Text(
              text,
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatrixBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black,
            Colors.black,
            Color(0xFF001C00),
            Colors.black,
          ],
          stops: [0.0, 0.3, 0.7, 1.0],
        ),
      ),
    );
  }

  Widget _buildScanLines() {
    return IgnorePointer(
      child: Opacity(
        opacity: 0.05,
        child: Column(
          children: List.generate(
            30,
                (index) => Expanded(
              child: Container(
                margin: EdgeInsets.symmetric(vertical: 1),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.greenAccent.withOpacity(0.5),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}