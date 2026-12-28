package com.amaan.fitness_tracker_gym_logbook

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.MethodChannel

/**
 * Android half of `LiveWorkout` (lib/services/live_workout.dart): the ongoing
 * workout notification. A foreground service, because Android otherwise
 * freezes the app in the background and with it the timers and the buttons.
 */
class LiveWorkoutService : Service() {
    companion object {
        private const val CHANNEL_ID = "live_workout"
        private const val NOTIFICATION_ID = 100
        private const val EXTRA_ACTION = "action"
        private const val EXTRA_EXERCISE = "exercise"
        private const val EXTRA_INDEX = "index"
        private val LABELS = mapOf("done" to "Done", "start" to "Start", "stop" to "Stop", "skip" to "Skip")

        var channel: MethodChannel? = null
        private var content: Map<String, Any?>? = null
        private var instance: LiveWorkoutService? = null

        val isShowing get() = instance != null

        fun show(context: Context, content: Map<String, Any?>) {
            this.content = content
            instance?.let { return it.draw() }
            try {
                val intent = Intent(context, LiveWorkoutService::class.java)
                if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent) else context.startService(intent)
            } catch (e: IllegalStateException) {
                // Not allowed from the background; the next change tries again.
                Log.w("LiveWorkout", "Starting the workout notification failed", e)
            }
        }

        fun end(context: Context) {
            content = null
            // A service that is still starting stops itself in onStartCommand:
            // stopping it before startForeground() would crash the app.
            if (instance != null) context.stopService(Intent(context, LiveWorkoutService::class.java))
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private val redraw = Runnable { draw() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(CHANNEL_ID, "Workout in progress", NotificationManager.IMPORTANCE_LOW)
            channel.description = "Shows the current set while a workout is running"
            channel.setShowBadge(false)
            channel.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.getStringExtra(EXTRA_ACTION)
        if (action != null && instance != null) {
            channel?.invokeMethod(
                "action",
                mapOf(
                    "action" to action,
                    "exercise" to intent.getStringExtra(EXTRA_EXERCISE),
                    "index" to intent.getIntExtra(EXTRA_INDEX, -1),
                ),
            )
            return START_NOT_STICKY
        }
        val notification = build(content ?: emptyMap())
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        if (content == null) {
            stopSelf()
        } else {
            instance = this
            draw()
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(redraw)
        instance = null
        super.onDestroy()
    }

    private fun draw() {
        val content = content ?: return
        getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, build(content))
        // Android draws the clock by itself, but not the bar.
        handler.removeCallbacks(redraw)
        val end = content.long("timerEndMs")
        if (end != null && System.currentTimeMillis() < end) handler.postDelayed(redraw, 1000)
    }

    private fun Map<String, Any?>.long(key: String) = (this[key] as? Number)?.toLong()

    private fun build(content: Map<String, Any?>): Notification {
        val now = System.currentTimeMillis()
        val timer = content["timer"]
        val start = content.long("timerStartMs")
        val end = content.long("timerEndMs")
        val detail = content["detail"] as? String ?: ""
        val isRest = timer == "rest"

        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CHANNEL_ID) else Notification.Builder(this)
        builder
            .setSmallIcon(R.drawable.ic_stat_workout)
            .setColor(0xFF4C3BC9.toInt())
            .setContentTitle(content["title"] as? String ?: "Workout")
            .setContentText(if (isRest) "Rest · next: $detail" else detail)
            .setContentIntent(openApp())
            .setCategory(Notification.CATEGORY_WORKOUT)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(true)
            .setUsesChronometer(true)
        if (Build.VERSION.SDK_INT >= 31) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }

        if (end != null) {
            builder.setWhen(end).setChronometerCountDown(true)
            if (start != null && end > start) {
                val total = (end - start).toInt()
                val elapsed = (now - start).coerceIn(0, end - start).toInt()
                // A set fills up to its target, a rest runs out.
                builder.setProgress(total, if (isRest) total - elapsed else elapsed, false)
            }
        } else {
            builder.setWhen(start ?: content.long("workoutStartMs") ?: now)
        }

        for (action in (content["actions"] as? List<*>).orEmpty()) {
            val label = LABELS[action] ?: continue
            val intent = Intent(this, LiveWorkoutService::class.java)
                .putExtra(EXTRA_ACTION, action as String)
                .putExtra(EXTRA_EXERCISE, content["exercise"] as? String)
                .putExtra(EXTRA_INDEX, (content["index"] as? Number)?.toInt() ?: -1)
            val pending = PendingIntent.getService(
                this,
                LABELS.keys.indexOf(action) + 1,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            builder.addAction(Notification.Action.Builder(null, label, pending).build())
        }
        return builder.build()
    }

    private fun openApp(): PendingIntent = PendingIntent.getActivity(
        this,
        0,
        Intent(this, MainActivity::class.java)
            .setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}
