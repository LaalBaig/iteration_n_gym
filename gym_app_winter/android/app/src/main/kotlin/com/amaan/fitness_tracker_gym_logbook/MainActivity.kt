package com.amaan.fitness_tracker_gym_logbook

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gym_app_winter/live_workout")
        LiveWorkoutService.channel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                // No press can be waiting: the notification ends with the engine.
                "ready" -> result.success(emptyList<Any>())
                "update" -> {
                    LiveWorkoutService.show(applicationContext, call.arguments<Map<String, Any?>>()!!)
                    result.success(null)
                }
                "end" -> {
                    LiveWorkoutService.end(applicationContext)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Without the engine nothing would answer the notification's buttons. */
    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        LiveWorkoutService.channel = null
        LiveWorkoutService.end(applicationContext)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /** During a workout, Back (Android 11 and older) must not close the engine. */
    override fun popSystemNavigator(): Boolean {
        if (LiveWorkoutService.isShowing) return moveTaskToBack(true)
        return super.popSystemNavigator()
    }
}
