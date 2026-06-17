import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:timeencoded/admin/adminui.dart';
import 'package:timeencoded/user/senderui.dart';

class AdminMail extends StatefulWidget {
  final String reciverid;

  const AdminMail({Key? key, required this.reciverid}) : super(key: key);

  @override
  _MailState createState() => _MailState();
}

class _MailState extends State<AdminMail> {
  final TextEditingController subjectController = TextEditingController();
  final TextEditingController messageController = TextEditingController();
  bool isSending = false;
  int sendCount = 0;

  @override
  void initState() {
    print(widget.reciverid);
    super.initState();
    Firebase.initializeApp().then((_) {
      fetchAndSendMail();
    });
  }

  String generateRandomKey(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    Random rnd = Random();
    return String.fromCharCodes(
      Iterable.generate(length, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))),
    );
  }

  Future<void> fetchAndSendMail() async {
    final dbRef = FirebaseDatabase.instance.ref().child("user");
    final requestsRef = FirebaseDatabase.instance.ref().child("requests");
    final snapshot = await dbRef.get();

    if (snapshot.exists) {
      final Map data = snapshot.value as Map;

      data.forEach((key, value) async {
        if (value['ukey'].toString() == widget.reciverid.trim()) {
          final generatedKey = generateRandomKey(16);

          subjectController.text = "SECURE ACCESS KEY - ${value['name']}";
          messageController.text = "Your secure access key is: $generatedKey\n\n"
              "This key will expire after use. Do not share it with anyone.";

          // Update in user table
          await dbRef.child(key).update({'status': generatedKey});

          // Find and update the corresponding request in requests table
          final requestsSnapshot = await requestsRef.get();
          if (requestsSnapshot.exists) {
            final Map requestsData = requestsSnapshot.value as Map;
            requestsData.forEach((requestKey, requestValue) async {
              if (requestValue['uid'] == widget.reciverid.trim() &&
                  requestValue['status'] == 'accept') {
                await requestsRef.child(requestKey).update({
                  'mailkey': generatedKey,
                  'keyGeneratedTime': DateTime.now().millisecondsSinceEpoch,
                });
                print("Mail key updated in requests database.");
              }
            });
          }

          // Update in secretinformation table if needed
          final secretInfoRef = FirebaseDatabase.instance.ref().child("secretinformation");
          final secretSnapshot = await secretInfoRef.get();

          if (secretSnapshot.exists) {
            final Map secretData = secretSnapshot.value as Map;
            secretData.forEach((secKey, secValue) async {
              if (secValue['requestedBy'].toString() == widget.reciverid.trim()) {
                await secretInfoRef.child(secKey).update({'mailkey': generatedKey});
                print("Mail key updated in secretinformation.");
              }
            });
          }

          // Send email
          sendEmail(value['email'], value['name']);
        }
      });
    } else {
      print("No data found in Firebase.");
    }
  }

  Future<void> sendEmail(String recipientEmail, String name) async {
    if (sendCount >= 5) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => ComplaintForm()),
      );
      return;
    }

    setState(() => isSending = true);

    String username = 'javaa3775@gmail.com';
    String password = 'ujkn gvig seio ftzq';

    final smtpServer = gmail(username, password);

    final message = Message()
      ..from = Address(username, 'GeoEncrypted Security')
      ..recipients.add(recipientEmail)
      ..subject = subjectController.text
      ..text = messageController.text;

    try {
      final sendReport = await send(message, smtpServer);
      print('Message sent: $sendReport');
      sendCount++;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('SECURE KEY TRANSMITTED!',
              style: TextStyle(fontFamily: 'Courier', color: Colors.white)),
          backgroundColor: Colors.green[800],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: Colors.greenAccent, width: 1),
          ),
        ),
      );

      if (sendCount >= 5) {
        Future.delayed(Duration(seconds: 2), () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => ComplaintForm()),
          );
        });
      }
    } on MailerException catch (e) {
      print('Message not sent. $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('TRANSMISSION FAILED!',
              style: TextStyle(fontFamily: 'Courier', color: Colors.white)),
          backgroundColor: Colors.red[800],
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      setState(() => isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AdminDashboard()),
        );
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text(
            'SECURE KEY TRANSMISSION',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
              fontFamily: 'Courier',
            ),
          ),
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
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                _buildCyberInputField(
                  controller: subjectController,
                  label: 'SECURE SUBJECT',
                  icon: Icons.subject,
                ),
                SizedBox(height: 20),
                _buildCyberInputField(
                  controller: messageController,
                  label: 'ENCRYPTED MESSAGE',
                  icon: Icons.message,
                  maxLines: 5,
                ),
                SizedBox(height: 30),
                _buildCyberButton(
                  icon: Icons.send,
                  text: isSending ? 'TRANSMITTING...' : 'RE-TRANSMIT KEY',
                  onPressed: isSending ? null : () => fetchAndSendMail(),
                  isLoading: isSending,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCyberInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      style: TextStyle(
        color: Colors.white,
        fontFamily: 'Courier',
        letterSpacing: 1.2,
      ),
      maxLines: maxLines,
      cursorColor: Colors.redAccent,
      cursorWidth: 1.5,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.black.withOpacity(0.7),
        labelText: label,
        labelStyle: TextStyle(
          color: Colors.white.withOpacity(0.7),
          fontFamily: 'Courier',
        ),
        prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.7)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.redAccent.withOpacity(0.3),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.redAccent,
            width: 1.5,
          ),
        ),
        contentPadding: EdgeInsets.symmetric(vertical: 18, horizontal: 20),
      ),
    );
  }

  Widget _buildCyberButton({
    required IconData icon,
    required String text,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: LinearGradient(
          colors: [
            Color(0xFF660000),
            Color(0xFF330000),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.redAccent.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onPressed,
          splashColor: Colors.redAccent.withOpacity(0.2),
          highlightColor: Colors.redAccent.withOpacity(0.1),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                else
                  Icon(icon, color: Colors.white, size: 24),
                if (!isLoading) SizedBox(width: 12),
                Text(
                  text,
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Courier',
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}