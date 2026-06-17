import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:timeencoded/user/senderhome.dart';
import 'package:timeencoded/user/senderlogin.dart';
import 'package:web3dart/web3dart.dart' as web3;
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:web_socket_channel/io.dart';
import 'package:basic_utils/basic_utils.dart';
import 'package:crypto/crypto.dart';
import 'package:geolocator/geolocator.dart';
import 'mail.dart';
import 'notification.dart';

class ComplaintForm extends StatefulWidget {
  @override
  _ComplaintFormState createState() => _ComplaintFormState();
}

class _ComplaintFormState extends State<ComplaintForm> {
  final String _rpcURL = "http://192.168.1.47:7545";
  final String _wsURL = "ws://192.168.1.47:7545/";
  final String _privateKey = "0x954b0ec7631ee1856b000ddea8bb5d9076e68aaec6e819832e17a23ea8e5ce9f";

  late web3.Web3Client _client;
  late String _abiCode;
  late web3.EthereumAddress _contractAddress;
  late web3.Credentials _credentials;
  late web3.DeployedContract _contract;
  late web3.ContractFunction _setNameFunction;

  int _transactionCount = 0;
  bool _isSubmitting = false;
  String _lastTransactionHash = '';
  String _connectionStatus = 'Connecting...';
  String _blockchainError = '';

  late RSAPublicKey publicKey;
  late RSAPrivateKey privateKey;

  File? _selectedFile;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _database = FirebaseDatabase.instance.reference();

  TextEditingController name = TextEditingController();
  TextEditingController description = TextEditingController();
  TextEditingController locationText = TextEditingController();
  TextEditingController reciverid = TextEditingController();
  TextEditingController latitudeController = TextEditingController();
  TextEditingController longitudeController = TextEditingController();

  bool isGettingLocation = false;

  @override
  void initState() {
    super.initState();
    generateKeyPair();
    initialSetup();
  }

  Future<void> initialSetup() async {
    try {
      setState(() {
        _connectionStatus = 'Connecting to blockchain...';
      });

      _client = web3.Web3Client(_rpcURL, http.Client(),
          socketConnector: () => IOWebSocketChannel.connect(_wsURL).cast<String>());

      // Test connection
      final clientVersion = await _client.getClientVersion();
      print("Connected to: $clientVersion");

      await getAbi();
      await getCredentials();
      await getDeployedContract();
      await _getTransactionCount();

      setState(() {
        _connectionStatus = 'Connected to Ganache';
      });

    } catch (e) {
      print("Error initializing Ethereum client: $e");
      setState(() {
        _connectionStatus = 'Connection failed';
        _blockchainError = e.toString();
      });
    }
  }

  Future<void> getAbi() async {
    try {
      String abiStringFile = await rootBundle.loadString("src/artifacts/HelloWorld.json");
      var jsonAbi = jsonDecode(abiStringFile);
      _abiCode = jsonEncode(jsonAbi["abi"]);
      _contractAddress = web3.EthereumAddress.fromHex(jsonAbi["networks"]["5777"]["address"]);
      print("Contract address: $_contractAddress");
    } catch (e) {
      print("Error loading ABI: $e");
      throw Exception("ABI loading failed: $e");
    }
  }

  Future<void> getDeployedContract() async {
    try {
      _contract = web3.DeployedContract(
          web3.ContractAbi.fromJson(_abiCode, "HelloWorld"), _contractAddress);
      _setNameFunction = _contract.function("setName");
      print("Contract deployed successfully");
    } catch (e) {
      print("Error deploying contract: $e");
      throw Exception("Contract deployment failed: $e");
    }
  }

  Future<void> getCredentials() async {
    try {
      _credentials = web3.EthPrivateKey.fromHex(_privateKey);
      final address = await _credentials.extractAddress();
      print("Using account: $address");

      // Check balance
      final balance = await _client.getBalance(address);
      print("Account balance: ${balance.getValueInUnit(web3.EtherUnit.ether)} ETH");

    } catch (e) {
      print("Error loading private key: $e");
      throw Exception("Credentials failed: $e");
    }
  }

