package com.mohamedtarek.dosemate

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import java.util.concurrent.atomic.AtomicLong

private const val PREFS_NAME = "dose_mate_alarm_prefs"
private const val KEY_NEXT_ALARM = "next_alarm_time"
private const val KEY_SNOOZED_MED = "snoozed_medication_id"


class AlarmForegroundService : Service() {
    companion object {
        private const val SERVICE_NOTIFICATION_ID = 9001
        private const val ALARM_NOTIFICATION_ID = 9002
        private const val SERVICE_CHANNEL = "alarm_service_channel"
        private const val ALARM_CHANNEL = "alarm_alert_channel"
        const val ACTION_UPDATE = "UPDATE_NEXT_ALARM"
        const val ACTION_STOP = "STOP"
        const val ACTION_SILENCE = "SILENCE_ALARM"
        const val ACTION_TRIGGER = "TRIGGER_ALARM"
        const val ACTION_SNOOZE = "SNOOZE_ALARM"
        const val EXTRA_TIME = "next_alarm_time"
        const val SNOOZE_MINUTES = 10L
    }

    private var nextAlarmTime = AtomicLong(-1L)
    private lateinit var notificationManager: NotificationManager
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var isAlarmPlaying = AtomicLong(0L)
    private var wakeLock: android.os.PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vibrator = vm.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }

        notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        createNotificationChannels()
        startForeground(SERVICE_NOTIFICATION_ID, buildServiceNotification())


        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val savedTime = prefs.getLong(KEY_NEXT_ALARM, -1L)
        if (savedTime > System.currentTimeMillis()) {
            nextAlarmTime.set(savedTime)
            scheduleNativeAlarm(savedTime)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_UPDATE -> {
                val time = intent.getLongExtra(EXTRA_TIME, -1L)
                nextAlarmTime.set(time)

                getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .edit().putLong(KEY_NEXT_ALARM, time).apply()

                if (time > System.currentTimeMillis()) {
                    scheduleNativeAlarm(time)
                } else {
                    cancelNativeAlarm()
                    android.util.Log.d("DoseMateAlarm", "ACTION_UPDATE: time=$time -> cancelled native alarm (no active meds)")
                }
            }
            ACTION_TRIGGER -> {
                val now = System.currentTimeMillis()
                isAlarmPlaying.set(now)


                try {
                    val pm = getSystemService(Context.POWER_SERVICE) as android.os.PowerManager
                    wakeLock = pm.newWakeLock(
                        android.os.PowerManager.SCREEN_BRIGHT_WAKE_LOCK or android.os.PowerManager.ACQUIRE_CAUSES_WAKEUP or android.os.PowerManager.ON_AFTER_RELEASE,
                        "DoseMate::AlarmWakeLock"
                    )
                    wakeLock?.acquire(10 * 60 * 1000L)
                } catch (e: Exception) {
                    android.util.Log.e("DoseMateAlarm", "WakeLock acquire failed", e)
                }


                try {

                    val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    val snoozedMedId = prefs.getString(KEY_SNOOZED_MED, null)
                    prefs.edit().remove(KEY_SNOOZED_MED).apply()

                    val activityIntent = Intent(this, MainActivity::class.java).apply {
                        addFlags(
                            Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP
                        )
                        putExtra("alarm_triggered", true)
                        if (!snoozedMedId.isNullOrEmpty()) {
                            putExtra("snoozed_medication_id", snoozedMedId)
                        }
                    }
                    startActivity(activityIntent)
                    android.util.Log.d("DoseMateAlarm", "MainActivity started successfully from Foreground Service")
                } catch (e: Exception) {
                    android.util.Log.e("DoseMateAlarm", "Failed to start MainActivity directly from service", e)
                }

                triggerAlarm()
            }
            ACTION_SILENCE -> {
                stopAlarmSound()
            }
            ACTION_SNOOZE -> {

                stopAlarmSound()

                val snoozedMedId = intent?.getStringExtra("medication_id")
                if (!snoozedMedId.isNullOrEmpty()) {
                    getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        .edit().putString(KEY_SNOOZED_MED, snoozedMedId).apply()
                }

                val snoozeTime = System.currentTimeMillis() + SNOOZE_MINUTES * 60 * 1000L
                nextAlarmTime.set(snoozeTime)
                getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .edit().putLong(KEY_NEXT_ALARM, snoozeTime).apply()
                scheduleNativeAlarm(snoozeTime)
                android.util.Log.d("DoseMateAlarm", "Snoozed for $SNOOZE_MINUTES min -> new time: $snoozeTime medId=$snoozedMedId")
            }
            ACTION_STOP -> {
                stopAlarmSound()
                cancelNativeAlarm()

                getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .edit().remove(KEY_NEXT_ALARM).apply()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
        }
        return START_STICKY
    }

    private fun scheduleNativeAlarm(timeMillis: Long) {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as android.app.AlarmManager
        val intent = Intent(this, AlarmReceiver::class.java)
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            888,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val showAppIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val showAppPendingIntent = PendingIntent.getActivity(
            this,
            889,
            showAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                val info = android.app.AlarmManager.AlarmClockInfo(
                    timeMillis,
                    showAppPendingIntent
                )
                alarmManager.setAlarmClock(info, pendingIntent)
                android.util.Log.d("DoseMateAlarm", "Scheduled native alarm using setAlarmClock at $timeMillis")
            } else {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(
                        android.app.AlarmManager.RTC_WAKEUP,
                        timeMillis,
                        pendingIntent
                    )
                } else {
                    alarmManager.setExact(
                        android.app.AlarmManager.RTC_WAKEUP,
                        timeMillis,
                        pendingIntent
                    )
                }
                android.util.Log.d("DoseMateAlarm", "Scheduled native alarm using setExact at $timeMillis")
            }
        } catch (e: Exception) {
            android.util.Log.e("DoseMateAlarm", "Failed to schedule native alarm", e)
        }
    }

    private fun cancelNativeAlarm() {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as android.app.AlarmManager
        val intent = Intent(this, AlarmReceiver::class.java)
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            888,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pendingIntent)
    }

    override fun onBind(intent: Intent?): IBinder? = null


    @Synchronized
    private fun triggerAlarm() {

        playAlarmSound()


        val mainActivityIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("alarm_triggered", true)
        }
        val fullScreenPendingIntent = PendingIntent.getActivity(
            this, 9001, mainActivityIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )


        val silenceIntent = Intent(this, AlarmForegroundService::class.java).apply {
            action = ACTION_SILENCE
        }
        val silencePendingIntent = PendingIntent.getService(
            this, 9002, silenceIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )


        val notification = NotificationCompat.Builder(this, ALARM_CHANNEL)
            .setContentTitle("DoseMate - موعد الدواء")
            .setContentText("🔔 حان موعد جرعتك! اضغط لعرض التفاصيل")
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(false)
            .setOngoing(true)
            .setTimeoutAfter(60_000)
            .setContentIntent(fullScreenPendingIntent)
            .addAction(android.R.drawable.ic_media_pause, "إيقاف المنبه", silencePendingIntent)
            .build()


        notification.flags = notification.flags or
                android.app.Notification.FLAG_INSISTENT or
                android.app.Notification.FLAG_NO_CLEAR

        notificationManager.notify(ALARM_NOTIFICATION_ID, notification)
        android.util.Log.d("DoseMateAlarm", "Full-screen MainActivity notification fired")
    }

    private var isSoundCurrentlyPlaying = false

    private fun playAlarmSound() {
        if (isSoundCurrentlyPlaying) {
            android.util.Log.d("DoseMateAlarm", "Alarm sound is already playing, skipping duplicate play")
            return
        }
        stopAlarmSound()
        try {
            isSoundCurrentlyPlaying = true
            val alert: Uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            mediaPlayer = MediaPlayer().apply {
                setDataSource(applicationContext, alert)
                setAudioAttributes(AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build())
                isLooping = true
                prepare()
                start()
            }
        } catch (e: Exception) {
            try {
                val alert: Uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                mediaPlayer = MediaPlayer().apply {
                    setDataSource(applicationContext, alert)
                    setAudioAttributes(AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build())
                    isLooping = true
                    prepare()
                    start()
                }
            } catch (_: Exception) {}
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator?.vibrate(
                    VibrationEffect.createWaveform(longArrayOf(0, 1000, 500), 0)
                )
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(longArrayOf(0, 1000, 500), 0)
            }
        } catch (_: Exception) {}
    }

    private fun stopAlarmSound() {
        isAlarmPlaying.set(0L)
        isSoundCurrentlyPlaying = false
        try {
            notificationManager.cancel(ALARM_NOTIFICATION_ID)
        } catch (_: Exception) {}
        try {
            mediaPlayer?.apply {
                if (isPlaying) stop()
                release()
            }
            mediaPlayer = null
        } catch (_: Exception) {}
        try {
            vibrator?.cancel()
        } catch (_: Exception) {}
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
            wakeLock = null
        } catch (_: Exception) {}
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {

            val serviceChannel = NotificationChannel(
                SERVICE_CHANNEL,
                "خدمة المنبه",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "إشعار دائم لخدمة مراقبة مواعيد الأدوية"
                setShowBadge(false)
            }
            notificationManager.createNotificationChannel(serviceChannel)


            val alarmChannel = NotificationChannel(
                ALARM_CHANNEL,
                "تنبيهات مواعيد الأدوية",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "تذكير مواعيد الأدوية مع تنبيه كامل الشاشة"
                enableVibration(false)
                setSound(null, null)
                setShowBadge(true)
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
                setBypassDnd(true)
            }

            notificationManager.deleteNotificationChannel(ALARM_CHANNEL)
            notificationManager.createNotificationChannel(alarmChannel)
        }
    }

    private fun buildServiceNotification(): Notification {
        val pendingIntent = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        return NotificationCompat.Builder(this, SERVICE_CHANNEL)
            .setContentTitle("DoseMate")
            .setContentText("مراقبة مواعيد الأدوية...")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()
    }
}
