// ✅ IMPORTS
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:ui';
import 'package:location/location.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

//////////////////////////////////////////////////////
// 🔥 GLOBAL NAVIGATOR (CRITICAL FIX)
//////////////////////////////////////////////////////
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

//////////////////////////////////////////////////////
// LOCATION SERVICE
//////////////////////////////////////////////////////
class LocationService {
  final Location location = Location();
  final DatabaseReference db =
  FirebaseDatabase.instance.ref("live_location");

  void startTracking() async {
    bool serviceEnabled = await location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await location.requestService();
      if (!serviceEnabled) return;
    }

    PermissionStatus permissionGranted = await location.hasPermission();
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await location.requestPermission();
      if (permissionGranted != PermissionStatus.granted) return;
    }

    location.changeSettings(
      accuracy: LocationAccuracy.high,
      interval: 2000,
      distanceFilter: 1,
    );

    location.onLocationChanged.listen((loc) {
      if (loc.latitude != null && loc.longitude != null) {
        db.set({
          "lat": loc.latitude,
          "lng": loc.longitude,
          "time": DateTime.now().toString(),
        });
      }
    });
  }
}

//////////////////////////////////////////////////////
// MAIN
//////////////////////////////////////////////////////
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(SafetyApp());
}

class SafetyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      navigatorKey: navigatorKey, // 🔥 IMPORTANT
      home: MainScreen(),
    );
  }
}

//////////////////////////////////////////////////////
// MAIN SCREEN
//////////////////////////////////////////////////////
class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int index = 0;

  final screens = [
    HomeScreen(),
    ContactsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: index, children: screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (i) => setState(() => index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: "Contacts"),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Settings"),
        ],
      ),
    );
  }
}

//////////////////////////////////////////////////////
// HOME SCREEN (🔥 FINAL FIXED)
//////////////////////////////////////////////////////
class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  String status = "SAFE";
  bool isEmergencyTriggered = false;

  late AnimationController _controller;

  final DatabaseReference ref =
  FirebaseDatabase.instance.ref("sos_alert/latest/status");

  @override
  void initState() {
    super.initState();
    listenToSensorData();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
      lowerBound: 0.9,
      upperBound: 1.1,
    )..repeat(reverse: true);
  }

  //////////////////////////////////////////////////////
  // 🔥 FIREBASE LISTENER (PERFECT)
  //////////////////////////////////////////////////////
  void listenToSensorData() async {
    print("🔥 Checking Firebase...");

    // 🔥 Initial fetch
    final snapshot = await ref.get();

    if (snapshot.exists && snapshot.value != null) {
      String value = snapshot.value.toString().toLowerCase();

      print("🔥 Initial Value: $value");

      handleEmergency(value);
    }

    // 🔥 Real-time listener
    ref.onValue.listen((event) {
      if (event.snapshot.value != null) {
        String value = event.snapshot.value.toString().toLowerCase();

        print("🔥 Live Update: $value");

        handleEmergency(value);
      }
    });
  }

  //////////////////////////////////////////////////////
  // 🔥 EMERGENCY HANDLER (FINAL)
  //////////////////////////////////////////////////////
  void handleEmergency(String value) {
    if (value.contains("danger") || value.contains("sos")) {
      print("🚨 EMERGENCY DETECTED");

      if (!isEmergencyTriggered) {
        isEmergencyTriggered = true;

        setState(() {
          status = "DANGER";
        });

        startEmergencyMode();
      }
    } else {
      setState(() {
        status = "SAFE";
        isEmergencyTriggered = false;
      });
    }
  }

  //////////////////////////////////////////////////////
  // 🔥 NAVIGATION FIX (GLOBAL)
  //////////////////////////////////////////////////////
  void startEmergencyMode() {
    print("🚀 OPENING LIVE TRACKING");

    LocationService().startTracking();

    navigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => LiveTrackingScreen()),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void triggerSOS() {
    setState(() {
      status = "DANGER";
    });
    startEmergencyMode();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 50),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Safety Dashboard",
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 30),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                gradient: LinearGradient(
                  colors: status == "SAFE"
                      ? [Colors.green, Colors.teal]
                      : [Colors.red, Colors.orange],
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    status == "SAFE"
                        ? Icons.shield
                        : Icons.warning,
                    size: 50,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    status,
                    style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            const Spacer(),

            ScaleTransition(
              scale: _controller,
              child: GestureDetector(
                onTap: triggerSOS,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Colors.redAccent, Colors.orange],
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      "SOS",
                      style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////
// LIVE TRACKING SCREEN
//////////////////////////////////////////////////////
class LiveTrackingScreen extends StatefulWidget {
  @override
  _LiveTrackingScreenState createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  final DatabaseReference db =
  FirebaseDatabase.instance.ref("live_location");

  final MapController mapController = MapController();

  LatLng currentPosition = LatLng(22.57, 88.36);
  List<LatLng> path = [];

  @override
  void initState() {
    super.initState();

    db.onValue.listen((event) {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);

        double lat = (data["lat"] as num).toDouble();
        double lng = (data["lng"] as num).toDouble();

        LatLng newPos = LatLng(lat, lng);

        setState(() {
          currentPosition = newPos;
          path.add(newPos);
        });

        mapController.move(newPos, 17);
      }
    });
  }

  void shareLocation() async {
    final url =
        "https://maps.google.com/?q=${currentPosition.latitude},${currentPosition.longitude}";
    await launchUrl(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Live Tracking")),
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: currentPosition,
              initialZoom: 16,
            ),
            children: [
              TileLayer(
                urlTemplate:
                "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                userAgentPackageName: "com.atreyee.safetyapp",
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: path,
                    strokeWidth: 6,
                    color: Colors.red,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: currentPosition,
                    width: 60,
                    height: 60,
                    child: const Icon(
                      Icons.location_on,
                      size: 40,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ],
          ),

          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.85),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: const [
                  Icon(Icons.circle, color: Colors.red, size: 10),
                  SizedBox(width: 10),
                  Text(
                    "LIVE TRACKING ACTIVE",
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),

          Positioned(
            bottom: 30,
            right: 20,
            child: FloatingActionButton(
              onPressed: shareLocation,
              child: const Icon(Icons.share),
            ),
          ),
        ],
      ),
    );
  }
}

