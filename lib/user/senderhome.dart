import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:timeencoded/user/profile.dart';
import 'package:timeencoded/user/senderlogin.dart';
import 'package:timeencoded/user/senderui.dart';


import 'adminviewfile.dart';
import 'receiverui.dart';

class SenderHomePage extends StatefulWidget {
  @override
  _SenderHomePageState createState() => _SenderHomePageState();
}

class _SenderHomePageState extends State<SenderHomePage> {
  bool _isLoading = false;
  int _currentIndex = 0;

  // Green accent on black theme
  final Color primaryColor = Colors.greenAccent;
  final Color secondaryColor = Colors.green;
  final Color accentColor = Colors.greenAccent.withOpacity(0.2);
  final Color backgroundColor = Colors.black;
  final Color textColor = Colors.white;

  final List<Widget> _pages = [
    ComplaintForm(),
    ComplaintsApp(),
    UserFileView(),
    ProfilePage(),
  ];

  Future<void> _logout() async {
    setState(() => _isLoading = true);
    await FirebaseAuth.instance.signOut();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock, size: 32, color: Colors.black),
            SizedBox(width: 12),
            Text(
              'Secure User Home',
              style: TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        backgroundColor: primaryColor,
        elevation: 4,
        iconTheme: IconThemeData(color: Colors.black),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: Colors.black),
            onSelected: (value) {
              if (value == 'logout') {
                _logout();
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: primaryColor),
                      SizedBox(width: 8),
                      Text('Logout'),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      drawer: _buildSenderDrawer(),
      body: _pages[_currentIndex],


      bottomNavigationBar: _buildSenderBottomNav(),
    );
  }

  Widget _buildSenderDrawer() {
    return Drawer(
      child: Container(
        color: backgroundColor,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: primaryColor,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.black,
                    child: Icon(
                      Icons.security,
                      size: 36,
                      color: primaryColor,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    "Secure Sender",
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    FirebaseAuth.instance.currentUser?.email ??
                        "sender@secure.com",
                    style: TextStyle(
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
            _buildDrawerItem(
              icon: Icons.send,
              title: 'Send',
              index: 0,
            ),
            _buildDrawerItem(
              icon: Icons.download,
              title: 'Receive',
              index: 1,
            ),
            _buildDrawerItem(
              icon: Icons.file_copy_outlined,
              title: 'Admin Informations',
              index: 2,
            ),
            Divider(color: primaryColor.withOpacity(0.5)),
            _buildDrawerItem(
              icon: Icons.person,
              title: 'Profile',
              index: 3,
            ),

          ],
        ),
      ),
    );
  }

  Widget _buildSenderBottomNav() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      backgroundColor: Colors.black,
      selectedItemColor: primaryColor,
      unselectedItemColor: Colors.white70,
      selectedLabelStyle: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
      type: BottomNavigationBarType.fixed,
      elevation: 10,
      onTap: (index) => setState(() => _currentIndex = index),
      items: [
        BottomNavigationBarItem(
          icon: Icon(Icons.send_outlined),
          activeIcon: Icon(Icons.send),
          label: 'Send',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.download_outlined),
          activeIcon: Icon(Icons.download),
          label: 'Receive',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.admin_panel_settings_outlined),
          activeIcon: Icon(Icons.admin_panel_settings),
          label: 'Admin Information',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outlined),
          activeIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required int index,
  }) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _currentIndex == index ? accentColor : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: _currentIndex == index ? primaryColor : textColor,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: _currentIndex == index ? primaryColor : textColor,
            fontWeight:
            _currentIndex == index ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: () {
          setState(() => _currentIndex = index);
          Navigator.pop(context);
        },
      ),
    );
  }
}
