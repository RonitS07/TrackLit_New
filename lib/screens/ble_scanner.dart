// lib/screens/ble_scanner.dart

import 'package:flutter/material.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final flutterReactiveBle = FlutterReactiveBle();

class BleScannerPage extends StatefulWidget {
  const BleScannerPage({super.key});

  @override
  State<BleScannerPage> createState() => _BleScannerPageState();
}

class _BleScannerPageState extends State<BleScannerPage> {
  final List<DiscoveredDevice> _devices = [];
  final TextEditingController _searchController = TextEditingController();
  String _searchText = "";

  final Map<String, String> _allowedDevices = {}; // ⬅️ {mac_id: name}

  @override
  void initState() {
    super.initState();
    _loadAllowedDevices().then((_) {
      _requestPermissionsAndStartScan();
    });

    _searchController.addListener(() {
      setState(() {
        _searchText = _searchController.text.toLowerCase();
      });
    });
  }

  /// Fetch devices: {mac_id: deviceName}
  Future<void> _loadAllowedDevices() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('devices')
          .get();
      for (var doc in snapshot.docs) {
        final mac = doc['mac_id']?.toString().toLowerCase();
        final name = doc['name']?.toString();
        if (mac != null && mac.isNotEmpty && name != null) {
          _allowedDevices[mac] = name;
        }
      }
    } catch (e) {
      print("Error loading devices: $e");
    }
  }

  Future<void> _requestPermissionsAndStartScan() async {
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();

    flutterReactiveBle
        .scanForDevices(withServices: [], scanMode: ScanMode.lowLatency)
        .listen((device) {
          final deviceMac = device.id.toLowerCase();
          if (_allowedDevices.containsKey(deviceMac)) {
            setState(() {
              final index = _devices.indexWhere((d) => d.id == device.id);
              if (index >= 0) {
                _devices[index] = device;
              } else {
                _devices.add(device);
              }
            });
          }
        });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<DiscoveredDevice> get _filteredDevices {
    return _devices.where((d) {
      final id = d.id.toLowerCase();
      final nameFromDb = _allowedDevices[id]?.toLowerCase() ?? "";
      return nameFromDb.contains(_searchText) || id.contains(_searchText);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("BLE Device Scanner"),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search by name or MAC ID",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          Expanded(
            child: _filteredDevices.isEmpty
                ? const Center(child: Text("No devices found."))
                : ListView.builder(
                    itemCount: _filteredDevices.length,
                    itemBuilder: (context, index) {
                      final d = _filteredDevices[index];
                      final name =
                          _allowedDevices[d.id.toLowerCase()] ?? "Unnamed";
                      return ListTile(
                        leading: const Icon(Icons.bluetooth),
                        title: Text(name),
                        subtitle: Text("MAC: ${d.id} | RSSI: ${d.rssi}"),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