  Future<void> _getTransactionCount() async {
    try {
      final address = await _credentials.extractAddress();
      final count = await _client.getTransactionCount(address);
      print("Current transaction count: $count");
      setState(() {
        _transactionCount = count;
      });
    } catch (e) {
      print("Error getting transaction count: $e");
      setState(() {
        _blockchainError = "Tx count error: $e";
      });
    }
  }

  Future<void> _executeBlockchainTransaction() async {
    try {
      // Generate a unique name based on timestamp for each transaction
      String uniqueName = "UserMessage_${DateTime.now().millisecondsSinceEpoch}";

      print("Calling setName with: $uniqueName");

      // Prepare transaction
      final transaction = web3.Transaction.callContract(
        contract: _contract,
        function: _setNameFunction,
        parameters: [uniqueName],
        maxGas: 100000,
      );

      print("Sending transaction...");

      // Send transaction
      final txHash = await _client.sendTransaction(
        _credentials,
        transaction,
        chainId: 1337, // Ganache chain ID
      );

      print("Transaction sent successfully: $txHash");
      setState(() {
        _lastTransactionHash = txHash;
        _blockchainError = '';
      });

      // Wait a bit for transaction to be mined
      await Future.delayed(Duration(seconds: 2));

      // Update transaction count
      await _getTransactionCount();

    } catch (e) {
      print("Error executing blockchain transaction: $e");
      setState(() {
        _blockchainError = "Transaction failed: $e";
      });
      throw e;
    }
  }

  void generateKeyPair() {
    var pair = CryptoUtils.generateRSAKeyPair();
    publicKey = pair.publicKey as RSAPublicKey;
    privateKey = pair.privateKey as RSAPrivateKey;
  }

  String encryptData(String data) {
    final encrypter = encrypt.Encrypter(encrypt.RSA(publicKey: publicKey, privateKey: privateKey));
    return encrypter.encrypt(data).base64;
  }

