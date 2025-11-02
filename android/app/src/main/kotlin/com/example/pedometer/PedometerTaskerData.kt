package com.example.pedometer

import android.content.Context
import android.content.Intent
import com.joaomgcd.taskerpluginlibrary.config.TaskerPluginConfig
import com.joaomgcd.taskerpluginlibrary.input.TaskerInputRoot
import com.joaomgcd.taskerpluginlibrary.input.TaskerInputField
import com.joaomgcd.taskerpluginlibrary.input.TaskerInput

@TaskerInputRoot
class PedometerTaskerData @JvmOverloads constructor(
    @field:TaskerInputField("steps") var steps: String = "0",
    @field:TaskerInputField("status") var status: String = "unknown"
) : TaskerPluginConfig<PedometerTaskerData> {
    companion object {
        const val KEY_STEPS = "steps"
        const val KEY_STATUS = "status"
    }
    
    override val context: Context get() = throw UnsupportedOperationException("PedometerTaskerData does not have a context")
    
    override fun getIntent(): Intent = throw UnsupportedOperationException("PedometerTaskerData does not have an intent")
    
    override fun setResult(resultCode: Int, data: Intent) {
        // No-op for data class
    }
    
    override fun assignFromInput(input: TaskerInput<PedometerTaskerData>) {
        steps = input.regular.steps
        status = input.regular.status
    }
    
    override val inputForTasker: TaskerInput<PedometerTaskerData> get() = TaskerInput(this)
    
    override fun finish() {
        // No-op for data class
    }
}

