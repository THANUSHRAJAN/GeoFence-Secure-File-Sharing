import 'dart:async';
import 'package:chewie/chewie.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_windowmanager/flutter_windowmanager.dart';
import 'package:geolocator/geolocator.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timeencoded/user/senderlogin.dart';
import 'package:video_player/video_player.dart';
import 'package:google_fonts/google_fonts.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(UserFileView());
}

class UserFileView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SECURE MESSAGE PORTAL',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Courier',
      ),
      home: AdminFileReceiveHomePage(),
    );
  }
}

class AdminFileReceiveHomePage extends StatefulWidget {
  @override
  _ReceiverPageState createState() => _ReceiverPageState();
}

class _ReceiverPageState extends State<AdminFileReceiveHomePage> {
  String authUserId = "";
  String? receiverId;
  String? userName;
  String? userEmail;
  Position? _currentPosition;
  bool _locationLoading = false;

  final DatabaseReference _receiverRef =
  FirebaseDatabase.instance.ref().child('user');
  final DatabaseReference _adminFilesRef =
  FirebaseDatabase.instance.ref().child('adminsecretinformation');
  final DatabaseReference _requestsRef =
  FirebaseDatabase.instance.ref().child('requests');

  late Stream<int> _timerStream;
  late StreamController<int> _timerController;
  int _timerSeconds = 100;
  Timer? _logoutTimer;
  Timer? _locationCheckTimer;

  // Map to store approved file IDs and their mailkeys
  Map<String, String> _approvedFiles = {};

  @override
  void initState() {
    super.initState();
    _fetchCurrentUserAndReceiverId();
    _startLogoutTimer();
    _getCurrentLocation();
    _startPeriodicLocationUpdates();
    _loadApprovedRequests();
  }

  void _loadApprovedRequests() {
    _requestsRef.onValue.listen((DatabaseEvent event) {
      if (event.snapshot.value != null) {
        Map<dynamic, dynamic> data = event.snapshot.value as Map<dynamic, dynamic>;
        Map<String, String> approvedFiles = {};

        data.forEach((key, value) {
          if (value['status'] == 'accept' &&
              value['userId'] == receiverId &&
              value['mailkey'] != null) {
            approvedFiles[value['fileId']] = value['mailkey'];
          }
        });

        setState(() {
          _approvedFiles = approvedFiles;
        });
      }
    });
  }

  void _startPeriodicLocationUpdates() {
    _locationCheckTimer = Timer.periodic(Duration(seconds: 3), (timer) {
      _getCurrentLocation();
    });
  }

