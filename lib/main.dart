import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'settings.dart';
import 'twilio_service.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'watch_shape_detector.dart';

Future<void> main() async {
  await dotenv.load(fileName: '.env');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lockate',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Lockate'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  String _lastStatus = '';
  StreamSubscription<AccelerometerEvent>? _accelSub;
  DateTime _lastFall = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();

    // print(screenHeight);
    // print(screenWidth);
    _accelSub = accelerometerEvents.listen(_onAccelEvent);
  }

  void _onAccelEvent(AccelerometerEvent event) {
    final mag = math.sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );
    // Use a simple threshold. Tune as necessary for target device.
    const threshold = 30.0; // roughly high impact
    final now = DateTime.now();
    if (mag > threshold && now.difference(_lastFall).inSeconds > 10) {
      _lastFall = now;
      _onFallDetected();
    }
  }

  Future<void> _onFallDetected() async {
    setState(() => _lastStatus = 'Fall detected — sending SOS');
    await _handleSosPressed();
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    super.dispose();
  }

  Widget _sosContent(BuildContext context, bool isRound) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Emergency SOS', style: TextStyle(fontSize: 18)),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _handleSosPressed,
          icon: const Icon(Icons.send),
          label: const Text('Send SOS'),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(140, 48),
            backgroundColor: const Color.fromARGB(255, 169, 67, 236),
          ),
        ),
        const SizedBox(height: 12),
        if (_lastStatus.isNotEmpty)
          Flexible(
            child: SingleChildScrollView(
              child: Text(
                _lastStatus,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                maxLines: 5,
              ),
            ),
          ),
      ],
    );
    final screenSize = MediaQuery.of(context).size;
    final screenHeight = screenSize.height;
    final screenWidth = screenSize.width;
    return ClipOval(
      child: Container(
        width: screenWidth,
        height: screenHeight,
        alignment: Alignment.center,
        child: content,
      ),
    );
  }

  Future<void> _handleSosPressed() async {
    final prefs = await SharedPreferences.getInstance();
    final contact = prefs.getString('emergency_contact') ?? '';
    if (contact.isEmpty) {
      setState(() => _lastStatus = 'No emergency contact set. Open settings.');
      return;
    }

    setState(() => _lastStatus = 'Sending SOS...');
    final result = await TwilioService.sendSms(contact, 'SOS: I need help.');

    if (result.success) {
      setState(() => _lastStatus = 'SOS sent successfully to $contact)');
    } else {
      debugPrint('Error sending SOS :\n ${result.error}');
      setState(() => _lastStatus = 'Failed to send SOS');
    }
  }

  @override
  Widget build(BuildContext context) {
    return WatchShape(
      builder: (context, isRound, child) {
        return Scaffold(
          appBar: isRound
              ? null // No AppBar for round watches to save screen space
              : AppBar(
                  backgroundColor: Theme.of(context).colorScheme.inversePrimary,
                  title: Text(widget.title),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.settings),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SettingsPage()),
                      ),
                    ),
                  ],
                ),
          body: GestureDetector(
            onHorizontalDragEnd: (details) {
              // Swipe right to open settings
              if (details.primaryVelocity! > 0) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsPage()),
                );
              }
            },
            child: Center(child: _sosContent(context, isRound)),
          ),
          // floatingActionButton: FloatingActionButton.extended(
          //   onPressed: _handleSosPressed,
          //   icon: const Icon(Icons.warning),
          //   label: const Text('SOS'),
          // ),
        );
      },
    );
  }
}