  String generateBlindSignature(String data) {
    var bytes = utf8.encode(data);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles();
    if (result != null) {
      setState(() => _selectedFile = File(result.files.single.path!));
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      isGettingLocation = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Location services are disabled. Please enable them.'))
        );
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Location permissions are denied'))
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Location permissions are permanently denied, we cannot request permissions.'))
        );
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high
      );

      setState(() {
        latitudeController.text = position.latitude.toStringAsFixed(6);
        longitudeController.text = position.longitude.toStringAsFixed(6);
        isGettingLocation = false;
      });


    } catch (e) {
      setState(() {
        isGettingLocation = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error getting location: $e'))
      );
    }
  }

  Future<void> fetchData() async {
    if (latitudeController.text.isEmpty || longitudeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please enter latitude and longitude coordinates'))
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _blockchainError = '';
    });

    try {
      User? user = _auth.currentUser;
      String? userId = user?.uid;
      String formattedDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
      int currentTimestamp = DateTime.now().millisecondsSinceEpoch;

      String encryptedDescription = encryptData(description.text.trim());
      String encryptedLocationText = encryptData(locationText.text.trim());
      String encryptedLatitude = encryptData(latitudeController.text.trim());
      String encryptedLongitude = encryptData(longitudeController.text.trim());

      String blindSignature = generateBlindSignature(
          encryptedDescription + encryptedLocationText + encryptedLatitude + encryptedLongitude
      );

      String receiverIdValue = reciverid.text.trim();

      // Execute blockchain transaction FIRST
      print("Starting blockchain transaction...");
      await _executeBlockchainTransaction();
      print("Blockchain transaction completed");

      String dataKey = _database.child('secretinformation').push().key ?? '';

      Map<String, dynamic> complaintData = {
        'description': encryptedDescription,
        'location_text': encryptedLocationText,
        'latitude': double.parse(latitudeController.text),
        'longitude': double.parse(longitudeController.text),
        'timestamp': currentTimestamp,
        'id': receiverIdValue,
        'status': 'request',
        'date': formattedDate,
        'uid': userId,
        'datakey': dataKey,
        'mailkey': '',
        'blind_signature': blindSignature,
        'blockchain_tx_hash': _lastTransactionHash,
        'blockchain_tx_count': _transactionCount,
      };

      if (_selectedFile != null) {
        String fileExtension = _selectedFile!.path.split('.').last;
        String fileName = "$dataKey.$fileExtension";
        final storageReference = FirebaseStorage.instance.ref().child('secretinfo/$fileName');
        await storageReference.putFile(_selectedFile!);
        complaintData['file'] = await storageReference.getDownloadURL();
      }

      await _database.child('secretinformation').child(dataKey).set(complaintData);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('MESSAGE TRANSMITTED SUCCESSFULLY'),
              SizedBox(height: 4),
              Text('Blockchain Tx Count: $_transactionCount'),
              SizedBox(height: 4),
              Text('Tx Hash: ${_lastTransactionHash.substring(0, 16)}...'),
            ],
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 6),
        ),
      );

      print("Complaint Filed Successfully");
      name.clear();
      description.clear();
      locationText.clear();
      reciverid.clear();
      latitudeController.clear();
      longitudeController.clear();
      setState(() {
        _selectedFile = null;
        _isSubmitting = false;
      });
    } catch (e) {
      setState(() {
        _isSubmitting = false;
      });
      print("Error submitting complaint: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('TRANSMISSION FAILED: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<bool> _onWillPop() async {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => SenderHomePage()),
    );
    return true;
  }

  Future<void> _testBlockchainConnection() async {
    try {
      setState(() {
        _connectionStatus = 'Testing connection...';
        _blockchainError = '';
      });

      final clientVersion = await _client.getClientVersion();
      final address = await _credentials.extractAddress();
      final balance = await _client.getBalance(address);
      final count = await _client.getTransactionCount(address);

      setState(() {
        _connectionStatus = 'Connected to: $clientVersion';
        _transactionCount = count;
        _blockchainError = 'Balance: ${balance.getValueInUnit(web3.EtherUnit.ether)} ETH';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection successful! Balance: ${balance.getValueInUnit(web3.EtherUnit.ether)} ETH'),
          backgroundColor: Colors.green,
        ),
      );

    } catch (e) {
      setState(() {
        _connectionStatus = 'Connection failed';
        _blockchainError = e.toString();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text('SECURE MESSAGE PORTAL',
            style: TextStyle(
              color: Colors.greenAccent,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          automaticallyImplyLeading: false,
          backgroundColor: Colors.black,
          elevation: 0,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.black, Colors.green.shade900],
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
          actions: [
            IconButton(
              icon: Icon(Icons.notification_important, color: Colors.greenAccent),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => RequestStreamPage()),
                );
              },
            ),
            IconButton(
              icon: Icon(Icons.logout, color: Colors.greenAccent),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => LoginPage()),
                );
              },
            ),
          ],
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black, Color(0xFF001000)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(20.0),
            child: Column(
              children: [
                // Connection status and transaction counter
                _buildConnectionStatus(),
                SizedBox(height: 20),
                _buildTransactionCounter(),
                SizedBox(height: 20),

                _buildCyberInputField(name, 'NAME', Icons.person),
                SizedBox(height: 20),
                _buildCyberInputField(description, 'MESSAGE CONTENT', Icons.description),
                SizedBox(height: 20),
                _buildCyberInputField(locationText, 'LOCATION DESCRIPTION', Icons.location_on),
                SizedBox(height: 20),
                _buildLocationCoordinates(),
                SizedBox(height: 20),
                _buildCyberInputField(reciverid, 'RECEIVER ID', Icons.vpn_key),
                SizedBox(height: 30),
                _buildCyberButton(
                  icon: Icons.attach_file,
                  text: 'ENCRYPTED ATTACHMENT',
                  onPressed: _pickFile,
                ),
                SizedBox(height: 30),
                _buildCyberButton(
                  icon: Icons.send,
                  text: _isSubmitting ? 'TRANSMITTING...' : 'TRANSMIT SECURELY',
                  onPressed: _isSubmitting ? null : fetchData,
                ),

                // Debug button to test blockchain connection
                SizedBox(height: 20),
                _buildCyberButton(
                  icon: Icons.refresh,
                  text: 'TEST BLOCKCHAIN CONNECTION',
                  onPressed: _testBlockchainConnection,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionStatus() {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _connectionStatus.contains('Connected')
              ? Colors.green.withOpacity(0.5)
              : Colors.red.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            _connectionStatus.contains('Connected') ? Icons.check_circle : Icons.error,
            color: _connectionStatus.contains('Connected') ? Colors.green : Colors.red,
            size: 16,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              _connectionStatus,
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'Courier',
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCounter() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.greenAccent.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'BLOCKCHAIN TRANSACTIONS:',
                style: TextStyle(
                  color: Colors.greenAccent.withOpacity(0.7),
                  fontFamily: 'Courier',
                  fontSize: 14,
                ),
              ),
              Text(
                '$_transactionCount',
                style: TextStyle(
                  color: Colors.greenAccent,
                  fontFamily: 'Courier',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (_lastTransactionHash.isNotEmpty) ...[
            SizedBox(height: 8),
            Text(
              'Last Tx: ${_lastTransactionHash.substring(0, 16)}...',
              style: TextStyle(
                color: Colors.greenAccent.withOpacity(0.7),
                fontFamily: 'Courier',
                fontSize: 12,
              ),
            ),
          ],
          if (_blockchainError.isNotEmpty) ...[
            SizedBox(height: 8),
            Text(
              _blockchainError,
              style: TextStyle(
                color: Colors.redAccent,
                fontFamily: 'Courier',
                fontSize: 10,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLocationCoordinates() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'COORDINATES',
          style: TextStyle(
            color: Colors.greenAccent.withOpacity(0.7),
            fontFamily: 'Courier',
            fontSize: 14,
          ),
        ),
        SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildCyberInputField(latitudeController, 'LATITUDE', Icons.explore),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _buildCyberInputField(longitudeController, 'LONGITUDE', Icons.explore),
            ),
            SizedBox(width: 10),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF003300),
                    Color(0xFF001100),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: Colors.greenAccent.withOpacity(0.5),
                  width: 1,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: isGettingLocation ? null : _getCurrentLocation,
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: isGettingLocation
                        ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.greenAccent,
                      ),
                    )
                        : Icon(Icons.gps_fixed, color: Colors.greenAccent),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCyberInputField(TextEditingController controller, String label, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.greenAccent.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        style: TextStyle(
          color: Colors.greenAccent,
          fontFamily: 'Courier',
          letterSpacing: 1.2,
        ),
        cursorColor: Colors.greenAccent,
        cursorWidth: 1.5,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.black.withOpacity(0.7),
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.greenAccent.withOpacity(0.7),
            fontFamily: 'Courier',
          ),
          prefixIcon: Icon(icon, color: Colors.greenAccent.withOpacity(0.7)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Colors.greenAccent.withOpacity(0.3),
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Colors.greenAccent,
              width: 1.5,
            ),
          ),
          contentPadding: EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        ),
      ),
    );
  }

  Widget _buildCyberButton({
    required IconData icon,
    required String text,
    required VoidCallback? onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: LinearGradient(
          colors: onPressed != null
              ? [Color(0xFF003300), Color(0xFF001100)]
              : [Colors.grey, Colors.grey[700]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.greenAccent.withOpacity(0.3),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
        border: Border.all(
          color: Colors.greenAccent.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onPressed,
          splashColor: Colors.greenAccent.withOpacity(0.2),
          highlightColor: Colors.greenAccent.withOpacity(0.1),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isSubmitting && text == 'TRANSMITTING...')
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.greenAccent,
                    ),
                  )
                else
                  Icon(icon, color: Colors.greenAccent, size: 24),
                SizedBox(width: 12),
                Text(
                  text,
                  style: TextStyle(
                    color: Colors.greenAccent,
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