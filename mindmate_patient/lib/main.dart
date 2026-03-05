import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:mindmate_patient/splash_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mindmate_patient/background_service.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';

// Background message handler for FCM
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();

  // Speak the notification in background
  final FlutterTts tts = FlutterTts();
  await tts.setSharedInstance(true);
  String text = message.notification?.body ?? "New Notification";
  await tts.speak(text);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://disbpshtlcxhvzozplpb.supabase.co',
    anonKey: 'sb_publishable_EDMIfGN40YB3NVojTYxBhQ_2n6QrHC1',
  );

  // Request All Permissions
  await [
    Permission.location,
    Permission.locationAlways,
    Permission.notification,
    Permission.sms,
    Permission.microphone,
    Permission.camera,
  ].request();

  await initializeService();
  runApp(const MainApp());
}

final supabase = Supabase.instance.client;

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SplashScreen(),
    );
  }
}
