import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:TrackLit/screens/onboarding/onboarding_screen.dart';
import 'package:TrackLit/screens/login.dart';
import 'package:TrackLit/screens/home_page.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:geolocator/geolocator.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleStartup());
  }

  Future<void> _handleStartup() async {
    await Future.delayed(const Duration(seconds: 2));
    await _handlePermissionsAndStartService();
    await _navigate();
  }

  Future<void> _handlePermissionsAndStartService() async {
    final androidVersion = await _getAndroidVersion();

    final permissions = [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
      if (Platform.isAndroid && androidVersion >= 29) Permission.locationAlways,
      if (Platform.isAndroid && androidVersion >= 33) Permission.notification,
    ];

    final statuses = await permissions.request();

    for (final entry in statuses.entries) {
      if (!entry.value.isGranted) {
        Fluttertoast.showToast(msg: "❌ Permission denied: ${entry.key}");
      } else {
        print("✅ Permission granted: ${entry.key}");
      }
    }

    final allGranted = statuses.values.every((status) => status.isGranted);
    if (!allGranted) {
      print("⚠️ Some permissions are denied. BLE will not start.");
      return;
    }

    // ✅ Check Bluetooth and GPS
    final servicesEnabled = await _checkBluetoothAndGpsEnabled();
    if (!servicesEnabled) {
      print("⚠️ Bluetooth or GPS is off.");
      return;
    }

    // ✅ Start service
    try {
      const platform = MethodChannel('com.example.tracklit/ble_service');
      final result = await platform.invokeMethod('startBLEService');
      print("✅ BLE Service started: $result");
    } on PlatformException catch (e) {
      print("❌ Failed to start BLE service: '${e.message}'");
    }
  }

  Future<int> _getAndroidVersion() async {
    const platform = MethodChannel('com.example.tracklit/info');
    try {
      final int version = await platform.invokeMethod('getAndroidVersion');
      return version;
    } on PlatformException {
      return 30; // Default to Android 11
    }
  }

  Future<bool> _checkBluetoothAndGpsEnabled() async {
    final ble = FlutterReactiveBle();

    // Check Bluetooth status
    final btStatus = await ble.statusStream.first;
    if (btStatus != BleStatus.ready) {
      Fluttertoast.showToast(msg: "📡 Please turn on Bluetooth");
      return false;
    }

    // Check Location services
    bool isLocationEnabled = await Geolocator.isLocationServiceEnabled();
    if (!isLocationEnabled) {
      Fluttertoast.showToast(msg: "📍 Please enable Location (GPS)");
      await Geolocator.openLocationSettings(); // Opens GPS settings
      return false;
    }

    return true;
  }

  Future<void> _navigate() async {
    final prefs = await SharedPreferences.getInstance();
    final bool onboardingCompleted =
        prefs.getBool('onboarding_completed') ?? false;
    final user = FirebaseAuth.instance.currentUser;

    if (!onboardingCompleted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
    } else if (user == null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(child: CircularProgressIndicator(color: Colors.black)),
    );
  }
}
