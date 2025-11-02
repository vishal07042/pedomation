package com.example.pedometer

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import com.joaomgcd.taskerpluginlibrary.action.TaskerPluginRunnerAction
import com.joaomgcd.taskerpluginlibrary.input.TaskerInput
import com.joaomgcd.taskerpluginlibrary.runner.TaskerPluginResult
import com.joaomgcd.taskerpluginlibrary.runner.TaskerPluginResultError
import com.joaomgcd.taskerpluginlibrary.runner.TaskerPluginResultSucess

class PedometerActionRunner : TaskerPluginRunnerAction<PedometerTaskerData, PedometerTaskerData>() {
    companion object {
        private const val TAG = "PedometerActionRunner"
        private const val PREFS_NAME = "pedometer_data"
        private const val KEY_STEPS = "steps"
        private const val KEY_STATUS = "status"
    }
    
    override fun run(context: Context, input: TaskerInput<PedometerTaskerData>): TaskerPluginResult<PedometerTaskerData> {
        return try {
            // Get the latest pedometer data from SharedPreferences (updated by MainActivity)
            val prefs: SharedPreferences = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            
            // Log what we have in SharedPreferences
            Log.d(TAG, "SharedPreferences contains steps: ${prefs.contains(KEY_STEPS)}")
            Log.d(TAG, "SharedPreferences contains status: ${prefs.contains(KEY_STATUS)}")
            
            val steps: String
            val status: String
            
            if (prefs.contains(KEY_STEPS) && prefs.contains(KEY_STATUS)) {
                // Both keys exist, use SharedPreferences values
                steps = prefs.getString(KEY_STEPS, "0") ?: "0"
                status = prefs.getString(KEY_STATUS, "unknown") ?: "unknown"
                Log.d(TAG, "Using SharedPreferences values - Steps: $steps, Status: $status")
            } else {
                // At least one key is missing, try to get values from input
                steps = input.regular.steps
                status = input.regular.status
                Log.d(TAG, "Using input values - Steps: $steps, Status: $status")
            }
            
            // Return the current pedometer data - Tasker will set variables %steps and %status
            val result = PedometerTaskerData(steps = steps, status = status)
            Log.d(TAG, "Returning result - Steps: ${result.steps}, Status: ${result.status}")
            TaskerPluginResultSucess(result) as TaskerPluginResult<PedometerTaskerData>
        } catch (e: Exception) {
            Log.e(TAG, "Error in PedometerActionRunner", e)
            TaskerPluginResultError(e) as TaskerPluginResult<PedometerTaskerData>
        }
    }
}
