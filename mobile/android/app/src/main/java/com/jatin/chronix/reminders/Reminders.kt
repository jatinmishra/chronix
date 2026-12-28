package com.jatin.chronix.reminders

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.jatin.chronix.MainActivity
import com.jatin.chronix.R
import com.jatin.chronix.data.Cache
import com.jatin.chronix.data.TokenStore
import com.jatin.chronix.data.Event
import com.jatin.chronix.data.Prefs
import com.jatin.chronix.data.inChosenLanguage
import com.jatin.chronix.domain.start
import java.time.Instant
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle

private const val CHANNEL = "reminders"

/** Local notifications before upcoming events. */
object Reminders {
    /** Android allows an app a few hundred alarms; the soonest ones are enough. */
    private const val LIMIT = 60

    fun cancelAll(context: Context) {
        val state = context.getSharedPreferences("reminders", Context.MODE_PRIVATE)
        val alarms = context.getSystemService(AlarmManager::class.java)
        state.getStringSet("scheduled", emptySet()).orEmpty().forEach { id ->
            alarms.cancel(pending(context, id, null, 0))
        }
        state.edit().remove("scheduled").apply()
        NotificationManagerCompat.from(context).cancelAll()
    }

    /** Replaces every pending reminder with one for each upcoming event. */
    fun reschedule(context: Context, events: List<Event>) {
        val state = context.getSharedPreferences("reminders", Context.MODE_PRIVATE)
        val alarms = context.getSystemService(AlarmManager::class.java)
        state.getStringSet("scheduled", emptySet()).orEmpty().forEach { id ->
            alarms.cancel(pending(context, id, null, 0))
        }
        val settings = Prefs(context).load()
        if (!settings.reminders) {
            state.edit().remove("scheduled").apply()
            return
        }
        val lead = settings.reminderMinutes * 60L
        val now = Instant.now()
        val due = events.filter { it.start.minusSeconds(lead) > now }.sortedBy { it.start }.take(LIMIT)
        for (event in due) {
            val at = event.start.minusSeconds(lead).toEpochMilli()
            val intent = pending(context, event.id, event.name, event.start.toEpochMilli())
            val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()
            if (exact) alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
            else alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        }
        state.edit().putStringSet("scheduled", due.map { it.id }.toSet()).apply()
    }

    private fun pending(context: Context, id: String, title: String?, start: Long): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java)
            // The data URI tells one event's alarm from another's.
            .setData(Uri.parse("chronix://reminder/$id"))
            .putExtra("title", title)
            .putExtra("start", start)
        return PendingIntent.getBroadcast(
            context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val allowed = Build.VERSION.SDK_INT < 33 ||
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        if (!allowed) return
        val localized = context.inChosenLanguage()
        val zone = Prefs(context).load().zone
        val time = DateTimeFormatter.ofLocalizedTime(FormatStyle.SHORT)
            .withLocale(localized.resources.configuration.locales[0])
            .format(Instant.ofEpochMilli(intent.getLongExtra("start", 0)).atZone(zone))

        context.getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(CHANNEL, localized.getString(R.string.event_reminders), NotificationManager.IMPORTANCE_HIGH)
        )
        val open = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(intent.getStringExtra("title") ?: localized.getString(R.string.untitled_event))
            .setContentText(localized.getString(R.string.starts_at, time))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        NotificationManagerCompat.from(context).notify(intent.data?.lastPathSegment, 0, notification)
    }
}

/** Alarms are lost on restart and app update, so they are set again from the saved events. */
class RescheduleReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED && intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        if (TokenStore(context).read() == null) return
        Reminders.reschedule(context, Cache(context).events())
    }
}
