package com.example.tracklit

import android.content.Intent
import android.os.Build
import androidx.core.content.ContextCompat
import android.bluetooth.BluetoothAdapter
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val BLE_CHANNEL = "com.example.tracklit/ble_service"
    private val INFO_CHANNEL = "com.example.tracklit/info"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BLE_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "requestEnableBluetooth") {
                val enableBtIntent = Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE)
                startActivity(enableBtIntent)
                result.success("Prompted for Bluetooth")
            }
            when (call.method) {
                "startBLEService" -> {
                val intent = Intent(this, BLEForegroundService::class.java)
                ContextCompat.startForegroundService(this, intent)
                result.success("BLE Service started")
            }
            else -> result.notImplemented()
        }
            when (call.method) {
                "stopBLEService" -> {
                val intent = Intent(this, BLEForegroundService::class.java)
                stopService(intent)
                result.success("BLE Service stopped!")
            }
            else -> result.notImplemented()
    }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, INFO_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getAndroidVersion") {
                result.success(Build.VERSION.SDK_INT)
            } else {
                result.notImplemented()
            }
        }
    }
}
