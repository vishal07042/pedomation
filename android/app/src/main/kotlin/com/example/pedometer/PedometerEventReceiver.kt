package com.example.pedometer

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class PedometerEventReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "PedometerEventReceiver"
    }

    override fun onReceive(context: Context, intent: Intent) {
        Log.d(TAG, "Received event: ${intent.action}")
        
        val status = intent.getStringExtra("status") ?: "unknown"
        val steps = intent.getStringExtra("steps") ?: "0"
        
        // Trigger Tasker event using the extension function
        context.triggerPedometerEvent(steps, status)
        
        Log.d(TAG, "Sent event to Tasker - Status: $status, Steps: $steps")
    }
}

