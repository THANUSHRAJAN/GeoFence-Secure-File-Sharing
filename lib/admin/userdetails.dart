import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';

import 'adminui.dart';

class AdminUsersPage extends StatefulWidget {
  @override
  _AdminUsersPageState createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final DatabaseReference _usersRef = FirebaseDatabase.instance.ref().child('user');
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _sortBy = 'name';
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  void _fetchUsers() async {
    try {
      final snapshot = await _usersRef.once();
      if (snapshot.snapshot.value != null) {
        final data = snapshot.snapshot.value as Map<dynamic, dynamic>;
        List<Map<String, dynamic>> users = [];

        data.forEach((key, value) {
          users.add({
            'key': key.toString(),
            ...Map<String, dynamic>.from(value)
          });
        });

        setState(() {
          _users = users;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Error fetching users: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredAndSortedUsers {
    List<Map<String, dynamic>> filteredUsers = _users.where((user) {
      final name = user['name']?.toString().toLowerCase() ?? '';
      final email = user['email']?.toString().toLowerCase() ?? '';
      final id = user['id']?.toString().toLowerCase() ?? '';
      final query = _searchQuery.toLowerCase();

      return name.contains(query) || email.contains(query) || id.contains(query);
    }).toList();

    filteredUsers.sort((a, b) {
      var aValue = a[_sortBy]?.toString() ?? '';
      var bValue = b[_sortBy]?.toString() ?? '';

      if (_sortAscending) {
        return aValue.compareTo(bValue);
      } else {
        return bValue.compareTo(aValue);
      }
    });

    return filteredUsers;
  }

  void _showUserDetails(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'USER DETAILS',
          style: GoogleFonts.sourceCodePro(
            color: Colors.white, // Changed to white
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Name', user['name']),
              _buildDetailRow('Email', user['email']),
              _buildDetailRow('User ID', user['id']),
              _buildDetailRow('Contact', user['contact']),
              _buildDetailRow('Location', user['location']),
              _buildDetailRow('Status', user['status']),
              _buildDetailRow('Firebase UID', user['ukey']),
              _buildDetailRow('Database Key', user['key']),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'CLOSE',
              style: GoogleFonts.sourceCodePro(
                color: Colors.white, // Changed to white
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String? value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              '$label:',
              style: GoogleFonts.sourceCodePro(
                color: Colors.white, // Changed to white
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value ?? 'N/A',
              style: GoogleFonts.sourceCodePro(
                color: Colors.white, // Changed to white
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
            'USER MANAGEMENT',
            style: GoogleFonts.sourceCodePro(
              color: Colors.white, // Changed to white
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
              icon: Icon(Icons.refresh, color: Colors.white), // Changed to white
              onPressed: _fetchUsers,
              tooltip: 'Refresh Users',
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
                            color: Colors.white, // Changed to white
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search users...',
                            hintStyle: GoogleFonts.sourceCodePro(
                              color: Colors.white.withOpacity(0.5), // Changed to white
                            ),
                            prefixIcon: Icon(Icons.search, color: Colors.white), // Changed to white
                            border: InputBorder.none,
                          ),
                        ),
                        SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              'Sort by:',
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white, // Changed to white
                              ),
                            ),
                            SizedBox(width: 10),
                            DropdownButton<String>(
                              value: _sortBy,
                              dropdownColor: Colors.black,
                              style: GoogleFonts.sourceCodePro(color: Colors.white), // Changed to white
                              onChanged: (value) => setState(() => _sortBy = value!),
                              items: [
                                DropdownMenuItem(value: 'name', child: Text('Name', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 'email', child: Text('Email', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 'id', child: Text('ID', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 'location', child: Text('Location', style: TextStyle(color: Colors.white))),
                              ],
                            ),
                            Spacer(),
                            IconButton(
                              icon: Icon(
                                _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                                color: Colors.white, // Changed to white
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

              // Users List
              Expanded(
                child: _isLoading
                    ? Center(child: CircularProgressIndicator(color: Colors.white)) // Changed to white
                    : _filteredAndSortedUsers.isEmpty
                    ? Center(
                  child: Text(
                    _searchQuery.isEmpty ? 'NO USERS FOUND' : 'NO MATCHING USERS',
                    style: GoogleFonts.sourceCodePro(
                      color: Colors.white, // Changed to white
                      fontSize: 16,
                    ),
                  ),
                )
                    : ListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filteredAndSortedUsers.length,
                  itemBuilder: (context, index) {
                    final user = _filteredAndSortedUsers[index];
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
                          backgroundColor: Colors.redAccent.withOpacity(0.2),
                          child: Icon(Icons.person, color: Colors.white), // Changed to white
                        ),
                        title: Text(
                          user['name'] ?? 'Unknown',
                          style: GoogleFonts.sourceCodePro(
                            color: Colors.white, // Changed to white
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user['email'] ?? 'No email',
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white.withOpacity(0.7), // Changed to white
                              ),
                            ),
                            Text(
                              'ID: ${user['id']} • ${user['location']}',
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white.withOpacity(0.5), // Changed to white
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        trailing: Icon(
                          Icons.visibility,
                          color: Colors.white.withOpacity(0.7), // Changed to white
                        ),
                        onTap: () => _showUserDetails(user),
                      ),
                    );
                  },
                ),
              ),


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
            color: Colors.white, // Changed to white
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.sourceCodePro(
            color: Colors.white.withOpacity(0.7), // Changed to white
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}