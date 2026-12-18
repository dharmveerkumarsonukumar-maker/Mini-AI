import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:battery_plus/battery_plus.dart';
import 'bubble.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MiniAIApp());
}

@pragma("vm:entry-point")
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: FloatingBubbleWidget()));
}

class MiniAIApp extends StatelessWidget {
  const MiniAIApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF040B16)),
      home: const JarvisDashboardScreen(),
    );
  }
}

class JarvisDashboardScreen extends StatefulWidget {
  const JarvisDashboardScreen({super.key});
  @override
  State<JarvisDashboardScreen> createState() => _JarvisDashboardScreenState();
}

class _JarvisDashboardScreenState extends State<JarvisDashboardScreen> with SingleTickerProviderStateMixin {
  late AnimationController _rotCtrl;
  int batteryLevel = 100;
  final Battery _battery = Battery();
  final FlutterTts _tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _rotCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _battery.batteryLevel.then((lvl) => setState(() => batteryLevel = lvl));
    _tts.setLanguage("hi-IN").then((_) => _tts.speak("नमस्ते भाई! मैं मिनी हूँ। नीचे दिए गए बटन से परमिशन दें और फिर बीच वाले रिएक्टर पर क्लिक करके मुझे स्क्रीन के कोने में चालू करें।"));
  }

  Future<void> _requestAllPermissions() async {
    await [Permission.microphone, Permission.phone, Permission.camera, Permission.notification, Permission.contacts].request();
    bool? overlayGranted = await FlutterOverlayWindow.isPermissionGranted();
    if (overlayGranted != true) await FlutterOverlayWindow.requestPermission();
    _tts.speak("सभी मुख्य परमिशन चेक हो गई हैं भाई!");
  }

  Future<void> _launchFloatingMini() async {
    bool? granted = await FlutterOverlayWindow.isPermissionGranted();
    if (granted != true) {
      await FlutterOverlayWindow.requestPermission();
      return;
    }
    await FlutterOverlayWindow.showOverlay(
      enableDrag: true,
      overlayTitle: "Mini AI",
      overlayContent: "Mini Online",
      flag: OverlayFlag.defaultFlag,
      visibility: NotificationVisibility.visibilityPublic,
      positionGravity: PositionGravity.right,
      width: 75,
      height: 75,
    );
    _tts.speak("मिनी अब आपकी स्क्रीन के कोने में ऑनलाइन है भाई! आप ऐप बंद कर सकते हैं।");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("MINI AI • ONLINE", style: TextStyle(color: Colors.cyanAccent, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(border: Border.all(color: Colors.cyanAccent), borderRadius: BorderRadius.circular(12)),
                    child: Text("🔋 $batteryLevel%", style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            ),
            GestureDetector(
              onTap: _launchFloatingMini,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  RotationTransition(
                    turns: _rotCtrl,
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.cyanAccent.withOpacity(0.5), width: 4),
                        boxShadow: [BoxShadow(color: Colors.cyanAccent.withOpacity(0.25), blurRadius: 30, spreadRadius: 5)],
                      ),
                      child: CustomPaint(painter: ArcReactorPainter()),
                    ),
                  ),
                  const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.power_settings_new, color: Colors.cyanAccent, size: 42),
                      SizedBox(height: 6),
                      Text("ACTIVATE\nMINI BUBBLE", textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  )
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent.withOpacity(0.15), foregroundColor: Colors.cyanAccent, side: const BorderSide(color: Colors.cyanAccent), minimumSize: const Size(double.infinity, 50)),
                    onPressed: _requestAllPermissions,
                    icon: const Icon(Icons.security),
                    label: const Text("1. ALLOW ALL PERMISSIONS (Call, Mic, Overlay)"),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent, foregroundColor: Colors.black, minimumSize: const Size(double.infinity, 50)),
                    onPressed: _launchFloatingMini,
                    icon: const Icon(Icons.headphones),
                    label: const Text("2. START MINI IN CORNER (होमस्क्रीन पर लाएं)", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

class ArcReactorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.cyanAccent..strokeWidth = 3..style = PaintingStyle.stroke;
    final center = Offset(size.width / 2, size.height / 2);
    for (int i = 0; i < 12; i++) {
      double angle = (i * 30) * pi / 180;
      canvas.drawLine(Offset(center.dx + 85 * cos(angle), center.dy + 85 * sin(angle)), Offset(center.dx + 110 * cos(angle), center.dy + 110 * sin(angle)), paint);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