  void _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
      });
    } catch (e) {
      print("Error getting location: $e");
    }
  }

  void _fetchCurrentUserAndReceiverId() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        authUserId = user.uid;
        userEmail = user.email;
      });

      _receiverRef.once().then((DatabaseEvent event) {
        if (event.snapshot.value != null) {
          Map<dynamic, dynamic> data = event.snapshot.value as Map<dynamic, dynamic>;
          data.forEach((key, value) {
            if (value['ukey'] == authUserId) {
              setState(() {
                receiverId = value['id'].toString();
                userName = value['name']?.toString() ?? 'Unknown User';
              });
            }
          });
        }
      }).catchError((error) {
        print("Error fetching user data: $error");
      });
    }
  }

  void _startLogoutTimer() {
    _timerController = StreamController<int>();
    _timerStream = _timerController.stream;

    _logoutTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_timerSeconds > 0) {
        _timerSeconds--;
        _timerController.add(_timerSeconds);
      } else {
        _logoutAndNavigate();
        timer.cancel();
      }
    });
  }

  void _resetTimer() {
    setState(() {
      _timerSeconds = 100;
    });
  }

  void _logoutAndNavigate() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => LoginPage()),
      );
    }
  }

  bool _isWithinDistance(double fileLat, double fileLon) {
    if (_currentPosition == null) return false;

    double distance = Geolocator.distanceBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      fileLat,
      fileLon,
    );

    return distance <= 10.0; // 10 meters
  }

  void _startLocationMonitoring(BuildContext context, String fileId,
      double fileLat, double fileLon, String fileUrl) {
    Timer? monitoringTimer;
    monitoringTimer = Timer.periodic(Duration(seconds: 3), (timer) async {
      if (!_isWithinDistance(fileLat, fileLon)) {
        timer.cancel();
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("You moved out of the secure 10m radius. Access revoked."),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  void _requestFileAccess(String fileId, Map<dynamic, dynamic> fileData) async {
    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Cannot determine your location. Please try again."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Check if user already has a pending request for this file
    bool hasPendingRequest = false;
    final snapshot = await _requestsRef.get();
    if (snapshot.exists) {
      Map<dynamic, dynamic> data = snapshot.value as Map<dynamic, dynamic>;
      data.forEach((key, value) {
        if (value['fileId'] == fileId && value['userId'] == receiverId && value['status'] == 'pending') {
          hasPendingRequest = true;
        }
      });
    }

    if (hasPendingRequest) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("You already have a pending request for this file."),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Create a request entry
    String requestId = _requestsRef.push().key!;
    Map<String, dynamic> requestData = {
      'fileId': fileId,
      'fileTitle': fileData['title']?.toString() ?? 'Unknown Title',
      'fileDate': fileData['date']?.toString() ?? 'Unknown Date',
      'fileLatitude': fileData['latitude'] is num ? (fileData['latitude'] as num).toDouble() : 0.0,
      'fileLongitude': fileData['longitude'] is num ? (fileData['longitude'] as num).toDouble() : 0.0,
      'userId': receiverId,
      'uid': authUserId,
      'userName': userName,
      'userEmail': userEmail,
      'userLatitude': _currentPosition!.latitude,
      'userLongitude': _currentPosition!.longitude,
      'requestTime': ServerValue.timestamp,
      'status': 'pending',
    };

    try {
      await _requestsRef.child(requestId).set(requestData);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Access request sent to admin."),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to send request. Please try again."),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showMailKeyDialog(BuildContext context, String fileId, double latitude, double longitude, String fileUrl) {
    TextEditingController mailKeyController = TextEditingController();
    bool isWithinDistance = _isWithinDistance(latitude, longitude);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return WillPopScope(
          onWillPop: () async => false,
          child: AlertDialog(
            backgroundColor: Colors.black,
            title: Text(
              'ENTER MAIL KEY',
              style: GoogleFonts.sourceCodePro(
                color: Colors.blueAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Please enter the mail key sent to your email to access this file.',
                  style: GoogleFonts.sourceCodePro(
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
                SizedBox(height: 16),
                TextFormField(
                  controller: mailKeyController,
                  style: GoogleFonts.sourceCodePro(
                    color: Colors.white,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.grey[900],
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.blueAccent),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.blueAccent),
                    ),
                    hintText: 'Enter mail key',
                    hintStyle: GoogleFonts.sourceCodePro(
                      color: Colors.grey[600],
                    ),
                  ),
                ),
                if (!isWithinDistance)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      '⚠️ You are not within the required 10m radius',
                      style: GoogleFonts.sourceCodePro(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: Text(
                  'CANCEL',
                  style: GoogleFonts.sourceCodePro(
                    color: Colors.grey,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: isWithinDistance ? () {
                  String enteredKey = mailKeyController.text.trim();
                  String correctKey = _approvedFiles[fileId] ?? '';

                  if (enteredKey == correctKey) {
                    Navigator.pop(context);
                    _resetTimer();
                    _startLocationMonitoring(context, fileId, latitude, longitude, fileUrl);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AdminFileViewPage(fileUrl: fileUrl),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Invalid mail key. Please try again."),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                } : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                ),
                child: Text(
                  'VERIFY',
                  style: GoogleFonts.sourceCodePro(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _logoutTimer?.cancel();
    _timerController.close();
    _locationCheckTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: StreamBuilder<int>(
          stream: _timerStream,
          initialData: _timerSeconds,
          builder: (context, snapshot) {
            return Text(
              'SESSION EXPIRES IN ${snapshot.data}s',
              style: GoogleFonts.sourceCodePro(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            );
          },
        ),
        backgroundColor: Colors.black,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black, Color(0xFF000820)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border(
              bottom: BorderSide(
                color: Colors.blueAccent.withOpacity(0.5),
                width: 1,
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: Colors.white),
            onPressed: _logoutAndNavigate,
            tooltip: 'TERMINATE SESSION',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.black, Color(0xFF000820)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: receiverId == null
            ? Center(child: CircularProgressIndicator(color: Colors.blueAccent))
            : _buildAdminFilesList(),
      ),
    );
  }

  Widget _buildAdminFilesList() {
    return StreamBuilder<DatabaseEvent>(
      stream: _adminFilesRef.onValue,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: Colors.blueAccent));
        }

        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return Center(
            child: Text(
              'NO ADMIN FILES AVAILABLE',
              style: GoogleFonts.sourceCodePro(
                color: Colors.white.withOpacity(0.7),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }

        Map<dynamic, dynamic> rawData = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
        Map<String, dynamic> data = {};
        rawData.forEach((key, value) {
          data[key.toString()] = value;
        });

        // Show only files marked for requests
        List<String> itemIds = data.keys.where((id) {
          final item = data[id];
          return item['status'] == 'request';
        }).toList();

        if (itemIds.isEmpty) {
          return Center(
            child: Text(
              'NO ADMIN FILES FOUND',
              style: GoogleFonts.sourceCodePro(
                color: Colors.white.withOpacity(0.7),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }

        return ListView.separated(
          padding: EdgeInsets.all(16),
          separatorBuilder: (context, index) => Divider(height: 1, color: Colors.blueAccent.withOpacity(0.2)),
          itemCount: itemIds.length,
          itemBuilder: (context, index) {
            String itemId = itemIds[index];
            Map<dynamic, dynamic> itemData = data[itemId] as Map<dynamic, dynamic>;

            String date = itemData['date']?.toString() ?? 'UNKNOWN DATE';
            String title = itemData['title']?.toString() ?? 'ADMIN FILE';
            double latitude = (itemData['latitude'] is num)
                ? (itemData['latitude'] as num).toDouble()
                : 0.0;
            double longitude = (itemData['longitude'] is num)
                ? (itemData['longitude'] as num).toDouble()
                : 0.0;
            String fileUrl = itemData['file']?.toString() ?? '';

            bool isWithinDistance = _isWithinDistance(latitude, longitude);
            bool canViewFile = _approvedFiles.containsKey(itemId);

            return Container(
              margin: EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF001133),
                    Color(0xFF000822),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: Colors.blueAccent.withOpacity(0.3),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blueAccent.withOpacity(0.1),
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
                        Icon(Icons.admin_panel_settings, size: 16, color: Colors.blueAccent),
                        SizedBox(width: 8),
                        Text(
                          'ADMIN FILE',
                          style: GoogleFonts.sourceCodePro(
                            color: Colors.blueAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Spacer(),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: canViewFile ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: canViewFile ? Colors.green : Colors.orange,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            canViewFile ? 'ACCESS GRANTED' : 'REQUEST ACCESS',
                            style: GoogleFonts.sourceCodePro(
                              color: canViewFile ? Colors.green : Colors.orange,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.calendar_today, size: 16, color: Colors.blueAccent),
                        SizedBox(width: 8),
                        Text(
                          date,
                          style: GoogleFonts.sourceCodePro(
                            color: Colors.blueAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    Text(
                      title,
                      style: GoogleFonts.sourceCodePro(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.location_on, size: 16, color: Colors.blueAccent),
                        SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Latitude: ${latitude.toStringAsFixed(6)}',
                                style: GoogleFonts.sourceCodePro(
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Longitude: ${longitude.toStringAsFixed(6)}',
                                style: GoogleFonts.sourceCodePro(
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                              SizedBox(height: 4),
                              if (_currentPosition != null)
                                Text(
                                  'Your Location: ${_currentPosition!.latitude.toStringAsFixed(6)}, ${_currentPosition!.longitude.toStringAsFixed(6)}',
                                  style: GoogleFonts.sourceCodePro(
                                    color: Colors.white.withOpacity(0.6),
                                    fontSize: 12,
                                  ),
                                ),
                              SizedBox(height: 4),
                              Text(
                                isWithinDistance
                                    ? '✓ WITHIN 10m RADIUS'
                                    : '✗ OUTSIDE 10m RADIUS',
                                style: GoogleFonts.sourceCodePro(
                                  color: isWithinDistance
                                      ? Colors.greenAccent
                                      : Colors.redAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (!canViewFile)
                          Container(
                            margin: EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              gradient: LinearGradient(
                                colors: [Colors.orangeAccent, Colors.orange],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => _requestFileAccess(itemId, itemData),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.send, size: 18, color: Colors.white),
                                      SizedBox(width: 8),
                                      Text(
                                        'REQUEST ACCESS',
                                        style: GoogleFonts.sourceCodePro(
                                          color: Colors.white,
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
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(
                              colors: (canViewFile && isWithinDistance)
                                  ? [Colors.blueAccent, Color(0xFF0066FF)]
                                  : [Colors.grey, Colors.grey[700]!],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: (canViewFile && isWithinDistance)
                                  ? () {
                                _showMailKeyDialog(context, itemId, latitude, longitude, fileUrl);
                              }
                                  : null,
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.visibility, size: 18, color: Colors.white),
                                    SizedBox(width: 8),
                                    Text(
                                      (canViewFile && isWithinDistance)
                                          ? 'VIEW FILE'
                                          : 'NOT APPROVED',
                                      style: GoogleFonts.sourceCodePro(
                                        color: Colors.white,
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
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class AdminFileViewPage extends StatefulWidget {
  final String fileUrl;

  const AdminFileViewPage({required this.fileUrl});

  @override
  _AdminFileViewPageState createState() => _AdminFileViewPageState();
}

class _AdminFileViewPageState extends State<AdminFileViewPage> {
  bool _isLoading = true;
  String? _filePath;
  String _fileType = '';
  late VideoPlayerController _videoController;
  ChewieController? _chewieController;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _preventScreenshots();
    _detectFileType(widget.fileUrl);
  }

  @override
  void dispose() {
    _videoController.dispose();
    _chewieController?.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _preventScreenshots() async {
    await FlutterWindowManager.addFlags(FlutterWindowManager.FLAG_SECURE);
  }

  void _detectFileType(String fileUrl) {
    final uri = Uri.parse(fileUrl);
    final path = uri.path.toLowerCase();

    if (path.endsWith('.pdf')) {
      _fileType = 'pdf';
      _downloadAndSavePdf(fileUrl);
    } else if (path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.gif')) {
      _fileType = 'image';
      setState(() => _isLoading = false);
    } else if (path.endsWith('.mp4') ||
        path.endsWith('.mov') ||
        path.endsWith('.avi')) {
      _fileType = 'video';
      _setupVideoPlayer(fileUrl);
    } else if (path.endsWith('.mp3') ||
        path.endsWith('.wav') ||
        path.endsWith('.aac')) {
      _fileType = 'audio';
      _setupAudioPlayer(fileUrl);
    } else {
      _fileType = 'unsupported';
      setState(() => _isLoading = false);
    }
  }

  Future<void> _downloadAndSavePdf(String fileUrl) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final filePath = "${dir.path}/admin_file.pdf";
      await Dio().download(fileUrl, filePath);
      setState(() {
        _filePath = filePath;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("PDF download error: $e");
      _showError();
    }
  }

  void _setupVideoPlayer(String fileUrl) {
    _videoController = VideoPlayerController.network(fileUrl)
      ..initialize().then((_) {
        _chewieController = ChewieController(
          videoPlayerController: _videoController,
          autoPlay: false,
          looping: false,
        );
        setState(() => _isLoading = false);
      }).catchError((e) {
        debugPrint("Video load error: $e");
        _showError();
      });
  }

  void _setupAudioPlayer(String fileUrl) async {
    try {
      await _audioPlayer.setUrl(fileUrl);
      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint("Audio load error: $e");
      _showError();
    }
  }

  void _showError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "FAILED TO LOAD FILE",
          style: TextStyle(fontFamily: 'Courier'),
        ),
        backgroundColor: Colors.red[800],
      ),
    );
    Navigator.pop(context);
  }


  @override
  Widget build(BuildContext context) {
    Widget content;

    if (_isLoading) {
      content = Center(child: CircularProgressIndicator(color: Colors.blueAccent));
    } else {
      switch (_fileType) {
        case 'pdf':
          content = _filePath != null
              ? PDFView(filePath: _filePath!)
              : Center(
            child: Text(
              "FAILED TO OPEN PDF",
              style: GoogleFonts.sourceCodePro(color: Colors.white),
            ),
          );
          break;
        case 'image':
          content = Image.network(
            widget.fileUrl,
            errorBuilder: (c, o, s) => Center(
              child: Text(
                "FAILED TO LOAD IMAGE",
                style: GoogleFonts.sourceCodePro(color: Colors.white),
              ),
            ),
          );
          break;
        case 'video':
          content = _chewieController != null
              ? Chewie(controller: _chewieController!)
              : Center(
            child: Text(
              "FAILED TO LOAD VIDEO",
              style: GoogleFonts.sourceCodePro(color: Colors.white),
            ),
          );
          break;
        case 'audio':
          content = Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.black, Color(0xFF000820)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.audiotrack, size: 80, color: Colors.blueAccent),
                SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: () => _audioPlayer.play(),
                      child: Text("PLAY"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                      ),
                    ),
                    SizedBox(width: 20),
                    ElevatedButton(
                      onPressed: () => _audioPlayer.pause(),
                      child: Text("PAUSE"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
          break;
        default:
          content = Center(
            child: Text(
              "UNSUPPORTED FILE TYPE",
              style: GoogleFonts.sourceCodePro(color: Colors.white),
            ),
          );
      }
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          "ADMIN FILE VIEWER",
          style: GoogleFonts.sourceCodePro(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.black,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: content,
    );
  }
}