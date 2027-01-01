package com.craftforge.craftforge_bedrock

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.craftforge/download_service"
        private const val REQ_POST_NOTIF = 9201
    }

    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        DownloadForegroundService.ensureChannel(this)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel

        DownloadForegroundService.onCancelRequested = { recordId ->
            runOnUiThread {
                channel.invokeMethod("onCancelFromNotification", mapOf("recordId" to recordId))
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.POST_NOTIFICATIONS
                        ) == PackageManager.PERMISSION_GRANTED
                        if (!granted) {
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_POST_NOTIF
                            )
                        }
                        result.success(granted)
                    } else {
                        result.success(true)
                    }
                }

                "updateProgress" -> {
                    val i = Intent(this, DownloadForegroundService::class.java).apply {
                        action = DownloadForegroundService.ACTION_UPDATE
                        putExtra(DownloadForegroundService.EXTRA_RECORD_ID, call.argument<String>("recordId"))
                        putExtra(DownloadForegroundService.EXTRA_TITLE, call.argument<String>("title"))
                        putExtra(DownloadForegroundService.EXTRA_SUBTITLE, call.argument<String>("subtitle"))
                        putExtra(DownloadForegroundService.EXTRA_PROGRESS, call.argument<Int>("progress") ?: 0)
                        putExtra(
                            DownloadForegroundService.EXTRA_INDETERMINATE,
                            call.argument<Boolean>("indeterminate") ?: false
                        )
                    }
                    startServiceCompat(i)
                    result.success(null)
                }

                "complete" -> {
                    val i = Intent(this, DownloadForegroundService::class.java).apply {
                        action = DownloadForegroundService.ACTION_COMPLETE
                        putExtra(DownloadForegroundService.EXTRA_RECORD_ID, call.argument<String>("recordId"))
                        putExtra(DownloadForegroundService.EXTRA_TITLE, call.argument<String>("title"))
                        putExtra(DownloadForegroundService.EXTRA_SUBTITLE, call.argument<String>("subtitle"))
                    }
                    startServiceCompat(i)
                    result.success(null)
                }

                "fail" -> {
                    val i = Intent(this, DownloadForegroundService::class.java).apply {
                        action = DownloadForegroundService.ACTION_FAIL
                        putExtra(DownloadForegroundService.EXTRA_RECORD_ID, call.argument<String>("recordId"))
                        putExtra(DownloadForegroundService.EXTRA_TITLE, call.argument<String>("title"))
                        putExtra(DownloadForegroundService.EXTRA_SUBTITLE, call.argument<String>("subtitle"))
                    }
                    startServiceCompat(i)
                    result.success(null)
                }

                "dismiss" -> {
                    val i = Intent(this, DownloadForegroundService::class.java).apply {
                        action = DownloadForegroundService.ACTION_DISMISS
                        putExtra(DownloadForegroundService.EXTRA_RECORD_ID, call.argument<String>("recordId"))
                    }
                    startServiceCompat(i)
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun startServiceCompat(intent: Intent) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                intent.action == DownloadForegroundService.ACTION_UPDATE
            ) {
                ContextCompat.startForegroundService(this, intent)
            } else {
                startService(intent)
            }
        } catch (_: Exception) {
            // Avoid crashing if background launch is restricted by OS battery saver
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.getBooleanExtra(DownloadForegroundService.EXTRA_OPEN_DOWNLOADS, false)) {
            methodChannel?.invokeMethod("onOpenDownloadsTab", null)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (intent?.getBooleanExtra(DownloadForegroundService.EXTRA_OPEN_DOWNLOADS, false) == true) {
            window.decorView.post {
                methodChannel?.invokeMethod("onOpenDownloadsTab", null)
            }
        }
    }

    override fun onDestroy() {
        DownloadForegroundService.onCancelRequested = null
        super.onDestroy()
    }
}
