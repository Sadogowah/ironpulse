package com.ironpulse.ironpulse

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class IronPulseWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val open = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        appWidgetIds.forEach { id ->
            val v = RemoteViews(context.packageName, R.layout.ironpulse_widget).apply {
                setTextViewText(R.id.streak, "\uD83D\uDD25 ${widgetData.getString("streak", "0")} day streak")
                setTextViewText(R.id.next, "Next: ${widgetData.getString("next", "Empty workout")}")
                setTextViewText(R.id.week, widgetData.getString("week", "0/4"))
                setProgressBar(R.id.ring, 100, widgetData.getString("pct", "0")?.toIntOrNull() ?: 0, false)
                setOnClickPendingIntent(R.id.root, open)
            }
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}
