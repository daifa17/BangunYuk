package com.bangunyuk.bangunyuk

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.gdelataillade.alarm.alarm.AlarmService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.bangunyuk/alarm_launch"
        private const val REQ_EXPORT_BACKUP = 4101
        private const val REQ_IMPORT_BACKUP = 4102
        private const val REQ_POST_NOTIFICATIONS = 4103
    }

    private var pendingAlarmId: Int? = null
    private var launchChannel: MethodChannel? = null
    private var pendingFileResult: MethodChannel.Result? = null
    private var pendingExportJson: String? = null
    private var previewPlayer: MediaPlayer? = null
    private val previewHandler = Handler(Looper.getMainLooper())
    private val stopPreviewRunnable = Runnable { stopTonePreview() }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (AlarmService.ringingAlarmIds.isNotEmpty()) {
            updateLockScreenFlags(true)
        }
        handleAlarmIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleAlarmIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        launchChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "consumePendingAlarmId" -> {
                        result.success(pendingAlarmId)
                        pendingAlarmId = null
                        if (intent?.action == AlarmService.ACTION_RING) {
                            intent?.action = Intent.ACTION_MAIN
                        }
                    }
                    "openAppSettings" -> {
                        val settingsIntent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.fromParts("package", packageName, null)
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(settingsIntent)
                        result.success(true)
                    }
                    "setKeepScreenOn" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        updateLockScreenFlags(enabled)
                        result.success(true)
                    }
                    "checkAlarmReadiness" -> {
                        result.success(getAlarmReadiness())
                    }
                    "openLockScreenAlarmSettings" -> {
                        openLockScreenAlarmSettings()
                        result.success(true)
                    }
                    "previewTone" -> {
                        val assetPath = call.argument<String>("assetPath")
                        val volume = (call.argument<Double>("volume") ?: 0.8).toFloat().coerceIn(0.1f, 1.0f)
                        playTonePreview(assetPath, volume)
                        result.success(true)
                    }
                    "stopTonePreview" -> {
                        stopTonePreview()
                        result.success(true)
                    }
                    "exportBackupFile" -> {
                        val fileName = call.argument<String>("fileName") ?: "bangunyuk_backup.json"
                        val content = call.argument<String>("content") ?: ""
                        if (pendingFileResult != null) {
                            result.error("BUSY", "Operasi file sedang berjalan", null)
                            return@setMethodCallHandler
                        }
                        pendingFileResult = result
                        pendingExportJson = content
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, fileName)
                        }
                        startActivityForResult(intent, REQ_EXPORT_BACKUP)
                    }
                    "importBackupFile" -> {
                        if (pendingFileResult != null) {
                            result.error("BUSY", "Operasi file sedang berjalan", null)
                            return@setMethodCallHandler
                        }
                        pendingFileResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/json", "text/plain"))
                        }
                        startActivityForResult(intent, REQ_IMPORT_BACKUP)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQ_EXPORT_BACKUP && requestCode != REQ_IMPORT_BACKUP) return

        val callback = pendingFileResult
        val jsonToWrite = pendingExportJson
        pendingFileResult = null
        pendingExportJson = null
        if (callback == null) return

        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            callback.success(null)
            return
        }

        val uri = data.data!!
        try {
            if (requestCode == REQ_EXPORT_BACKUP) {
                contentResolver.openOutputStream(uri)?.use { out ->
                    out.write((jsonToWrite ?: "").toByteArray(Charsets.UTF_8))
                }
                callback.success(uri.toString())
            } else {
                val text = contentResolver.openInputStream(uri)?.bufferedReader(Charsets.UTF_8)?.use {
                    it.readText()
                }
                callback.success(text)
            }
        } catch (e: Exception) {
            callback.error("FILE_IO_ERROR", e.message, null)
        }
    }

    private fun handleAlarmIntent(intent: Intent?) {
        if (intent == null || intent.action != AlarmService.ACTION_RING) return
        val alarmId = intent.getIntExtra(AlarmService.EXTRA_ALARM_ID, -1)
        if (alarmId == -1) return

        updateLockScreenFlags(true)
        pendingAlarmId = alarmId
        // Bersihkan action agar tidak memicu ulang layar alarm saat Activity dibuat ulang dari Recents.
        intent.action = Intent.ACTION_MAIN
        launchChannel?.invokeMethod("onAlarmLaunch", alarmId)
    }

    private fun updateLockScreenFlags(enabled: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(enabled)
            setTurnScreenOn(enabled)
        }
        if (enabled) {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        } else {
            @Suppress("DEPRECATION")
            window.clearFlags(
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
    }

    private fun getAlarmReadiness(): Map<String, Boolean> {
        val notificationsOk = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }

        val exactAlarmOk = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            am.canScheduleExactAlarms()
        } else {
            true
        }

        val fullScreenOk = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.canUseFullScreenIntent()
        } else {
            true
        }

        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        val batteryOk = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            pm.isIgnoringBatteryOptimizations(packageName)
        } else {
            true
        }

        return mapOf(
            "notifications" to notificationsOk,
            "exactAlarm" to exactAlarmOk,
            "fullScreenIntent" to fullScreenOk,
            "batteryUnrestricted" to batteryOk
        )
    }

    private fun openLockScreenAlarmSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) != PackageManager.PERMISSION_GRANTED
        ) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                REQ_POST_NOTIFICATIONS
            )
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (!nm.canUseFullScreenIntent()) {
                val intent = Intent(
                    Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                    Uri.fromParts("package", packageName, null)
                ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                startActivity(intent)
                return
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            if (!am.canScheduleExactAlarms()) {
                val intent = Intent(
                    Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                    Uri.fromParts("package", packageName, null)
                ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                startActivity(intent)
                return
            }
        }

        // Coba buka editor izin OEM (mis. Xiaomi/MIUI "Tampilkan di layar kunci"), fallback ke Info Aplikasi.
        val miuiIntent = Intent("miui.intent.action.APP_PERM_EDITOR").apply {
            setClassName(
                "com.miui.securitycenter",
                "com.miui.permcenter.permissions.PermissionsEditorActivity"
            )
            putExtra("extra_pkgname", packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            startActivity(miuiIntent)
            return
        } catch (_: Exception) {
            // Bukan MIUI atau tidak tersedia -> lanjut ke Info Aplikasi standar.
        }

        val appDetails = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null)
        ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
        startActivity(appDetails)
    }

    private fun playTonePreview(assetPath: String?, volume: Float) {
        stopTonePreview()
        try {
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                if (!assetPath.isNullOrEmpty()) {
                    val afd = assets.openFd("flutter_assets/$assetPath")
                    setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    afd.close()
                } else {
                    val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                        ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                    setDataSource(this@MainActivity, uri)
                }
                setVolume(volume, volume)
                setOnCompletionListener { stopTonePreview() }
                prepare()
                start()
            }
            previewPlayer = player
            previewHandler.postDelayed(stopPreviewRunnable, 2500L)
        } catch (_: Exception) {
            stopTonePreview()
        }
    }

    private fun stopTonePreview() {
        previewHandler.removeCallbacks(stopPreviewRunnable)
        try {
            previewPlayer?.stop()
        } catch (_: Exception) {}
        try {
            previewPlayer?.release()
        } catch (_: Exception) {}
        previewPlayer = null
    }

    override fun onDestroy() {
        stopTonePreview()
        super.onDestroy()
    }
}
