import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

import 'adminmail.dart';
import 'adminui.dart';

class AdminRequestsPage extends StatefulWidget {
  @override
  _AdminRequestsPageState createState() => _AdminRequestsPageState();
}

class _AdminRequestsPageState extends State<AdminRequestsPage> {
  final DatabaseReference _requestsRef =
  FirebaseDatabase.instance.ref().child('requests');

  List<Map<dynamic, dynamic>> _requests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  void _loadRequests() {
    _requestsRef.onValue.listen((DatabaseEvent event) {
      if (event.snapshot.value != null) {
        Map<dynamic, dynamic> data = event.snapshot.value as Map<dynamic, dynamic>;
        List<Map<dynamic, dynamic>> requestsList = [];

        data.forEach((key, value) {
          if (value['status'] == 'pending') {
            requestsList.add({
              'requestId': key,
              ...value
            });
          }
        });

        setState(() {
          _requests = requestsList;
          _isLoading = false;
        });
      } else {
        setState(() {
          _requests = [];
          _isLoading = false;
        });
      }
    });
  }

  void _updateRequestStatus(String requestId, String status, String fileId, String receiverid) async {
    try {
      // Update the request status
      await _requestsRef.child(requestId).update({
        'status': status,
        'processedTime': DateTime.now().millisecondsSinceEpoch,
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AdminMail(reciverid: receiverid), // ✅ pass string
        ),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "REQUEST $status".toUpperCase(),
            style: TextStyle(fontFamily: 'Courier'),
          ),
          backgroundColor: status == 'accept' ? Colors.green[800] : Colors.orange[800],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "PROCESSING FAILED: ${e.toString()}",
            style: TextStyle(fontFamily: 'Courier'),
          ),
          backgroundColor: Colors.red[800],
        ),
      );
    }
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'UNKNOWN TIME';

    if (timestamp is int) {
      DateTime date = DateTime.fromMillisecondsSinceEpoch(timestamp);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (timestamp is String) {
      return timestamp;
    }

    return 'INVALID TIME';
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AdminDashboard()),
        );
        return false;
      },

    child: Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          'ACCESS REQUEST MONITOR',
          style: GoogleFonts.sourceCodePro(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        automaticallyImplyLeading: true,
        centerTitle: true,
        backgroundColor: Colors.black,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black, Color(0xFF660000)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border(
              bottom: BorderSide(
                color: Colors.redAccent.withOpacity(0.5),
                width: 1,
              ),
            ),
          ),
        ),

      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.black, Color(0xFF330000)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: Colors.redAccent))
            : _requests.isEmpty
            ? Center(
          child: Text(
            'NO PENDING REQUESTS',
            style: GoogleFonts.sourceCodePro(
              color: Colors.white.withOpacity(0.7),
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        )
            : ListView.builder(
          padding: EdgeInsets.all(16),
          itemCount: _requests.length,
          itemBuilder: (context, index) {
            final request = _requests[index];
            return _buildRequestCard(request);
          },
        ),
      ),
    ),
    );
  }

  Widget _buildRequestCard(Map<dynamic, dynamic> request) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          colors: [
            Color(0xFF330000),
            Color(0xFF220000),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.redAccent.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.redAccent.withOpacity(0.1),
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
            // Header with user info
            Row(
              children: [
                Icon(Icons.person, size: 16, color: Colors.redAccent),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    request['userName']?.toString()?.toUpperCase() ?? 'UNKNOWN USER',
                    style: GoogleFonts.sourceCodePro(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),

            // User email
            Row(
              children: [
                Icon(Icons.email, size: 16, color: Colors.redAccent),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    request['userEmail']?.toString() ?? 'NO EMAIL',
                    style: GoogleFonts.sourceCodePro(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),

            // File information section
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.redAccent.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.description, size: 16, color: Colors.redAccent),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          request['fileTitle']?.toString()?.toUpperCase() ?? 'UNKNOWN FILE',
                          style: GoogleFonts.sourceCodePro(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 14, color: Colors.redAccent.withOpacity(0.7)),
                      SizedBox(width: 8),
                      Text(
                        request['fileDate']?.toString() ?? 'UNKNOWN DATE',
                        style: GoogleFonts.sourceCodePro(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.access_time, size: 14, color: Colors.redAccent.withOpacity(0.7)),
                SizedBox(width: 8),
                Text(
                  'REQUESTED: ${_formatTimestamp(request['requestTime'])}',
                  style: GoogleFonts.sourceCodePro(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),

            // Location coordinates
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on, size: 14, color: Colors.redAccent.withOpacity(0.7)),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'USER: ${request['userLatitude']?.toStringAsFixed(6) ?? 'N/A'}, ${request['userLongitude']?.toStringAsFixed(6) ?? 'N/A'}',
                        style: GoogleFonts.sourceCodePro(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 11,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'FILE: ${request['fileLatitude']?.toStringAsFixed(6) ?? 'N/A'}, ${request['fileLongitude']?.toStringAsFixed(6) ?? 'N/A'}',
                        style: GoogleFonts.sourceCodePro(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Reject Button
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: LinearGradient(
                      colors: [Color(0xFF990000), Color(0xFF660000)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _updateRequestStatus(
                        request['requestId'],
                        'reject',
                        request['fileId'],
                        request['uid'],
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.block, size: 16, color: Colors.white),
                            SizedBox(width: 6),
                            Text(
                              'DENY',
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12),

                // Approve Button
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: LinearGradient(
                      colors: [Color(0xFF00AA00), Color(0xFF006600)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _updateRequestStatus(
                        request['requestId'],
                        'accept',
                        request['fileId'],
                        request['uid'],
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.verified, size: 16, color: Colors.white),
                            SizedBox(width: 6),
                            Text(
                              'APPROVE',
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                letterSpacing: 1.1,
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
          ],
        ),
      ),
    );
  }
}