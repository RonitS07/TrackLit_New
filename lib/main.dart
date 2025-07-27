import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'firebase_options.dart';
import 'package:TrackLit/routes/app_routes.dart';
import 'package:TrackLit/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final flutterReactiveBle = FlutterReactiveBle();
  runApp(MyApp(ble: flutterReactiveBle));
}

class MyApp extends StatelessWidget {
  final FlutterReactiveBle ble;
  const MyApp({super.key, required this.ble});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TrackLit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: const SplashScreen(),
      routes: AppRoutes.routes,
    );
  }
}
