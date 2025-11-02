package com.example.pedometer

import android.content.Intent
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.pedomation/tasker"
    private var currentSteps: String = "0"
    private var currentStatus: String = "unknown"
    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "updatePedometerData" -> {
                        currentSteps = call.argument<String>("steps") ?: "0"
                        currentStatus = call.argument<String>("status") ?: "unknown"
                        
                        // Save to SharedPreferences for ActionRunner to access
                        val prefs = getSharedPreferences("pedometer_data", MODE_PRIVATE)
                        prefs.edit().apply {
                            putString("steps", currentSteps)
                            putString("status", currentStatus)
                            apply()
                        }
                        
                        // Send event to Tasker
                        sendTaskerEvent(currentSteps, currentStatus)
                        result.success(true)
                    }
                    "triggerWalkingStartedEvent" -> {
                        // Trigger walking started event
                        triggerWalkingStartedEvent()
                        result.success(true)
                    }
                    "triggerWalkingStoppedEvent" -> {
                        // Trigger walking stopped event
                        triggerWalkingStoppedEvent()
                        result.success(true)
                    }
                    "getPedometerData" -> {
                        result.success(mapOf(
                            "steps" to currentSteps,
                            "status" to currentStatus
                        ))
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun sendTaskerEvent(steps: String, status: String) {
        // Trigger Tasker event using the extension function
        triggerPedometerEvent(steps, status)
        Log.d("MainActivity", "Sent Tasker event - Steps: $steps, Status: $status")
    }
}