// This file is copied into the generated Android Kotlin package by apply_android_phase2.sh.
// It is kept here as the canonical native implementation source.
package com.manifest.app.manifest

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.graphics.Typeface
import android.text.SpannableString
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.RelativeSizeSpan
import android.text.style.StyleSpan
import android.text.style.TypefaceSpan
import java.util.Calendar
import org.json.JSONArray
import org.json.JSONObject

object NotificationEngine {
    const val EXTRA_ALARM_ID = "manifest_alarm_id"
    private const val CHANNEL_ID = "manifest_affirmations_v1"
    private const val PREFS = "manifest_notification_engine"
    private const val KEY_AFFIRMATIONS = "affirmations"
    private const val KEY_ENABLED = "daily_enabled"
    private const val KEY_MODE = "daily_mode"
    private const val KEY_COUNT = "daily_count"
    private const val KEY_INTERVAL_MINUTES = "daily_interval_minutes"
    private const val KEY_START_HOUR = "start_hour"
    private const val KEY_START_MINUTE = "start_minute"
    private const val KEY_END_HOUR = "end_hour"
    private const val KEY_END_MINUTE = "end_minute"
    private const val KEY_CUSTOM_TIMES = "custom_times"
    private const val KEY_ONE_OFF_AT = "one_off_at"
    private const val DAILY_BASE = 51000
    private const val DAILY_LIMIT = 32
    private const val ONE_OFF_ID = 61001
    private const val TEST_ID = 91001
    private const val SESSION_INDEX_PREFIX = "session_index_"

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(CHANNEL_ID, "Manifest affirmations", NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = "Personal affirmation reminders"
                enableVibration(true)
            }
            (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).createNotificationChannel(channel)
        }
    }

    fun status(context: Context): Map<String, Any> {
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val notificationsEnabled = if (Build.VERSION.SDK_INT >= 24) notificationManager.areNotificationsEnabled() else true
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val exactAllowed = Build.VERSION.SDK_INT < 31 || alarmManager.canScheduleExactAlarms()
        val p = prefs(context)
        val dailyCount = if (p.getBoolean(KEY_ENABLED, false)) configuredTimes(context).size else 0
        val oneOff = p.getLong(KEY_ONE_OFF_AT, 0L) > System.currentTimeMillis()
        val channel = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) notificationManager.getNotificationChannel(CHANNEL_ID) else null
        val channelEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            channel != null && channel.importance != NotificationManager.IMPORTANCE_NONE
        } else true
        return mapOf(
            "notificationsEnabled" to notificationsEnabled,
            "exactAlarmsAllowed" to exactAllowed,
            "notificationChannelEnabled" to channelEnabled,
            "notificationChannelImportance" to (channel?.importance ?: -1),
            "notificationChannelId" to CHANNEL_ID,
            "pendingAlarms" to (dailyCount + if (oneOff) 1 else 0),
            "dailyEnabled" to p.getBoolean(KEY_ENABLED, false)
        )
    }

    fun saveAffirmations(context: Context, affirmations: List<String>) {
        val cleaned = affirmations.map { it.trim() }.filter { it.isNotEmpty() }.take(100)
        prefs(context).edit().putString(KEY_AFFIRMATIONS, JSONArray(cleaned).toString()).apply()
    }

    fun configureDaily(context: Context, args: Map<*, *>) {
        val p = prefs(context)
        saveAffirmations(context, args["affirmations"] as? List<String> ?: emptyList())
        val enabled = args["enabled"] as? Boolean ?: true
        p.edit()
            .putBoolean(KEY_ENABLED, enabled)
            .putString(KEY_MODE, args["mode"] as? String ?: "smart")
            .putInt(KEY_COUNT, (args["count"] as? Number)?.toInt() ?: 4)
            .putInt(KEY_INTERVAL_MINUTES, (args["intervalMinutes"] as? Number)?.toInt()
                ?: (args["count"] as? Number)?.toInt() ?: 120)
            .putInt(KEY_START_HOUR, (args["startHour"] as? Number)?.toInt() ?: 8)
            .putInt(KEY_START_MINUTE, (args["startMinute"] as? Number)?.toInt() ?: 0)
            .putInt(KEY_END_HOUR, (args["endHour"] as? Number)?.toInt() ?: 21)
            .putInt(KEY_END_MINUTE, (args["endMinute"] as? Number)?.toInt() ?: 0)
            .putString(KEY_CUSTOM_TIMES, JSONArray(args["customTimes"] as? List<String> ?: emptyList<String>()).toString())
            .apply()
        cancelDailyAlarms(context)
        if (enabled) scheduleDaily(context)
    }

    private fun configuredTimes(context: Context): List<Pair<Int, Int>> {
        val p = prefs(context)
        return if (p.getString(KEY_MODE, "smart") == "custom") {
            val array = JSONArray(p.getString(KEY_CUSTOM_TIMES, "[]"))
            (0 until array.length()).mapNotNull { index ->
                val parts = array.optString(index).split(":")
                if (parts.size != 2) null else {
                    val hour = parts[0].toIntOrNull() ?: return@mapNotNull null
                    val minute = parts[1].toIntOrNull() ?: return@mapNotNull null
                    if (hour !in 0..23 || minute !in 0..59) null else hour to minute
                }
            }.distinct().sortedWith(compareBy<Pair<Int, Int>> { it.first }.thenBy { it.second })
        } else {
            val start = p.getInt(KEY_START_HOUR, 8) * 60 + p.getInt(KEY_START_MINUTE, 0)
            val end = p.getInt(KEY_END_HOUR, 21) * 60 + p.getInt(KEY_END_MINUTE, 0)
            if (end <= start) return emptyList()
            val interval = p.getInt(KEY_INTERVAL_MINUTES, 120).coerceIn(5, 1440)
            generateSequence(start) { it + interval }
                .takeWhile { it <= end }
                .filter { it > start }
                .map { it / 60 to it % 60 }
                .take(DAILY_LIMIT)
                .toList()
        }
    }

    private fun scheduleDaily(context: Context) {
        if (!prefs(context).getBoolean(KEY_ENABLED, false)) return
        val times = configuredTimes(context).take(DAILY_LIMIT)
        times.forEachIndexed { index, time -> scheduleDailyAlarm(context, DAILY_BASE + index, time.first, time.second) }
    }

    private fun scheduleDailyAlarm(context: Context, alarmId: Int, hour: Int, minute: Int) {
        val calendar = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
        }
        setAlarm(context, alarmId, calendar.timeInMillis)
    }

    private fun setAlarm(context: Context, alarmId: Int, atMillis: Long) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, ManifestScheduledReceiver::class.java).putExtra(EXTRA_ALARM_ID, alarmId)
        val pending = PendingIntent.getBroadcast(context, alarmId, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        try {
            if (Build.VERSION.SDK_INT >= 31 && !alarmManager.canScheduleExactAlarms()) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pending)
            } else {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pending)
            }
        } catch (_: SecurityException) {
            // Permission may be revoked between checking it and registering the alarm.
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pending)
        }
    }

    fun scheduleInMinutes(context: Context, minutes: Int, affirmations: List<String>) {
        require(minutes in 1..10080) { "Reminder must be between 1 minute and 7 days." }
        saveAffirmations(context, affirmations)
        val at = System.currentTimeMillis() + minutes * 60_000L
        prefs(context).edit().putLong(KEY_ONE_OFF_AT, at).apply()
        setAlarm(context, ONE_OFF_ID, at)
    }

    fun showTest(context: Context, affirmations: List<String>): Map<String, Any> {
        saveAffirmations(context, affirmations)
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        // Repeated test taps should visibly post a fresh notification, not silently update an old one.
        manager.cancel(TEST_ID)
        val shown = showSession(context, TEST_ID, reset = true, test = true)
        val channelEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.getNotificationChannel(CHANNEL_ID)?.importance?.let { it != NotificationManager.IMPORTANCE_NONE } ?: false
        } else true
        return mapOf("shown" to shown, "channelEnabled" to channelEnabled, "channelId" to CHANNEL_ID)
    }

    fun onScheduledAlarm(context: Context, alarmId: Int) {
        if (alarmId == ONE_OFF_ID) {
            prefs(context).edit().remove(KEY_ONE_OFF_AT).apply()
            showSession(context, alarmId, reset = true)
            return
        }
        if (alarmId in DAILY_BASE until DAILY_BASE + DAILY_LIMIT) {
            val index = alarmId - DAILY_BASE
            val times = configuredTimes(context)
            if (prefs(context).getBoolean(KEY_ENABLED, false) && index < times.size) {
                showSession(context, alarmId, reset = true)
                val time = times[index]
                scheduleDailyAlarm(context, alarmId, time.first, time.second)
            }
        }
    }

    fun onNotificationAction(context: Context, intent: Intent) {
        val notificationId = intent.getIntExtra("notification_id", -1)
        when (intent.getStringExtra("action")) {
            "done" -> {
                (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(notificationId)
                prefs(context).edit().remove(SESSION_INDEX_PREFIX + notificationId).apply()
            }
            "next" -> {
                val affirmations = readAffirmations(context)
                val key = SESSION_INDEX_PREFIX + notificationId
                val next = prefs(context).getInt(key, 0) + 1
                if (next >= affirmations.size) {
                    (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(notificationId)
                    prefs(context).edit().remove(key).apply()
                } else {
                    prefs(context).edit().putInt(key, next).apply()
                    showSession(context, notificationId, reset = false)
                }
            }
        }
    }

    private fun showSession(context: Context, notificationId: Int, reset: Boolean, test: Boolean = false): Boolean {
        createChannel(context)
        val affirmations = readAffirmations(context)
        if (affirmations.isEmpty()) return false
        val key = SESSION_INDEX_PREFIX + notificationId
        if (reset) prefs(context).edit().putInt(key, 0).apply()
        val index = prefs(context).getInt(key, 0).coerceIn(0, affirmations.lastIndex)
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val contentPending = launchIntent?.let { PendingIntent.getActivity(context, notificationId, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE) }
        val affirmation = affirmations[index]
        val progress = "${index + 1}/${affirmations.size}"
        val grounding = "Take a slow breath. Let these words settle in."
        val subduedHeader = SpannableString("A MOMENT FOR YOU · $progress").apply {
            setSpan(StyleSpan(Typeface.NORMAL), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            setSpan(RelativeSizeSpan(0.85f), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
        val highlightedAffirmation = SpannableString(affirmation).apply {
            setSpan(StyleSpan(Typeface.BOLD), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            setSpan(TypefaceSpan("serif"), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            setSpan(
                ForegroundColorSpan(android.graphics.Color.rgb(64, 51, 77)),
                0,
                length,
                Spanned.SPAN_EXCLUSIVE_EXCLUSIVE
            )
            setSpan(RelativeSizeSpan(1.08f), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
        val expandedText = SpannableStringBuilder()
            .append(highlightedAffirmation)
            .append("\n\n")
            .append(grounding)

        fun addActions(builder: Notification.Builder) {
            if (index == affirmations.lastIndex) {
                builder.addAction(action(context, notificationId, "next", "Finish", 1))
            } else {
                builder.addAction(action(context, notificationId, "next", "Next", 1))
                builder.addAction(action(context, notificationId, "done", "Done", 2))
            }
        }

        fun baseBuilder(): Notification.Builder {
            val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(context, CHANNEL_ID) else Notification.Builder(context)
            return b.setSmallIcon(R.drawable.ic_stat_manifest)
                .setContentTitle(subduedHeader)
                .setContentText(highlightedAffirmation)
                .setColor(android.graphics.Color.rgb(139, 121, 166))
                .setCategory(Notification.CATEGORY_REMINDER)
                .setVisibility(Notification.VISIBILITY_PRIVATE)
                .setPriority(Notification.PRIORITY_HIGH)
                .setAutoCancel(false)
                .setOnlyAlertOnce(!test)
                .setContentIntent(contentPending)
        }

        val builder = baseBuilder()
            .setContentTitle(subduedHeader)
            .setContentText(highlightedAffirmation)
            .setStyle(Notification.BigTextStyle().bigText(expandedText))
        addActions(builder)
        return try {
            manager.notify(notificationId, builder.build())
            true
        } catch (_: Exception) {
            false
        } catch (_: LinkageError) {
            false
        }
    }

    private fun action(context: Context, notificationId: Int, action: String, label: String, requestOffset: Int): Notification.Action {
        val intent = Intent(context, ManifestNotificationActionReceiver::class.java)
            .putExtra("notification_id", notificationId)
            .putExtra("action", action)
        val pending = PendingIntent.getBroadcast(context, notificationId * 10 + requestOffset, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        return Notification.Action.Builder(null, label, pending).build()
    }

    private fun readAffirmations(context: Context): List<String> {
        val raw = prefs(context).getString(KEY_AFFIRMATIONS, "[]") ?: "[]"
        return try {
            val array = JSONArray(raw)
            (0 until array.length()).map { array.getString(it) }.filter { it.isNotBlank() }
        } catch (_: Exception) { emptyList() }
    }

    private fun cancelDailyAlarms(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (id in DAILY_BASE until DAILY_BASE + DAILY_LIMIT) {
            val intent = Intent(context, ManifestScheduledReceiver::class.java).putExtra(EXTRA_ALARM_ID, id)
            val pending = PendingIntent.getBroadcast(context, id, intent, PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
            if (pending != null) alarmManager.cancel(pending)
            (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(id)
            prefs(context).edit().remove(SESSION_INDEX_PREFIX + id).apply()
        }
    }

    fun pauseDaily(context: Context) {
        cancelDailyAlarms(context)
        prefs(context).edit().putBoolean(KEY_ENABLED, false).apply()
    }

    fun cancelAll(context: Context) {
        cancelDailyAlarms(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, ManifestScheduledReceiver::class.java).putExtra(EXTRA_ALARM_ID, ONE_OFF_ID)
        val pending = PendingIntent.getBroadcast(context, ONE_OFF_ID, intent, PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
        if (pending != null) alarmManager.cancel(pending)
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.cancel(ONE_OFF_ID)
        prefs(context).edit().putBoolean(KEY_ENABLED, false).remove(KEY_ONE_OFF_AT).remove(SESSION_INDEX_PREFIX + ONE_OFF_ID).apply()
    }

    fun restoreSchedules(context: Context) {
        createChannel(context)
        scheduleDaily(context)
        val oneOffAt = prefs(context).getLong(KEY_ONE_OFF_AT, 0L)
        if (oneOffAt > System.currentTimeMillis()) setAlarm(context, ONE_OFF_ID, oneOffAt)
        else prefs(context).edit().remove(KEY_ONE_OFF_AT).apply()
    }
}
