import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'adminui.dart';

class AdminDataSharingPage extends StatefulWidget {
  @override
  _AdminDataSharingPageState createState() => _AdminDataSharingPageState();
}

class _AdminDataSharingPageState extends State<AdminDataSharingPage> {
  final DatabaseReference _secretInfoRef = FirebaseDatabase.instance.ref().child('secretinformation');
  List<Map<String, dynamic>> _dataSharing = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _sortBy = 'date';
  bool _sortAscending = false;

  @override
  void initState() {
    super.initState();
    _fetchDataSharing();
  }

  void _fetchDataSharing() async {
    try {
      final snapshot = await _secretInfoRef.once();
      if (snapshot.snapshot.value != null) {
        final data = snapshot.snapshot.value as Map<dynamic, dynamic>;
        List<Map<String, dynamic>> dataSharing = [];

        data.forEach((key, value) {
          dataSharing.add({
            'key': key.toString(),
            ...Map<String, dynamic>.from(value)
          });
        });

        setState(() {
          _dataSharing = dataSharing;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Error fetching data sharing: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredAndSortedData {
    List<Map<String, dynamic>> filteredData = _dataSharing.where((item) {
      final date = item['date']?.toString().toLowerCase() ?? '';
      final senderId = item['uid']?.toString().toLowerCase() ?? '';
      final receiverId = item['id']?.toString().toLowerCase() ?? '';
      final status = item['status']?.toString().toLowerCase() ?? '';
      final query = _searchQuery.toLowerCase();

      return date.contains(query) ||
          senderId.contains(query) ||
          receiverId.contains(query) ||
          status.contains(query);
    }).toList();

    filteredData.sort((a, b) {
      var aValue = a[_sortBy]?.toString() ?? '';
      var bValue = b[_sortBy]?.toString() ?? '';

      if (_sortBy == 'timestamp' || _sortBy == 'requestTimestamp') {
        aValue = (a[_sortBy] ?? 0).toString();
        bValue = (b[_sortBy] ?? 0).toString();
      }

      if (_sortAscending) {
        return aValue.compareTo(bValue);
      } else {
        return bValue.compareTo(aValue);
      }
    });

    return filteredData;
  }

  String _formatTimestamp(int timestamp) {
    if (timestamp == null) return 'Unknown';
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(date);
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'request':
        return Colors.orange;
      case 'accept':
        return Colors.green;
      case 'pending':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  void _showDataDetails(Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'DATA SHARING DETAILS',
          style: GoogleFonts.sourceCodePro(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Database Key', data['key']),
              _buildDetailRow('Date', data['date']),
              _buildDetailRow('Sender UID', data['uid']),
              _buildDetailRow('Receiver ID', data['id']),
              _buildDetailRow('Status', data['status']),
              _buildDetailRow('Receiver Status', data['receiverstatus'] ?? 'N/A'),
              _buildDetailRow('Created', _formatTimestamp(data['timestamp'])),
              if (data['requestTimestamp'] != null)
                _buildDetailRow('Requested', _formatTimestamp(data['requestTimestamp'])),
              _buildDetailRow('Has File', data['file'] != null ? 'Yes' : 'No'),
              _buildDetailRow('Latitude', data['latitude']?.toString() ?? 'N/A'),
              _buildDetailRow('Longitude', data['longitude']?.toString() ?? 'N/A'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'CLOSE',
              style: GoogleFonts.sourceCodePro(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              '$label:',
              style: GoogleFonts.sourceCodePro(
                color: Colors.white.withOpacity(0.7),
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: GoogleFonts.sourceCodePro(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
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
            'DATA SHARING MONITOR',
            style: GoogleFonts.sourceCodePro(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          backgroundColor: Colors.black,
          elevation: 0,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.black, Color(0xFF200000)],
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
          actions: [
            IconButton(
              icon: Icon(Icons.refresh, color: Colors.white),
              onPressed: _fetchDataSharing,
              tooltip: 'Refresh Data',
            ),
          ],
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black, Color(0xFF200000)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            children: [
              // Search and Filter Section
              Padding(
                padding: EdgeInsets.all(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Column(
                      children: [
                        TextField(
                          onChanged: (value) => setState(() => _searchQuery = value),
                          style: GoogleFonts.sourceCodePro(
                            color: Colors.white,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search by date, ID, status...',
                            hintStyle: GoogleFonts.sourceCodePro(
                              color: Colors.white.withOpacity(0.5),
                            ),
                            prefixIcon: Icon(Icons.search, color: Colors.white),
                            border: InputBorder.none,
                          ),
                        ),
                        SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              'Sort by:',
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 10),
                            DropdownButton<String>(
                              value: _sortBy,
                              dropdownColor: Colors.black,
                              style: GoogleFonts.sourceCodePro(color: Colors.white),
                              onChanged: (value) => setState(() => _sortBy = value!),
                              items: [
                                DropdownMenuItem(value: 'date', child: Text('Date', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 'timestamp', child: Text('Created Time', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 'status', child: Text('Status', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 'id', child: Text('Receiver ID', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 'uid', child: Text('Sender UID', style: TextStyle(color: Colors.white))),
                              ],
                            ),
                            Spacer(),
                            IconButton(
                              icon: Icon(
                                _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                                color: Colors.white,
                              ),
                              onPressed: () => setState(() => _sortAscending = !_sortAscending),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Data Sharing List
              Expanded(
                child: _isLoading
                    ? Center(child: CircularProgressIndicator(color: Colors.white))
                    : _filteredAndSortedData.isEmpty
                    ? Center(
                  child: Text(
                    _searchQuery.isEmpty ? 'NO DATA SHARING RECORDS' : 'NO MATCHING RECORDS',
                    style: GoogleFonts.sourceCodePro(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                )
                    : ListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filteredAndSortedData.length,
                  itemBuilder: (context, index) {
                    final data = _filteredAndSortedData[index];
                    return Container(
                      margin: EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          colors: [Color(0xFF330000), Color(0xFF220000)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: Colors.redAccent.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor: _getStatusColor(data['status'] ?? '').withOpacity(0.2),
                          child: Icon(
                            Icons.security,
                            color: _getStatusColor(data['status'] ?? ''),
                          ),
                        ),
                        title: Text(
                          'Date: ${data['date'] ?? 'Unknown'}',
                          style: GoogleFonts.sourceCodePro(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'From: ${data['uid']?.toString().substring(0, 8)}... • To: ${data['id']}',
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white.withOpacity(0.7),
                              ),
                            ),
                            SizedBox(height: 4),
                            Row(
                              children: [

                                if (data['receiverstatus'] != null) ...[
                                  SizedBox(width: 8),
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(data['receiverstatus'] ?? '').withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: _getStatusColor(data['receiverstatus'] ?? '')),
                                    ),
                                    child: Text(
                                      data['receiverstatus']?.toUpperCase() ?? '',
                                      style: GoogleFonts.sourceCodePro(
                                        color: _getStatusColor(data['receiverstatus'] ?? ''),
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                        trailing: Icon(
                          Icons.visibility,
                          color: Colors.white.withOpacity(0.7),
                        ),
                        onTap: () => _showDataDetails(data),
                      ),
                    );
                  },
                ),
              ),

              // Statistics Footer

            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.sourceCodePro(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.sourceCodePro(
            color: Colors.white.withOpacity(0.7),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}