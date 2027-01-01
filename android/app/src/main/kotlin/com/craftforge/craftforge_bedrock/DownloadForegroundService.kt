package com.craftforge.craftforge_bedrock

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import java.util.concurrent.ConcurrentHashMap

/**
 * Chrome-style background download foreground service with live progress bar,
 * WakeLock, Cancel action button, and completion notification.
 */
class DownloadForegroundService : Service() {

    companion object {
        const val CHANNEL_ID = "craftforge_downloads"
        const val CHANNEL_NAME = "Muat Turun Addon & Mod"

        const val ACTION_UPDATE = "com.craftforge.action.DOWNLOAD_UPDATE"
        const val ACTION_COMPLETE = "com.craftforge.action.DOWNLOAD_COMPLETE"
        const val ACTION_FAIL = "com.craftforge.action.DOWNLOAD_FAIL"
        const val ACTION_CANCEL_FROM_NOTIF = "com.craftforge.action.DOWNLOAD_CANCEL_FROM_NOTIF"
        const val ACTION_DISMISS = "com.craftforge.action.DOWNLOAD_DISMISS"

        const val EXTRA_RECORD_ID = "recordId"
        const val EXTRA_TITLE = "title"
        const val EXTRA_SUBTITLE = "subtitle"
        const val EXTRA_PROGRESS = "progress"
        const val EXTRA_INDETERMINATE = "indeterminate"
        const val EXTRA_OPEN_DOWNLOADS = "open_downloads"

        private const val FG_NOTIFICATION_ID = 4100
        private val activeDownloads = ConcurrentHashMap<String, Boolean>()

        var onCancelRequested: ((String) -> Unit)? = null

        fun notifIdFor(recordId: String): Int = 5000 + (recordId.hashCode() and 0x0FFF)

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val mgr = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (mgr.getNotificationChannel(CHANNEL_ID) == null) {
                    val ch = NotificationChannel(
                        CHANNEL_ID,
                        CHANNEL_NAME,
                        NotificationManager.IMPORTANCE_LOW
                    ).apply {
                        description = "Menunjukkan progres muat turun addon dan mod secara langsung."
                        setShowBadge(false)
                        enableVibration(false)
                        setSound(null, null)
                    }
                    mgr.createNotificationChannel(ch)
                }
            }
        }
    }

    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannel(this)
    }

    private fun acquireWakeLock() {
        if (wakeLock == null) {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "CraftForge::DownloadWakeLock"
            ).apply {
                setReferenceCounted(false)
            }
        }
        if (wakeLock?.isHeld == false) {
            wakeLock?.acquire(15 * 60 * 1000L) // safety timeout: 15 min
        }
    }

    private fun releaseWakeLockIfIdle() {
        if (activeDownloads.isEmpty() && wakeLock?.isHeld == true) {
            wakeLock?.release()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        ensureChannel(this)
        val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val action = intent?.action ?: return START_NOT_STICKY
        val recordId = intent.getStringExtra(EXTRA_RECORD_ID) ?: return START_NOT_STICKY
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "CraftForge"
        val subtitle = intent.getStringExtra(EXTRA_SUBTITLE) ?: ""

        when (action) {
            ACTION_UPDATE -> {
                val progress = intent.getIntExtra(EXTRA_PROGRESS, 0).coerceIn(0, 100)
                val indeterminate = intent.getBooleanExtra(EXTRA_INDETERMINATE, false)
                activeDownloads[recordId] = true
                acquireWakeLock()

                val notif = buildProgressNotification(recordId, title, subtitle, progress, indeterminate)
                startForegroundCompat(notif)
                // If multiple downloads run simultaneously, also update per-download slot
                if (activeDownloads.size > 1) {
                    mgr.notify(notifIdFor(recordId), notif)
                }
            }

            ACTION_CANCEL_FROM_NOTIF -> {
                activeDownloads.remove(recordId)
                mgr.cancel(notifIdFor(recordId))
                onCancelRequested?.invoke(recordId)
                stopIfIdle(mgr)
            }

            ACTION_DISMISS -> {
                activeDownloads.remove(recordId)
                mgr.cancel(notifIdFor(recordId))
                stopIfIdle(mgr)
            }

            ACTION_COMPLETE -> {
                activeDownloads.remove(recordId)
                mgr.cancel(notifIdFor(recordId))
                val doneNotif = NotificationCompat.Builder(this, CHANNEL_ID)
                    .setSmallIcon(android.R.drawable.stat_sys_download_done)
                    .setContentTitle(title)
                    .setContentText(if (subtitle.isNotEmpty()) subtitle else "Muat turun selesai")
                    .setPriority(NotificationCompat.PRIORITY_LOW)
                    .setAutoCancel(true)
                    .setOngoing(false)
                    .setContentIntent(openDownloadsIntent(notifIdFor(recordId)))
                    .build()
                mgr.notify(notifIdFor(recordId), doneNotif)
                stopIfIdle(mgr)
            }

            ACTION_FAIL -> {
                activeDownloads.remove(recordId)
                mgr.cancel(notifIdFor(recordId))
                val failNotif = NotificationCompat.Builder(this, CHANNEL_ID)
                    .setSmallIcon(android.R.drawable.stat_notify_error)
                    .setContentTitle("Muat turun gagal: $title")
                    .setContentText(if (subtitle.isNotEmpty()) subtitle else "Sila cuba semula.")
                    .setPriority(NotificationCompat.PRIORITY_LOW)
                    .setAutoCancel(true)
                    .setOngoing(false)
                    .setContentIntent(openDownloadsIntent(notifIdFor(recordId)))
                    .build()
                mgr.notify(notifIdFor(recordId), failNotif)
                stopIfIdle(mgr)
            }
        }

        return START_NOT_STICKY
    }

    private fun buildProgressNotification(
        recordId: String,
        title: String,
        subtitle: String,
        progress: Int,
        indeterminate: Boolean
    ): android.app.Notification {
        val cancelIntent = Intent(this, DownloadForegroundService::class.java).apply {
            action = ACTION_CANCEL_FROM_NOTIF
            putExtra(EXTRA_RECORD_ID, recordId)
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val cancelPi = PendingIntent.getService(
            this,
            notifIdFor(recordId),
            cancelIntent,
            piFlags
        )

        val bodyText = if (subtitle.isNotEmpty()) subtitle else "$progress%"
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle(title)
            .setContentText(bodyText)
            .setSubText(if (indeterminate) "Menyambung..." else "$progress%")
            .setProgress(100, if (indeterminate) 0 else progress, indeterminate)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(openDownloadsIntent(FG_NOTIFICATION_ID))
            .addAction(0, "Batal", cancelPi)
            .build()
    }

    private fun openDownloadsIntent(requestCode: Int): PendingIntent {
        val launch = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_OPEN_DOWNLOADS, true)
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        return PendingIntent.getActivity(this, requestCode, launch, piFlags)
    }

    private fun startForegroundCompat(notification: android.app.Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
            } else {
                0
            }
            if (type != 0) {
                startForeground(FG_NOTIFICATION_ID, notification, type)
            } else {
                startForeground(FG_NOTIFICATION_ID, notification)
            }
        } else {
            startForeground(FG_NOTIFICATION_ID, notification)
        }
    }

    private fun stopIfIdle(mgr: NotificationManager) {
        if (activeDownloads.isEmpty()) {
            releaseWakeLockIfIdle()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
            mgr.cancel(FG_NOTIFICATION_ID)
            stopSelf()
        }
    }

    override fun onDestroy() {
        releaseWakeLockIfIdle()
        super.onDestroy()
    }
}
