import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';

class ProfilePage extends StatefulWidget {
  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  final DatabaseReference _usersRef = FirebaseDatabase.instance.ref().child('user');
  Map<String, dynamic> _userData = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  void _fetchUserData() async {
    if (_currentUser != null) {
      try {
        final snapshot = await _usersRef.orderByChild('ukey').equalTo(_currentUser!.uid).once();

        if (snapshot.snapshot.value != null) {
          final data = snapshot.snapshot.value as Map<dynamic, dynamic>;
          // Get the first user that matches the ukey
          final userEntry = data.entries.first;
          setState(() {
            _userData = Map<String, dynamic>.from(userEntry.value);
            _isLoading = false;
          });
        } else {
          setState(() {
            _isLoading = false;
          });
        }
      } catch (e) {
        print("Error fetching user data: $e");
        setState(() {
          _isLoading = false;
        });
      }
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          'USER PROFILE',
          style: GoogleFonts.sourceCodePro(
            color: Colors.greenAccent,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.black,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black, Color(0xFF001000)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border(
              bottom: BorderSide(
                color: Colors.greenAccent.withOpacity(0.5),
                width: 1,
              ),
            ),
          ),
        ),
        iconTheme: IconThemeData(color: Colors.greenAccent),
      ),
      body: _isLoading
          ? Center(
        child: CircularProgressIndicator(color: Colors.greenAccent),
      )
          : _currentUser == null
          ? Center(
        child: Text(
          'NO USER LOGGED IN',
          style: GoogleFonts.sourceCodePro(
            color: Colors.greenAccent,
            fontSize: 16,
          ),
        ),
      )
          : _userData.isEmpty
          ? Center(
        child: Text(
          'USER DATA NOT FOUND',
          style: GoogleFonts.sourceCodePro(
            color: Colors.greenAccent,
            fontSize: 16,
          ),
        ),
      )
          : Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.black, Color(0xFF001000)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Column(
            children: [
              // Profile Header
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: LinearGradient(
                    colors: [Color(0xFF002000), Color(0xFF001000)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.greenAccent.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.greenAccent.withOpacity(0.2),
                      child: Icon(
                        Icons.person,
                        size: 40,
                        color: Colors.greenAccent,
                      ),
                    ),
                    SizedBox(height: 15),
                    Text(
                      _userData['name'] ?? 'Unknown',
                      style: GoogleFonts.sourceCodePro(
                        color: Colors.greenAccent,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      _userData['email'] ?? 'No email',
                      style: GoogleFonts.sourceCodePro(
                        color: Colors.greenAccent.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),

              // User Details Card
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: LinearGradient(
                    colors: [Color(0xFF002000), Color(0xFF001000)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.greenAccent.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailItem(
                        Icons.vpn_key,
                        'USER ID',
                        _userData['id'] ?? 'N/A',
                      ),
                      Divider(color: Colors.greenAccent.withOpacity(0.2)),
                      _buildDetailItem(
                        Icons.phone,
                        'CONTACT',
                        _userData['contact'] ?? 'N/A',
                      ),
                      Divider(color: Colors.greenAccent.withOpacity(0.2)),
                      _buildDetailItem(
                        Icons.location_on,
                        'LOCATION',
                        _userData['location'] ?? 'N/A',
                      ),

                      Divider(color: Colors.greenAccent.withOpacity(0.2)),
                      _buildDetailItem(
                        Icons.fingerprint,
                        'FIREBASE UID',
                        _currentUser!.uid,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),

              // Auth Info Card
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: LinearGradient(
                    colors: [Color(0xFF002000), Color(0xFF001000)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.greenAccent.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AUTHENTICATION INFO',
                        style: GoogleFonts.sourceCodePro(
                          color: Colors.greenAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 10),
                      _buildDetailItem(
                        Icons.email,
                        'VERIFIED EMAIL',
                        _currentUser!.emailVerified ? 'YES' : 'NO',
                      ),
                      Divider(color: Colors.greenAccent.withOpacity(0.2)),
                      _buildDetailItem(
                        Icons.calendar_today,
                        'ACCOUNT CREATED',
                        _currentUser!.metadata.creationTime?.toString() ?? 'Unknown',
                      ),
                      Divider(color: Colors.greenAccent.withOpacity(0.2)),
                      _buildDetailItem(
                        Icons.access_time,
                        'LAST SIGN-IN',
                        _currentUser!.metadata.lastSignInTime?.toString() ?? 'Unknown',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.greenAccent.withOpacity(0.7)),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.sourceCodePro(
                    color: Colors.greenAccent.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: GoogleFonts.sourceCodePro(
                    color: Colors.greenAccent,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}