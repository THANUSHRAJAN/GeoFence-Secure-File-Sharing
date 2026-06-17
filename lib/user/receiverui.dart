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
  runApp(ComplaintsApp());
}

class ComplaintsApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SECURE MESSAGE PORTAL',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Courier',
      ),
      home: ReceiverHomePage(),
    );
  }
}

class ReceiverHomePage extends StatefulWidget {
  @override
  _ReceiverPageState createState() => _ReceiverPageState();
}

class _ReceiverPageState extends State<ReceiverHomePage> {
  String authUserId = "";
  String? receiverId;
  Position? _currentPosition;
  bool _locationLoading = false;

  final DatabaseReference _receiverRef =
  FirebaseDatabase.instance.ref().child('user');
  final DatabaseReference _complaintsRef =
  FirebaseDatabase.instance.ref().child('secretinformation');

  late Stream<int> _timerStream;
  late StreamController<int> _timerController;
  int _timerSeconds = 100;
  Timer? _logoutTimer;
  Timer? _locationCheckTimer;

  @override
  void initState() {
    super.initState();
    _fetchCurrentUserAndReceiverId();
    _startLogoutTimer();
    _getCurrentLocation();
    // Start periodic location updates
    _startPeriodicLocationUpdates();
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
      });

      _receiverRef.once().then((DatabaseEvent event) {
        if (event.snapshot.value != null) {
          Map data = event.snapshot.value as Map<dynamic, dynamic>;
          data.forEach((key, value) {
            if (value['ukey'] == authUserId) {
              setState(() {
                receiverId = value['id'].toString();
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

  Future<void> _sendViewRequest(
      String complaintId, double latitude, double longitude) async {
    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Location not available')),
      );
      return;
    }

    if (!_isWithinDistance(latitude, longitude)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You must be within 10m of the location to view')),
      );
      return;
    }

    await _complaintsRef.child(complaintId).update({
      'receiverstatus': 'pending',
      'requestedBy': authUserId,
      'requestTimestamp': DateTime.now().millisecondsSinceEpoch,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("VIEW REQUEST SENT TO SENDER",
            style: TextStyle(fontFamily: 'Courier')),
        backgroundColor: Colors.blue[800],
      ),
    );
    _resetTimer();
  }

  void _startLocationMonitoring(BuildContext context, String complaintId,
      double fileLat, double fileLon) {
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
                color: Colors.blueAccent,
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
            icon: Icon(Icons.logout, color: Colors.blueAccent),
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
            : _buildComplaintsList(),
      ),
    );
  }

  Widget _buildComplaintsList() {
    return StreamBuilder<DatabaseEvent>(
      stream: _complaintsRef.onValue,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: Colors.blueAccent));
        }

        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return Center(
            child: Text(
              'NO SECURE MESSAGES DETECTED',
              style: GoogleFonts.sourceCodePro(
                color: Colors.blueAccent.withOpacity(0.7),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }

        Map<dynamic, dynamic> rawData =
        snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
        Map<String, dynamic> data = {};
        rawData.forEach((key, value) {
          data[key.toString()] = value;
        });

        List<String> itemIds = data.keys.where((id) {
          final item = data[id];
          return item['id'] == receiverId && item['status'] == 'request';
        }).toList();

        if (itemIds.isEmpty) {
          return Center(
            child: Text(
              'NO MESSAGES AUTHORIZED FOR YOUR ID',
              style: GoogleFonts.sourceCodePro(
                color: Colors.blueAccent.withOpacity(0.7),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }

        return ListView.separated(
          padding: EdgeInsets.all(16),
          separatorBuilder: (context, index) =>
              Divider(height: 1, color: Colors.blueAccent.withOpacity(0.2)),
          itemCount: itemIds.length,
          itemBuilder: (context, index) {
            String itemId = itemIds[index];
            dynamic itemData = data[itemId];

            String date = itemData['date'] ?? 'UNKNOWN DATE';
            String description = itemData['description'] ?? 'ENCRYPTED CONTENT';
            double latitude = (itemData['latitude'] is num)
                ? (itemData['latitude'] as num).toDouble()
                : 0.0;
            double longitude = (itemData['longitude'] is num)
                ? (itemData['longitude'] as num).toDouble()
                : 0.0;
            String receiverStatus = itemData['receiverstatus'] ?? 'not_requested';
            String fileUrl = itemData['file'] ?? '';

            bool isWithinDistance = _isWithinDistance(latitude, longitude);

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
                        Icon(Icons.calendar_today,
                            size: 16, color: Colors.blueAccent),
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
                                'Target Latitude: ${latitude.toStringAsFixed(6)}',
                                style: GoogleFonts.sourceCodePro(
                                  color: Colors.blueAccent.withOpacity(0.8),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Target Longitude: ${longitude.toStringAsFixed(6)}',
                                style: GoogleFonts.sourceCodePro(
                                  color: Colors.blueAccent.withOpacity(0.8),
                                ),
                              ),
                              SizedBox(height: 4),
                              if (_currentPosition != null)
                                Text(
                                  'Your Location: ${_currentPosition!.latitude.toStringAsFixed(6)}, ${_currentPosition!.longitude.toStringAsFixed(6)}',
                                  style: GoogleFonts.sourceCodePro(
                                    color: Colors.blueAccent.withOpacity(0.6),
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
                    SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.description, size: 16, color: Colors.blueAccent),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            description.length > 100
                                ? '${description.substring(0, 100)}...'
                                : description,
                            style: GoogleFonts.sourceCodePro(
                              color: Colors.blueAccent.withOpacity(0.6),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    if (receiverStatus == 'not_requested')
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(
                              colors: isWithinDistance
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
                              onTap: isWithinDistance
                                  ? () => _sendViewRequest(itemId, latitude, longitude)
                                  : null,
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.remove_red_eye,
                                        size: 18, color: Colors.white),
                                    SizedBox(width: 8),
                                    Text(
                                      isWithinDistance
                                          ? 'REQUEST TO VIEW'
                                          : 'MOVE TO LOCATION',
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
                      )
                    else if (receiverStatus == 'pending')
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.orange.withOpacity(0.3),
                            border: Border.all(color: Colors.orange),
                          ),
                          child: Padding(
                            padding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.access_time, size: 18, color: Colors.orange),
                                SizedBox(width: 8),
                                Text(
                                  'PENDING APPROVAL',
                                  style: GoogleFonts.sourceCodePro(
                                    color: Colors.orange,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else if (receiverStatus == 'accept')
                        Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              gradient: LinearGradient(
                                colors: isWithinDistance
                                    ? [Colors.greenAccent, Colors.green]
                                    : [Colors.grey, Colors.grey[700]!],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: isWithinDistance
                                    ? () {
                                  _resetTimer();
                                  _startLocationMonitoring(
                                      context, itemId, latitude, longitude);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ComplaintDetailsPage(
                                        fileUrl: fileUrl,
                                        receiverId: receiverId,
                                      ),
                                    ),
                                  );
                                }
                                    : null,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_circle,
                                          size: 18, color: Colors.white),
                                      SizedBox(width: 8),
                                      Text(
                                        isWithinDistance ? 'VIEW FILE' : 'MOVE TO LOCATION',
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

/*


class ComplaintDetailsPage extends StatefulWidget {
  final String imageUrl; // Firebase Storage URL

  const ComplaintDetailsPage({Key? key, required this.imageUrl}) : super(key: key);

  @override
  State<ComplaintDetailsPage> createState() => _ComplaintDetailsPageState();
}

class _ComplaintDetailsPageState extends State<ComplaintDetailsPage> {
  bool _isLoading = true;
  String? _filePath; // Local path of the downloaded PDF

  @override
  void initState() {
    super.initState();
    _downloadAndSavePdf();
  }

  Future<void> _downloadAndSavePdf() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final filePath = "${dir.path}/complaint.pdf";

      // Download PDF
      await Dio().download(widget.imageUrl, filePath);

      setState(() {
        _filePath = filePath;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error downloading PDF: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load PDF: $e")),
      );
      Navigator.pop(context); // Go back if there's an error
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Complaint PDF")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator()) // Show loader
          : _filePath != null
          ? PDFView(
        filePath: _filePath!,
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: true,
        pageFling: true,
      )
          : const Center(child: Text("Failed to open PDF")),
    );
  }
}
*/
/*
class ComplaintDetailsPage extends StatefulWidget {
  final String fileUrl; // Firebase Storage URL

  const ComplaintDetailsPage({Key? key, required this.fileUrl}) : super(key: key);

  @override
  State<ComplaintDetailsPage> createState() => _ComplaintDetailsPageState();
}

class _ComplaintDetailsPageState extends State<ComplaintDetailsPage> {
  bool _isLoading = true;
  String? _filePath; // Local path of the downloaded PDF
  bool _isPdf = false;

  @override
  void initState() {
    super.initState();
    _checkFileType();
  }

  // Check if the file is a PDF or an image
  void _checkFileType() {
    if (widget.fileUrl.endsWith(".pdf")) {
      _isPdf = true;
      _downloadAndSavePdf();
    } else {
      setState(() {
        _isLoading = false; // No need to load, it's an image
      });
    }
  }

  // Download PDF file and save it locally
  Future<void> _downloadAndSavePdf() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final filePath = "${dir.path}/complaint.pdf";

      // Download PDF
      await Dio().download(widget.fileUrl, filePath);

      setState(() {
        _filePath = filePath;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error downloading PDF: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load PDF: $e")),
      );
      Navigator.pop(context); // Go back if there's an error
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Complaint Details")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator()) // Show loader
          : _isPdf
          ? _filePath != null
          ? PDFView(
        filePath: _filePath!,
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: true,
        pageFling: true,
      )
          : const Center(child: Text("Failed to open PDF"))
          : Center(child: Image.network(widget.fileUrl)), // Show image if not PDF
    );
  }
}
*/



/*
class ComplaintDetailsPage extends StatefulWidget {
  final String? receiverId;
  final String fileUrl;
  const ComplaintDetailsPage({required this.fileUrl, required this.receiverId});

  @override
  State<ComplaintDetailsPage> createState() => _ComplaintDetailsPageState();
}

class _ComplaintDetailsPageState extends State<ComplaintDetailsPage> {
  final _keyController = TextEditingController();
  bool _keyVerified = false;
  bool _isLoading = false;
  String? _filePath;
  String _fileType = '';
  late VideoPlayerController _videoController;
  ChewieController? _chewieController;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void dispose() {
    _videoController.dispose();
    _chewieController?.dispose();
    _audioPlayer.dispose();
    super.dispose();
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
      final filePath = "${dir.path}/complaint.pdf";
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
      const SnackBar(content: Text("Failed to load file.")),
    );
    Navigator.pop(context);
  }

  Future<void> _verifyKeyAndLoadData() async {
    setState(() => _isLoading = true);
    final key = _keyController.text.trim();

    final dbRef = FirebaseDatabase.instance.reference().child('secretinformation');

    final snapshot = await dbRef.once();
    final data = snapshot.snapshot.value as Map<dynamic, dynamic>?;

    if (data != null) {
      data.forEach((keyId, value) async {
        if (value['recieverid'] == widget.receiverId && value['mailkey'] == key) {
          final matchedFileUrl = value['file'];
          _detectFileType(matchedFileUrl);
          setState(() {
            _keyVerified = true;
          });

          // Reset mailkey to '' after 30 seconds
          Timer(const Duration(seconds: 30), () {
            dbRef.child(keyId).update({'mailkey': ''});
          });
        }
      });

      if (!_keyVerified) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Key mismatch or unauthorized access.")),
        );
      }
    } else {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No data found.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (_isLoading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (!_keyVerified) {
      content = Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Enter Access Key:", style: TextStyle(fontSize: 18)),
            const SizedBox(height: 10),
            TextFormField(
              controller: _keyController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: "Enter the secure key",
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _verifyKeyAndLoadData,
              child: const Text("Submit"),
            ),
          ],
        ),
      );
    } else {
      switch (_fileType) {
        case 'pdf':
          content = _filePath != null
              ? PDFView(filePath: _filePath!)
              : const Center(child: Text("Failed to open PDF"));
          break;
        case 'image':
          content = Image.network(widget.fileUrl, errorBuilder: (c, o, s) => const Text("Invalid image"));
          break;
        case 'video':
          content = _chewieController != null
              ? Chewie(controller: _chewieController!)
              : const Text("Error loading video");
          break;
        case 'audio':
          content = Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.audiotrack, size: 80),
              ElevatedButton(
                onPressed: () => _audioPlayer.play(),
                child: const Text("Play Audio"),
              ),
              ElevatedButton(
                onPressed: () => _audioPlayer.pause(),
                child: const Text("Pause"),
              ),
            ],
          );
          break;
        default:
          content = const Center(child: Text("Unsupported file type."));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Complaint Details")),
      body: Center(child: content),
    );
  }
}

*/






class ComplaintDetailsPage extends StatefulWidget {
  final String? receiverId;
  final String fileUrl;
  const ComplaintDetailsPage({required this.fileUrl, required this.receiverId});

  @override
  State<ComplaintDetailsPage> createState() => _ComplaintDetailsPageState();
}

class _ComplaintDetailsPageState extends State<ComplaintDetailsPage> {
  final _keyController = TextEditingController();
  bool _keyVerified = false;
  bool _isLoading = false;
  String? _filePath;
  String _fileType = '';
  late VideoPlayerController _videoController;
  ChewieController? _chewieController;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _preventScreenshots();
  }

  @override
  void dispose() {
    _videoController.dispose();
    _chewieController?.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  // Prevent screenshots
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
      final filePath = "${dir.path}/complaint.pdf";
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
        content: Text("TRANSMISSION FAILED", style: TextStyle(fontFamily: 'Courier')),
        backgroundColor: Colors.red[800],
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _verifyKeyAndLoadData() async {
    setState(() => _isLoading = true);
    final key = _keyController.text.trim();

    final dbRef = FirebaseDatabase.instance.reference().child('secretinformation');

    final snapshot = await dbRef.once();
    final data = snapshot.snapshot.value as Map<dynamic, dynamic>?;

    if (data != null) {
      data.forEach((keyId, value) async {
        if (value['id'] == widget.receiverId && value['mailkey'] == key) {
          final matchedFileUrl = value['file'];
          _detectFileType(matchedFileUrl);
          setState(() {
            _keyVerified = true;
          });

          // Reset mailkey to '' after 30 seconds
          Timer(const Duration(seconds: 30), () {
            dbRef.child(keyId).update({'mailkey': ''});
          });
        }
      });

      if (!_keyVerified) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("ACCESS DENIED: INVALID KEY", style: TextStyle(fontFamily: 'Courier')),
            backgroundColor: Colors.red[800],
          ),
        );
      }
    } else {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("NO ENCRYPTED DATA FOUND", style: TextStyle(fontFamily: 'Courier')),
          backgroundColor: Colors.red[800],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (_isLoading) {
      content = Center(
        child: CircularProgressIndicator(color: Colors.blueAccent),
      );
    } else if (!_keyVerified) {
      content = Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.black, Color(0xFF000820)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock, size: 64, color: Colors.blueAccent),
              SizedBox(height: 20),
              Text(
                "SECURE ACCESS REQUIRED",
                style: GoogleFonts.sourceCodePro(
                  color: Colors.blueAccent,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              SizedBox(height: 10),
              Text(
                "ENTER DECRYPTION KEY",
                style: GoogleFonts.sourceCodePro(
                  color: Colors.blueAccent.withOpacity(0.7),
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 30),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.black.withOpacity(0.7),
                  border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
                ),
                child: TextFormField(
                  controller: _keyController,
                  style: GoogleFonts.sourceCodePro(
                    color: Colors.blueAccent,
                    letterSpacing: 1.5,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(20),
                    hintText: "ENTER SECURE KEY",
                    hintStyle: GoogleFonts.sourceCodePro(
                      color: Colors.blueAccent.withOpacity(0.5),
                    ),
                    prefixIcon: Icon(Icons.vpn_key, color: Colors.blueAccent.withOpacity(0.7)),
                  ),
                ),
              ),
              SizedBox(height: 30),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: [Colors.blueAccent, Color(0xFF0066FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _verifyKeyAndLoadData,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 30, vertical: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_open, color: Colors.white),
                          SizedBox(width: 12),
                          Text(
                            "DECRYPT CONTENT",
                            style: GoogleFonts.sourceCodePro(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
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
    } else {
      switch (_fileType) {
        case 'pdf':
          content = _filePath != null
              ? PDFView(filePath: _filePath!)
              : Center(
            child: Text(
              "DECRYPTION FAILED",
              style: GoogleFonts.sourceCodePro(color: Colors.blueAccent),
            ),
          );
          break;
        case 'image':
          content = Image.network(
            widget.fileUrl,
            errorBuilder: (c, o, s) => Center(
              child: Text(
                "CORRUPTED IMAGE DATA",
                style: GoogleFonts.sourceCodePro(color: Colors.blueAccent),
              ),
            ),
          );
          break;
        case 'video':
          content = _chewieController != null
              ? Chewie(controller: _chewieController!)
              : Center(
            child: Text(
              "VIDEO DECRYPTION ERROR",
              style: GoogleFonts.sourceCodePro(color: Colors.blueAccent),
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
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: LinearGradient(
                          colors: [Colors.blueAccent, Color(0xFF0066FF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _audioPlayer.play(),
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            child: Row(
                              children: [
                                Icon(Icons.play_arrow, color: Colors.white),
                                SizedBox(width: 8),
                                Text(
                                  "PLAY",
                                  style: GoogleFonts.sourceCodePro(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 20),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: LinearGradient(
                          colors: [Color(0xFF660000), Colors.redAccent],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _audioPlayer.pause(),
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            child: Row(
                              children: [
                                Icon(Icons.pause, color: Colors.white),
                                SizedBox(width: 8),
                                Text(
                                  "PAUSE",
                                  style: GoogleFonts.sourceCodePro(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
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
          );
          break;
        default:
          content = Center(
            child: Text(
              "UNSUPPORTED FILE TYPE",
              style: GoogleFonts.sourceCodePro(color: Colors.blueAccent),
            ),
          );
      }
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          "SECURE DECRYPTION PORTAL",
          style: GoogleFonts.sourceCodePro(
            color: Colors.blueAccent,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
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
          ),
        ),
        iconTheme: IconThemeData(color: Colors.blueAccent),
      ),
      body: content,
    );
  }
}