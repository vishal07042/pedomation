package com.example.pedometer

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Bundle
import com.joaomgcd.taskerpluginlibrary.config.TaskerPluginConfig
import com.joaomgcd.taskerpluginlibrary.config.TaskerPluginConfigHelper
import com.joaomgcd.taskerpluginlibrary.config.TaskerPluginConfigNoInput
import com.joaomgcd.taskerpluginlibrary.input.TaskerInput

class PedometerActionHelper(config: TaskerPluginConfig<PedometerTaskerData>) : TaskerPluginConfigHelper<PedometerTaskerData, PedometerTaskerData, PedometerActionRunner>(config) {
    override val runnerClass: Class<PedometerActionRunner> get() = PedometerActionRunner::class.java
    override val inputClass: Class<PedometerTaskerData> get() = PedometerTaskerData::class.java
    override val outputClass: Class<PedometerTaskerData> get() = PedometerTaskerData::class.java
    override fun addToStringBlurb(input: TaskerInput<PedometerTaskerData>, blurbBuilder: StringBuilder) {
        blurbBuilder.append("Get Pedometer Data")
    }
}

class PedometerEditActivity : Activity(), TaskerPluginConfigNoInput {
    override val context get() = applicationContext
    private val taskerHelper by lazy { 
        // Create a wrapper config that implements TaskerPluginConfig
        val config = object : TaskerPluginConfig<PedometerTaskerData> {
            override val context: Context get() = this@PedometerEditActivity.context
            override fun getIntent(): Intent = this@PedometerEditActivity.intent ?: Intent()
            override fun setResult(resultCode: Int, data: Intent) {
                this@PedometerEditActivity.setResult(resultCode, data)
            }
            override fun assignFromInput(input: com.joaomgcd.taskerpluginlibrary.input.TaskerInput<PedometerTaskerData>) {
                // No-op for no-input config
            }
            override val inputForTasker: com.joaomgcd.taskerpluginlibrary.input.TaskerInput<PedometerTaskerData> get() = 
                com.joaomgcd.taskerpluginlibrary.input.TaskerInput(PedometerTaskerData())
            override fun finish() {
                this@PedometerEditActivity.finish()
            }
        }
        PedometerActionHelper(config)
    }
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        taskerHelper.finishForTasker()
    }
}

