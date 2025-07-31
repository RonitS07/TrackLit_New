package com.example.tracklit

import android.app.*
import android.bluetooth.le.*
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.Intent
import android.location.Location
import android.os.*
import android.util.Log
import com.google.firebase.FirebaseApp
import com.google.firebase.firestore.FirebaseFirestore
import com.google.android.gms.location.LocationServices
import androidx.core.app.NotificationCompat
import java.util.*

class BLEForegroundService : Service() {

    private val TAG = "BLEForegroundService"
    private lateinit var bluetoothLeScanner: BluetoothLeScanner
    private lateinit var firestore: FirebaseFirestore
    private val devicesSeen = mutableSetOf<String>()

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "Service onCreate called")

        Log.d(TAG, "Initializing Firebase and Bluetooth")
        FirebaseApp.initializeApp(this)
        firestore = FirebaseFirestore.getInstance()

        val bluetoothManager = getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
        val bluetoothAdapter = bluetoothManager.adapter
        if (bluetoothAdapter == null || !bluetoothAdapter.isEnabled) {
            Log.e(TAG, "Bluetooth is not supported or not enabled")
            stopSelf()
            return
        }

        bluetoothLeScanner = bluetoothAdapter.bluetoothLeScanner
        if (bluetoothLeScanner == null) {
            Log.e(TAG, "Failed to get BluetoothLeScanner instance")
            stopSelf()
            return
        }

        startForegroundWithNotification()
        startScanning()
    }

    private fun startForegroundWithNotification() {
        Log.d(TAG, "Creating notification channel and starting foreground")

        val channelId = "BLE_TRACKING"
        val channelName = "BLE Background Scan"
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val channel = NotificationChannel(channelId, channelName, NotificationManager.IMPORTANCE_LOW)
        notificationManager.createNotificationChannel(channel)

        val notification = NotificationCompat.Builder(this, channelId)
            .setContentTitle("Tracking nearby Tracklit Devices")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()

        startForeground(1, notification)
        Log.d(TAG, "Foreground service with notification started")
    }

    private fun startScanning() {
        Log.d(TAG, "Setting up BLE scanning")

        val scanFilter = ScanFilter.Builder().build()
        val scanSettings = ScanSettings.Builder()
            .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
            .build()

        val handler = Handler(Looper.getMainLooper())

        val scanRunnable = object : Runnable {
            override fun run() {
                try {
                    Log.d(TAG, "Starting BLE scan cycle")
                    devicesSeen.clear()
                    bluetoothLeScanner.startScan(listOf(scanFilter), scanSettings, scanCallback)
                    Log.d(TAG, "BLE scan started")

                    handler.postDelayed({
                        bluetoothLeScanner.stopScan(scanCallback)
                        Log.d(TAG, "BLE scan stopped")
                    }, 5000)

                    handler.postDelayed(this, 30000)
                } catch (e: Exception) {
                    Log.e(TAG, "Exception during BLE scanning: ${e.message}", e)
                }
            }
        }

        handler.post(scanRunnable)
        Log.d(TAG, "BLE scan cycle runnable posted to handler")
    }

    private val scanCallback = object : ScanCallback() {
        override fun onScanResult(callbackType: Int, result: ScanResult?) {
            result?.let {
                val mac = it.device.address
                val rssi = it.rssi

                Log.d(TAG, "Scan result received - MAC: $mac, RSSI: $rssi")

                if (!devicesSeen.contains(mac)) {
                    devicesSeen.add(mac)
                    Log.d(TAG, "New device detected, logging to Firestore")
                    logToFirestore(mac, rssi)
                } else {
                    Log.d(TAG, "Duplicate device in current scan cycle: $mac")
                }
            }
        }

        override fun onScanFailed(errorCode: Int) {
            Log.e(TAG, "BLE Scan failed with error code: $errorCode")
        }
    }

    private fun logToFirestore(mac: String, rssi: Int) {
        Log.d(TAG, "Checking if device $mac exists in devices collection before logging")

        // First check if the device exists in the devices collection
        firestore.collection("devices")
            .whereEqualTo("mac_id", mac)
            .get()
            .addOnSuccessListener { documents ->
                Log.d(TAG,"Received Documents : $documents")
                if (!documents.isEmpty) {
                    Log.d(TAG, "Device $mac found in devices collection, proceeding to log")
                    
                    // Device exists, now get location and log to device_logs
                    val fusedLocation = LocationServices.getFusedLocationProviderClient(this)
                    fusedLocation.lastLocation
                        .addOnSuccessListener { location: Location? ->
                            val log = hashMapOf(
                                "mac_id" to mac,
                                "rssi" to rssi,
                                "timestamp" to Date(),
                                "latitude" to location?.latitude,
                                "longitude" to location?.longitude
                            )

                            Log.d(TAG, "Firestore log object created: $log")

                            firestore.collection("device_logs")
                                .add(log)
                                .addOnSuccessListener {
                                    Log.d(TAG, "Logged $mac to device_logs collection successfully")
                                }
                                .addOnFailureListener {
                                    Log.e(TAG, "Failed logging $mac to device_logs collection", it)
                                }
                        }
                        .addOnFailureListener {
                            Log.e(TAG, "Failed to get location for $mac", it)
                        }
                } else {
                    Log.d(TAG, "Device $mac not found in devices collection, skipping log")
                }
            }
            .addOnFailureListener { exception ->
                Log.e(TAG, "Failed to check device $mac in devices collection", exception)
            }
    }

    override fun onBind(intent: Intent?): IBinder? {
        Log.d(TAG, "Service onBind called - not supported")
        return null
    }
}
