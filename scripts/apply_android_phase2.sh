#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MANIFEST="$ROOT/android/app/src/main/AndroidManifest.xml"
KOTLIN_ROOT="$ROOT/android/app/src/main/kotlin"

if [ ! -f "$MANIFEST" ]; then
  echo "Android scaffold not found. Run ./bootstrap_android.sh first."
  exit 1
fi

MAIN_ACTIVITY="$(find "$KOTLIN_ROOT" -name MainActivity.kt -print -quit)"
if [ -z "$MAIN_ACTIVITY" ]; then
  echo "Could not locate generated MainActivity.kt under $KOTLIN_ROOT"
  exit 1
fi
PACKAGE="$(sed -n 's/^package[[:space:]]\+//p' "$MAIN_ACTIVITY" | head -n 1)"
if [ -z "$PACKAGE" ]; then
  echo "Could not determine the Android Kotlin package from $MAIN_ACTIVITY"
  exit 1
fi
PACKAGE_DIR="$(dirname "$MAIN_ACTIVITY")"

cat > "$MAIN_ACTIVITY" <<KOTLIN
package $PACKAGE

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
                        val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:\$packageName"))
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
KOTLIN

sed "s/^package com\.manifest\.app$/package $PACKAGE/" "$ROOT/scripts/NotificationEngine.kt" > "$PACKAGE_DIR/NotificationEngine.kt"

RES_DRAWABLE="$ROOT/android/app/src/main/res/drawable"
mkdir -p "$RES_DRAWABLE"
cat > "$RES_DRAWABLE/ic_stat_manifest.xml" <<'XML'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#FFFFFFFF"
        android:pathData="M12,22c1.1,0 2,-0.9 2,-2h-4c0,1.1 0.9,2 2,2zM18,16v-5c0,-3.07 -1.63,-5.64 -4.5,-6.32V4a1.5,1.5 0,0 0,-3 0v0.68C7.64,5.36 6,7.92 6,11v5l-2,2v1h16v-1z" />
</vector>
XML

cat > "$PACKAGE_DIR/ManifestNotificationReceiver.kt" <<KOTLIN
package $PACKAGE

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.app.AlarmManager

class ManifestScheduledReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alarmId = intent.getIntExtra(NotificationEngine.EXTRA_ALARM_ID, -1)
        if (alarmId >= 0) NotificationEngine.onScheduledAlarm(context, alarmId)
    }
}

class ManifestNotificationActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        NotificationEngine.onNotificationAction(context, intent)
    }
}

class ManifestBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED || intent.action == Intent.ACTION_MY_PACKAGE_REPLACED || intent.action == Intent.ACTION_TIME_CHANGED || intent.action == Intent.ACTION_TIMEZONE_CHANGED || intent.action == AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED) {
            NotificationEngine.restoreSchedules(context)
        }
    }
}
KOTLIN

python3 - "$MANIFEST" "$PACKAGE" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
pkg = sys.argv[2]
s = p.read_text()
permissions = '''\n    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.VIBRATE" />\n'''
if 'android.permission.SCHEDULE_EXACT_ALARM' not in s:
    s = s.replace('<application', permissions + '\n    <application', 1)
receivers = f'''\n        <receiver android:name="{pkg}.ManifestScheduledReceiver" android:exported="false" />
        <receiver android:name="{pkg}.ManifestNotificationActionReceiver" android:exported="false" />
        <receiver android:name="{pkg}.ManifestBootReceiver" android:enabled="true" android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
            <action android:name="android.intent.action.TIME_SET" />
            <action android:name="android.intent.action.TIMEZONE_CHANGED" />
            <action android:name="android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED" />
            </intent-filter>
        </receiver>\n'''
if 'ManifestScheduledReceiver' not in s:
    s = s.replace('</application>', receivers + '    </application>', 1)
p.write_text(s)
PY

APP_GRADLE="$ROOT/android/app/build.gradle.kts"
if [ -f "$APP_GRADLE" ]; then
  sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 23/' "$APP_GRADLE"
else
  APP_GRADLE="$ROOT/android/app/build.gradle"
  if [ -f "$APP_GRADLE" ]; then
    sed -i 's/minSdkVersion flutter.minSdkVersion/minSdkVersion 23/' "$APP_GRADLE"
  fi
fi

echo "Phase 2 Android notification bridge installed for package $PACKAGE"