//////////////////////////////////////////////////////
// CONTACTS + SETTINGS (UNCHANGED)
//////////////////////////////////////////////////////
class ContactsScreen extends StatefulWidget {
  @override
  _ContactsScreenState createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  List<Map<String, String>> contacts = [];

  @override
  void initState() {
    super.initState();
    loadContacts();
  }

  Future<void> saveContacts() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('contacts', jsonEncode(contacts));
  }

  Future<void> loadContacts() async {
    final prefs = await SharedPreferences.getInstance();
    String? data = prefs.getString('contacts');

    if (data != null) {
      setState(() {
        contacts = List<Map<String, String>>.from(jsonDecode(data));
      });
    }
  }

  void addContact(String name, String phone) {
    setState(() {
      contacts.add({"name": name, "phone": phone});
      saveContacts();
    });
  }

  void deleteContact(int index) {
    setState(() {
      contacts.removeAt(index);
      saveContacts();
    });
  }

  void showAddDialog() {
    String name = "";
    String phone = "";

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Add Contact"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(onChanged: (v) => name = v),
            TextField(onChanged: (v) => phone = v),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              if (name.isNotEmpty && phone.isNotEmpty) {
                addContact(name, phone);
                Navigator.pop(context);
              }
            },
            child: Text("Add"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          SizedBox(height: 40),
          Text("Contacts"),
          Expanded(
            child: ListView.builder(
              itemCount: contacts.length,
              itemBuilder: (_, i) {
                final c = contacts[i];
                return ListTile(
                  title: Text(c['name']!),
                  subtitle: Text(c['phone']!),
                  trailing: IconButton(
                    icon: Icon(Icons.delete),
                    onPressed: () => deleteContact(i),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton:
      FloatingActionButton(onPressed: showAddDialog),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  @override
  _SettingsScreenState createState() =>
      _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool alertEnabled = true;

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool('alert', alertEnabled);
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      alertEnabled = prefs.getBool('alert') ?? true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          SizedBox(height: 40),
          Text("Settings"),
          SwitchListTile(
            title: Text("Enable Alerts"),
            value: alertEnabled,
            onChanged: (v) {
              setState(() {
                alertEnabled = v;
                saveSettings();
              });
            },
          ),
        ],
      ),
    );
  }
}