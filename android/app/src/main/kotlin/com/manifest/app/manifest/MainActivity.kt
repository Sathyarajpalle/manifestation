package com.manifest.app.manifest

import android.Manifest
import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.manifest.app/notifications"

    override fun onResume() {
        super.onResume()
        NotificationEngine.restoreSchedules(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "initialize" -> {
                    NotificationEngine.createChannel(this)
                    NotificationEngine.restoreSchedules(this)
                    result.success(null)
                }
                "status" -> result.success(NotificationEngine.status(this))
                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4101)
                    }
                    result.success(null)
                }
                "requestExactAlarmPermission" -> {
                    if (Build.VERSION.SDK_INT >= 31 && !((getSystemService(Context.ALARM_SERVICE) as AlarmManager).canScheduleExactAlarms())) {
                        val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName"))
                        startActivity(intent)
                    }
                    result.success(null)
                }
                "syncAffirmations" -> {
                    NotificationEngine.saveAffirmations(this, call.argument<List<String>>("affirmations") ?: emptyList())
                    result.success(null)
                }
                "configureDaily" -> {
                    NotificationEngine.configureDaily(this, call.arguments as Map<*, *>)
                    result.success(null)
                }
                "scheduleInMinutes" -> {
                    val args = call.arguments as Map<*, *>
                    NotificationEngine.scheduleInMinutes(this, (args["minutes"] as Number).toInt(), args["affirmations"] as? List<String> ?: emptyList())
                    result.success(null)
                }
                "showTestNotification" -> {
                    val args = call.arguments as Map<*, *>
                    result.success(NotificationEngine.showTest(this, args["affirmations"] as? List<String> ?: emptyList()))
                }
                "pauseDaily" -> {
                    NotificationEngine.pauseDaily(this)
                    result.success(null)
                }
                "cancelAll" -> {
                    NotificationEngine.cancelAll(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
