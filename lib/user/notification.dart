import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:timeencoded/user/senderui.dart';

import 'mail.dart';

class RequestStreamPage extends StatefulWidget {
  @override
  _RequestStreamPageState createState() => _RequestStreamPageState();
}

class _RequestStreamPageState extends State<RequestStreamPage> {
  final DatabaseReference _databaseReference =
  FirebaseDatabase.instance.ref().child('secretinformation');
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  // Store request data at class level
  Map<String, Map<String, dynamic>> requestData = {};

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => ComplaintForm()),
        );
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text(
            'PENDING REQUESTS',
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
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black, Color(0xFF001000)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: StreamBuilder<DatabaseEvent>(
            stream: _databaseReference.onValue,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: Colors.greenAccent),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'DATABASE CONNECTION ERROR',
                    style: GoogleFonts.sourceCodePro(
                      color: Colors.greenAccent,
                      fontSize: 16,
                    ),
                  ),
                );
              }

              if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                final data = snapshot.data!.snapshot.value;
                if (data is! Map<dynamic, dynamic>) {
                  return Center(
                    child: Text(
                      'INVALID DATA FORMAT',
                      style: GoogleFonts.sourceCodePro(
                        color: Colors.greenAccent,
                        fontSize: 16,
                      ),
                    ),
                  );
                }

                requestData.clear(); // Clear existing data before updating

                data.forEach((key, value) {
                  if (value is Map<dynamic, dynamic> &&
                      value['receiverstatus'] == 'pending') {
                    // Check if the current user is the intended receiver
                    if (_currentUser != null &&
                        value['uid'] == _currentUser!.uid) {
                      requestData[key.toString()] = Map<String, dynamic>.from(value);
                    }
                  }
                });

                if (requestData.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.hourglass_empty,
                          size: 64,
                          color: Colors.greenAccent.withOpacity(0.5),
                        ),
                        SizedBox(height: 16),
                        Text(
                          'NO PENDING REQUESTS',
                          style: GoogleFonts.sourceCodePro(
                            color: Colors.greenAccent.withOpacity(0.7),
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'All requests are processed',
                          style: GoogleFonts.sourceCodePro(
                            color: Colors.greenAccent.withOpacity(0.5),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.all(16),
                  itemCount: requestData.length,
                  itemBuilder: (context, index) {
                    String itemId = requestData.keys.elementAt(index);
                    Map<String, dynamic> itemData = requestData[itemId]!;

                    String description = itemData['description'] ?? 'ENCRYPTED CONTENT';
                    String location = itemData['location'] ?? 'UNKNOWN LOCATION';
                    String date = itemData['date'] ?? 'UNKNOWN DATE';
                    String receiverid = itemData['requestedBy'] ?? 'UNKNOWN USER';

                    return Container(
                      margin: EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF002000),
                            Color(0xFF001000),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: Colors.greenAccent.withOpacity(0.3),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.greenAccent.withOpacity(0.1),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.calendar_today,
                                    size: 16, color: Colors.greenAccent),
                                SizedBox(width: 8),
                                Text(
                                  date,
                                  style: GoogleFonts.sourceCodePro(
                                    color: Colors.greenAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(Icons.location_on,
                                    size: 16, color: Colors.greenAccent),
                                SizedBox(width: 8),
                                Text(
                                  location,
                                  style: GoogleFonts.sourceCodePro(
                                    color: Colors.greenAccent.withOpacity(0.8),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.description,
                                    size: 16, color: Colors.greenAccent),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    description.length > 100
                                        ? '${description.substring(0, 100)}...'
                                        : description,
                                    style: GoogleFonts.sourceCodePro(
                                      color: Colors.greenAccent.withOpacity(0.6),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16),
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.greenAccent,
                                    Color(0xFF00CC00),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => _acceptRequest(itemId, receiverid),

                                  splashColor: Colors.greenAccent.withOpacity(0.3),
                                  highlightColor: Colors.greenAccent.withOpacity(0.2),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.verified, size: 18, color: Colors.black),
                                        SizedBox(width: 8),
                                        Text(
                                          "AUTHORIZE REQUEST",
                                          style: GoogleFonts.sourceCodePro(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            letterSpacing: 1.2,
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
                    );
                  },
                );
              } else {
                return Center(
                  child: Text(
                    'DATABASE EMPTY',
                    style: GoogleFonts.sourceCodePro(
                      color: Colors.greenAccent,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }
            },
          ),
        ),
      ),
    );
  }

  // Function to update status and clear UI
  void _acceptRequest(String itemId, String receiverid) {
    _databaseReference.child(itemId).update({'receiverstatus': 'accept'}).then((_) {
      setState(() {
        requestData.remove(itemId); // Remove from UI only
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => Mail(reciverid: receiverid), // ✅ pass string
        ),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'REQUEST AUTHORIZED ✅',
            style: TextStyle(fontFamily: 'Courier'),
          ),
          backgroundColor: Colors.green[800],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: Colors.greenAccent, width: 1),
          ),
        ),
      );
    }).catchError((error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'AUTHORIZATION FAILED: $error',
            style: TextStyle(fontFamily: 'Courier'),
          ),
          backgroundColor: Colors.red[800],
        ),
      );
    });
  }

}