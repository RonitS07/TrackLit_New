import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:geolocator/geolocator.dart';

@pragma('vm:entry-point')
Future<void> scanAndLogBLE() async {
  try {
    print('[BLE] Task triggered at ${DateTime.now()}');
    await Firebase.initializeApp();

    final ble = FlutterReactiveBle();
    final List<DiscoveredDevice> discoveredDevices = [];

    final scanStream = ble.scanForDevices(
      withServices: [],
      scanMode: ScanMode.lowLatency,
    );

    final subscription = scanStream.listen((device) {
      if (!discoveredDevices.any((d) => d.id == device.id)) {
        discoveredDevices.add(device);
      }
    });

    await Future.delayed(const Duration(seconds: 5));
    await subscription.cancel();

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }

    final uid = auth.currentUser?.uid ?? 'anonymous';
    final firestore = FirebaseFirestore.instance;

    for (final device in discoveredDevices) {
      await firestore.collection('device_logs').add({
        'mac_id': device.id,
        'device_name': device.name,
        'rssi': device.rssi,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'user_id': uid,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    print('[BLE] Logged ${discoveredDevices.length} devices.');
  } catch (e) {
    print('[BLE] Error in scanAndLogBLE: $e');
  }
}
