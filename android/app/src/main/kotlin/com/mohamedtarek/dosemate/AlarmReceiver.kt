package com.mohamedtarek.dosemate

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.util.Log

class AlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {

        Log.e("DoseMateAlarm", "========================================")
        Log.e("DoseMateAlarm", "AlarmReceiver FIRED")
        Log.e("DoseMateAlarm", "Action = ${intent.action}")
        Log.e("DoseMateAlarm", "Time = ${System.currentTimeMillis()}")
        Log.e("DoseMateAlarm", "========================================")


        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val wl = pm.newWakeLock(
            PowerManager.FULL_WAKE_LOCK or
                    PowerManager.ACQUIRE_CAUSES_WAKEUP or
                    PowerManager.ON_AFTER_RELEASE,
            "DoseMate:AlarmReceiverWakeLock"
        )

        wl.acquire(30_000L)

        Log.e("DoseMateAlarm", "WakeLock Acquired")


        val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
            action = AlarmForegroundService.ACTION_TRIGGER
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Log.e("DoseMateAlarm", "Starting ForegroundService...")
            context.startForegroundService(serviceIntent)
        } else {
            Log.e("DoseMateAlarm", "Starting Service...")
            context.startService(serviceIntent)
        }

        Log.e("DoseMateAlarm", "ForegroundService Started")

        wl.release()

        Log.e("DoseMateAlarm", "WakeLock Released")
    }
}
