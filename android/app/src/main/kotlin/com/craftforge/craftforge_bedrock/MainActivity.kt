package com.craftforge.craftforge_bedrock

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.craftforge/download_service"
        private const val MC_CHANNEL = "com.craftforge/minecraft_launcher"
        private const val UPDATER_CHANNEL = "com.craftforge/app_updater"
        private const val REQ_POST_NOTIF = 9201
        private val MINECRAFT_PACKAGES = listOf(
            "com.mojang.minecraftpe",
            "com.mojang.minecraftpe.beta"
        )
    }

    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        DownloadForegroundService.ensureChannel(this)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel

        val updaterChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL)
        updaterChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getCacheUpdatesDir" -> {
                    val dir = File(cacheDir, "updates").apply { mkdirs() }
                    result.success(dir.absolutePath)
                }

                "canInstallPackages" -> {
                    val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        packageManager.canRequestPackageInstalls()
                    } else {
                        true
                    }
                    result.success(allowed)
                }

                "openInstallPermissionSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.parse("package:$packageName")
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                    }
                    result.success(null)
                }

                "installApk" -> {
                    val apkPath = call.argument<String>("filePath")
                    if (apkPath.isNullOrBlank()) {
                        result.error("invalid_path", "Laluan APK tidak sah.", null)
                        return@setMethodCallHandler
                    }
                    handleInstallApk(apkPath, result)
                }

                else -> result.notImplemented()
            }
        }

        val mcChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MC_CHANNEL)
        mcChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "openInMinecraft" -> {
                    val filePath = call.argument<String>("filePath")
                    val preferredName = call.argument<String>("fileName")
                    if (filePath.isNullOrBlank()) {
                        result.error("invalid_path", "Laluan fail tidak sah.", null)
                        return@setMethodCallHandler
                    }
                    handleOpenInMinecraft(filePath, preferredName, result)
                }

                "isMinecraftInstalled" -> {
                    result.success(findMinecraftPackage() != null)
                }

                else -> result.notImplemented()
            }
        }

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

    private fun findMinecraftPackage(): String? {
        for (pkg in MINECRAFT_PACKAGES) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    packageManager.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(0))
                } else {
                    @Suppress("DEPRECATION")
                    packageManager.getPackageInfo(pkg, 0)
                }
                return pkg
            } catch (_: PackageManager.NameNotFoundException) {
                // Check next candidate
            }
        }
        return null
    }

    private fun buildImportFileName(source: File, preferredName: String?): String {
        val raw = if (!preferredName.isNullOrBlank()) preferredName else source.name
        val sanitized = raw.replace(Regex("[^a-zA-Z0-9._-]"), "_").trim('_')
        val baseName = if (sanitized.isEmpty()) "addon.mcaddon" else sanitized
        val lower = baseName.lowercase()
        return when {
            lower.endsWith(".mcaddon") ||
                lower.endsWith(".mcpack") ||
                lower.endsWith(".mcworld") ||
                lower.endsWith(".mctemplate") -> baseName
            lower.endsWith(".zip") -> baseName.dropLast(4) + ".mcaddon"
            else -> "$baseName.mcaddon"
        }
    }

    private fun handleOpenInMinecraft(
        filePath: String,
        preferredName: String?,
        result: MethodChannel.Result
    ) {
        val mcPkg = findMinecraftPackage()
        if (mcPkg == null) {
            result.error(
                "minecraft_not_installed",
                "Minecraft Bedrock tidak ditemui pada peranti ini.",
                null
            )
            return
        }

        val src = File(filePath)
        if (!src.exists() || !src.isFile) {
            result.error(
                "file_not_found",
                "Fail tidak lagi wujud pada storan peranti.",
                null
            )
            return
        }

        val allowedRoot = try {
            (filesDir.parentFile ?: filesDir).canonicalPath + File.separator
        } catch (_: Exception) {
            result.error("invalid_path", "Laluan storan tidak sah.", null)
            return
        }
        val canonicalSrc = try {
            src.canonicalPath
        } catch (_: Exception) {
            result.error("invalid_path", "Laluan fail tidak sah.", null)
            return
        }
        if (!canonicalSrc.startsWith(allowedRoot)) {
            result.error(
                "forbidden_path",
                "Akses fail di luar storan Modra disekat demi keselamatan.",
                null
            )
            return
        }

        Thread {
            try {
                val importDir = File(cacheDir, "minecraft_import").apply { mkdirs() }
                // Clean up older temporary imports (>1 hour) to keep app cache lean
                val cutoff = System.currentTimeMillis() - 3_600_000L
                importDir.listFiles()?.forEach { old ->
                    if (old.isFile && old.lastModified() < cutoff) {
                        old.delete()
                    }
                }

                val importName = buildImportFileName(src, preferredName)
                val dest = File(importDir, importName)
                src.copyTo(dest, overwrite = true)

                val uri = FileProvider.getUriForFile(
                    this,
                    "${packageName}.fileprovider",
                    dest
                )

                runOnUiThread {
                    try {
                        grantUriPermission(mcPkg, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        val baseFlags = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP
                        val clip = ClipData.newRawUri("addon", uri)

                        val attempts = listOf(
                            Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/octet-stream")
                                setPackage(mcPkg)
                                addFlags(baseFlags)
                                clipData = clip
                            },
                            Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/zip")
                                setPackage(mcPkg)
                                addFlags(baseFlags)
                                clipData = clip
                            },
                            Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "*/*")
                                setPackage(mcPkg)
                                addFlags(baseFlags)
                                clipData = clip
                            },
                            Intent(Intent.ACTION_SEND).apply {
                                type = "application/octet-stream"
                                putExtra(Intent.EXTRA_STREAM, uri)
                                setPackage(mcPkg)
                                addFlags(baseFlags)
                                clipData = clip
                            }
                        )

                        var launched = false
                        var lastError: Exception? = null
                        for (intent in attempts) {
                            try {
                                startActivity(intent)
                                launched = true
                                break
                            } catch (e: ActivityNotFoundException) {
                                lastError = e
                            } catch (e: Exception) {
                                lastError = e
                            }
                        }

                        if (launched) {
                            result.success(mcPkg)
                        } else {
                            result.error(
                                "launch_failed",
                                "Tidak dapat membuka Minecraft terus: ${lastError?.message ?: "intent ditolak"}",
                                null
                            )
                        }
                    } catch (e: Exception) {
                        result.error(
                            "launch_failed",
                            "Gagal membuka Minecraft: ${e.message}",
                            null
                        )
                    }
                }
            } catch (e: Exception) {
                runOnUiThread {
                    result.error(
                        "copy_failed",
                        "Gagal menyediakan fail import: ${e.message}",
                        null
                    )
                }
            }
        }.start()
    }

    private fun handleInstallApk(apkPath: String, result: MethodChannel.Result) {
        val updatesDir = File(cacheDir, "updates").apply { mkdirs() }
        val apkFile = File(apkPath)
        if (!apkFile.exists() || !apkFile.isFile) {
            result.error("file_not_found", "Fail APK kemas kini tidak dijumpai.", null)
            return
        }

        val allowedRoot = try {
            updatesDir.canonicalPath + File.separator
        } catch (_: Exception) {
            result.error("invalid_path", "Laluan kemas kini tidak sah.", null)
            return
        }
        val canonicalApk = try {
            apkFile.canonicalPath
        } catch (_: Exception) {
            result.error("invalid_path", "Laluan APK tidak sah.", null)
            return
        }
        if (!canonicalApk.startsWith(allowedRoot) || !canonicalApk.lowercase().endsWith(".apk")) {
            result.error("forbidden_path", "Fail kemas kini tidak dibenarkan.", null)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
            result.error(
                "install_permission_required",
                "Benarkan Modra memasang aplikasi kemas kini terlebih dahulu.",
                null
            )
            return
        }

        try {
            val uri = FileProvider.getUriForFile(
                this,
                "${packageName}.fileprovider",
                apkFile
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                clipData = ClipData.newRawUri("modra_update", uri)
            }
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("install_failed", "Gagal memulakan pemasangan: ${e.message}", null)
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
