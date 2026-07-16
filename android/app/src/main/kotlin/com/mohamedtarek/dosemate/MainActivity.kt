package com.mohamedtarek.dosemate

import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.pm.PackageManager
import androidx.core.content.ContextCompat
import androidx.core.app.ActivityCompat



class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.dose_mate/alarm"
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var alarmTriggeredPending = false
    private var snoozedMedIdPending: String? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as android.app.KeyguardManager
            keyguardManager.requestDismissKeyguard(this, null)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                android.view.WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                android.view.WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
                android.view.WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
            )
        }

        if (intent.getBooleanExtra("alarm_triggered", false)) {
            alarmTriggeredPending = true
            snoozedMedIdPending = intent.getStringExtra("snoozed_medication_id")
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // handle alarm trigger from service when app was killed
        if (intent.getBooleanExtra("alarm_triggered", false) || alarmTriggeredPending) {
            alarmTriggeredPending = false
            val snoozedMedId = intent.getStringExtra("snoozed_medication_id") ?: snoozedMedIdPending
            snoozedMedIdPending = null
            intent.removeExtra("alarm_triggered")
            intent.removeExtra("snoozed_medication_id")
            notifyFlutterAlarmTriggered(snoozedMedId)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vibratorManager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vibrator = vibratorManager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "playAlarm" -> {
                    try {
                        startAlarm()
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ALARM_ERROR", e.message, null)
                    }
                }
                "stopAlarm" -> {
                    stopAlarm()
                    result.success(true)
                }
                "startService" -> {
                    startAlarmService()
                    result.success(true)
                }
                "stopService" -> {
                    stopAlarmService()
                    result.success(true)
                }
                "updateNextAlarmTime" -> {
                    val rawArgs = call.arguments
                    val timeMillis = when (rawArgs) {
                        is Number -> rawArgs.toLong()
                        is String -> rawArgs.toLongOrNull() ?: -1L
                        else -> -1L
                    }
                    updateNextAlarmTime(timeMillis)
                    result.success(true)
                }
                "silenceAlarm" -> {
                    silenceAlarm()
                    result.success(true)
                }
                "openBatterySettings" -> {
                    openBatterySettings()
                    result.success(true)
                }
                "openAutostartSettings" -> {
                    openAutostartSettings()
                    result.success(true)
                }
                "requestExactAlarm" -> {
                    requestExactAlarmPermission()
                    result.success(true)
                }
                "requestFullScreenIntent" -> {
                    requestFullScreenIntentPermission()
                    result.success(true)
                }
                "requestOverlayPermission" -> {
                    requestOverlayPermission()
                    result.success(true)
                }
                "hasOverlayPermission" -> {
                    val hasPermission = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        Settings.canDrawOverlays(this)
                    } else {
                        true
                    }
                    result.success(hasPermission)
                }
                "snoozeAlarm" -> {
                    val medId = call.argument<String>("medication_id")

                    val snoozeIntent = Intent(this, AlarmForegroundService::class.java).apply {
                        action = AlarmForegroundService.ACTION_SNOOZE
                        putExtra("medication_id", medId)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(snoozeIntent)
                    } else {
                        startService(snoozeIntent)
                    }
                    android.util.Log.d("DoseMateAlarm", "snoozeAlarm invoked from Flutter with medId=$medId")
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.getBooleanExtra("alarm_triggered", false)) {
            val snoozedMedId = intent.getStringExtra("snoozed_medication_id")
            intent.removeExtra("alarm_triggered")
            intent.removeExtra("snoozed_medication_id")
            notifyFlutterAlarmTriggered(snoozedMedId)
        }
    }

    private fun notifyFlutterAlarmTriggered(snoozedMedId: String?) {
        val engine = flutterEngine ?: return

        android.os.Handler(android.os.Looper.getMainLooper()).post {
            try {
                MethodChannel(engine.dartExecutor.binaryMessenger, "com.dose_mate/alarm")
                    .invokeMethod("onAlarmTriggered", snoozedMedId)
                android.util.Log.d("DoseMateAlarm", "notifyFlutterAlarmTriggered: sent successfully with medId=$snoozedMedId")
            } catch (e: Exception) {
                android.util.Log.e("DoseMateAlarm", "notifyFlutterAlarmTriggered: error", e)
            }
        }
    }

    private fun startAlarmService() {
        val intent = Intent(this, AlarmForegroundService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun stopAlarmService() {
        val intent = Intent(this, AlarmForegroundService::class.java).apply {
            action = AlarmForegroundService.ACTION_STOP
        }
        startService(intent)
    }

    private fun updateNextAlarmTime(timeMillis: Long) {
        val intent = Intent(this, AlarmForegroundService::class.java).apply {
            action = AlarmForegroundService.ACTION_UPDATE
            putExtra(AlarmForegroundService.EXTRA_TIME, timeMillis)
        }
        startService(intent)
    }

    private fun silenceAlarm() {
        val intent = Intent(this, AlarmForegroundService::class.java).apply {
            action = AlarmForegroundService.ACTION_SILENCE
        }
        startService(intent)
    }

    private fun openBatterySettings() {
        // Android native battery optimization settings
        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
            data = Uri.parse("package:$packageName")
        }
        startActivity(intent)
    }

    private fun openAutostartSettings() {
        try {
            // Xiaomi / MIUI
            val intent = Intent("miui.intent.action.OP_AUTO_START").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                `package` = "com.miui.securitycenter"
                putExtra("op_index", 0)
            }
            startActivity(intent)
        } catch (_: Exception) {
            try {
                // Huawei / EMUI
                val intent = Intent().apply {
                    action = Settings.ACTION_APPLICATION_DETAILS_SETTINGS
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } catch (_: Exception) {
                try {
                    // General fallback: app info page
                    val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.parse("package:$packageName")
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                } catch (_: Exception) {}
            }
        }
    }

    private fun requestExactAlarmPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                    data = Uri.parse("package:$packageName")
                }
                startActivity(intent)
            } catch (_: Exception) {}
        }
    }

    private fun requestFullScreenIntentPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) { // Android 14 (API 34)
            try {
                val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager
                if (!notificationManager.canUseFullScreenIntent()) {
                    val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                        data = android.net.Uri.parse("package:$packageName")
                    }
                    startActivity(intent)
                }
            } catch (e: Exception) {
                android.util.Log.w("DoseMateAlarm", "requestFullScreenIntentPermission failed: $e")
            }
        }
    }

    private fun requestOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
            try {
                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    android.net.Uri.parse("package:$packageName")
                )
                startActivity(intent)
            } catch (e: Exception) {
                android.util.Log.w("DoseMateAlarm", "requestOverlayPermission failed: $e")
            }
        }
    }



    private fun startAlarm() {

        startAlarmService()
    }

    private fun stopAlarm() {

        stopAlarmService()
    }
}
