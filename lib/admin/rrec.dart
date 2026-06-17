/*
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class ReceiverRecords extends StatefulWidget {
  @override
  _ReceiverRecordsRecordsState createState() => _ReceiverRecordsRecordsState();
}

class _ReceiverRecordsRecordsState extends State<ReceiverRecords> {
  final DatabaseReference _database = FirebaseDatabase.instance.ref().child("Receiver");

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Receiver Records", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepPurple,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(10),
        child: StreamBuilder<DatabaseEvent>(
          stream: _database.onValue,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text("Error loading data"));
            }

            if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
              return const Center(child: Text("No sender records found"));
            }

            Map<dynamic, dynamic> data =
            snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
            List<Map<String, dynamic>> senderList = [];

            data.forEach((key, value) {
              if (value is Map<dynamic, dynamic>) {
                senderList.add({
                  'ukey': key,
                  'name': value['name'] ?? "No Name",
                  'email': value['email'] ?? "No Email",
                  'contact': value['contact'] ?? "No Contact",
                  'location': value['location'] ?? "No Location",
                  'status': value['status'] ?? "No Status",
                });
              }
            });

            return ListView.builder(
              itemCount: senderList.length,
              itemBuilder: (context, index) {
                final senderData = senderList[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 4,
                  child: ListTile(
                    leading: const Icon(Icons.person, color: Colors.deepPurple, size: 30),
                    title: Text(
                      senderData['name'],
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    subtitle: Text(
                      "Email: ${senderData['email']}\n"
                          "Contact: ${senderData['contact']}\n"
                          "Location: ${senderData['location']}\n"
                          "Status: ${senderData['status']}",
                      style: const TextStyle(fontSize: 14),
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
*/
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'adminui.dart';

class ReceiverRecords extends StatefulWidget {
  @override
  _ReceiverRecordsState createState() => _ReceiverRecordsState();
}

class _ReceiverRecordsState extends State<ReceiverRecords> {
  final DatabaseReference _database = FirebaseDatabase.instance.ref().child("Receiver");

  Future<bool> _onWillPop() async {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => AdminDashboard()),
    );
    return false; // Prevent default back action
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Receiver Records", style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.deepPurple,
          centerTitle: true,
        ),
        body: Padding(
          padding: const EdgeInsets.all(10),
          child: StreamBuilder<DatabaseEvent>(
            stream: _database.onValue,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(child: Text("Error loading data"));
              }
              if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                return const Center(child: Text("No sender records found"));
              }

              Map<dynamic, dynamic> data =
              snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
              List<Map<String, dynamic>> senderList = [];

              data.forEach((key, value) {
                if (value is Map<dynamic, dynamic>) {
                  senderList.add({
                    'ukey': key,
                    'name': value['name'] ?? "No Name",
                    'email': value['email'] ?? "No Email",
                    'contact': value['contact'] ?? "No Contact",
                    'location': value['location'] ?? "No Location",
                    'status': value['status'] ?? "No Status",
                  });
                }
              });

              return ListView.builder(
                itemCount: senderList.length,
                itemBuilder: (context, index) {
                  final senderData = senderList[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 4,
                    child: ListTile(
                      leading: const Icon(Icons.person, color: Colors.deepPurple, size: 30),
                      title: Text(
                        senderData['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      subtitle: Text(
                        "Email: ${senderData['email']}\n"
                            "Contact: ${senderData['contact']}\n"
                            "Location: ${senderData['location']}\n"
                            "Status: ${senderData['status']}",
                        style: const TextStyle(fontSize: 14),
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
