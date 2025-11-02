package com.example.pedometer

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Bundle
import com.joaomgcd.taskerpluginlibrary.config.TaskerPluginConfig
import com.joaomgcd.taskerpluginlibrary.config.TaskerPluginConfigHelperEventNoOutputOrInputOrUpdate
import com.joaomgcd.taskerpluginlibrary.config.TaskerPluginConfigNoInput
import com.joaomgcd.taskerpluginlibrary.extensions.requestQuery

class PedometerEventHelper(config: TaskerPluginConfig<Unit>) : TaskerPluginConfigHelperEventNoOutputOrInputOrUpdate(config) {
    // No need to override runnerClass - the base class handles it for no-input/no-output events
}

class ActivityConfigPedometerEvent : Activity(), TaskerPluginConfigNoInput {
    override val context get() = applicationContext
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Create a wrapper config that implements TaskerPluginConfig<Unit> for no-input events
        val config = object : TaskerPluginConfig<Unit> {
            override val context: Context get() = this@ActivityConfigPedometerEvent.context
            override fun getIntent(): Intent = this@ActivityConfigPedometerEvent.intent ?: Intent()
            override fun setResult(resultCode: Int, data: Intent) {
                this@ActivityConfigPedometerEvent.setResult(resultCode, data)
            }
            override fun assignFromInput(input: com.joaomgcd.taskerpluginlibrary.input.TaskerInput<Unit>) {
                // No-op for no-input config
            }
            override val inputForTasker: com.joaomgcd.taskerpluginlibrary.input.TaskerInput<Unit> get() = 
                com.joaomgcd.taskerpluginlibrary.input.TaskerInput(Unit)
            override fun finish() {
                this@ActivityConfigPedometerEvent.finish()
            }
        }
        PedometerEventHelper(config).finishForTasker()
    }
}

// Extension function to trigger the event from anywhere
// Note: For no-output events, we trigger with Unit
fun Context.triggerPedometerEvent(steps: String, status: String) {
    // For events that need to send data, we'll use broadcasts or SharedPreferences
    // Since this is a no-output event, we'll save data and trigger the event
    val prefs = getSharedPreferences("pedometer_data", Context.MODE_PRIVATE)
    prefs.edit().apply {
        putString("steps", steps)
        putString("status", status)
        apply()
    }
    
    // Trigger the event using the library's requestQuery extension (with Unit for no-input)
    ActivityConfigPedometerEvent::class.java.requestQuery(this, Unit)
}

