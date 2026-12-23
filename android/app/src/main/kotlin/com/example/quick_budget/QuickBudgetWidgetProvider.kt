package com.example.quick_budget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class QuickBudgetWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val options = appWidgetManager.getAppWidgetOptions(widgetId)
            updateAppWidget(context, appWidgetManager, widgetId, widgetData, options)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        val widgetData = context.getSharedPreferences(
            "HomeWidgetPreferences",
            Context.MODE_PRIVATE
        )
        updateAppWidget(context, appWidgetManager, appWidgetId, widgetData, newOptions)
    }

    private fun updateAppWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        widgetId: Int,
        widgetData: SharedPreferences,
        options: Bundle
    ) {
        val views = RemoteViews(context.packageName, R.layout.quick_budget_widget)

        val currency = widgetData.getString("currency", "RM") ?: "RM"
        val budget = widgetData.getString("budget", "50") ?: "50"
        val lastUpdatedDay = widgetData.getString("last_updated_day", "") ?: ""
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val isStaleDay = lastUpdatedDay.isNotEmpty() && lastUpdatedDay < today

        val remaining = if (isStaleDay) budget else (widgetData.getString("remaining", budget) ?: budget)
        val spent = if (isStaleDay) "0" else (widgetData.getString("spent", "0") ?: "0")
        val progress = if (isStaleDay) 0 else widgetData.getInt("progress", 0)
        val isOver = if (isStaleDay) false else widgetData.getBoolean("is_over", false)
        val paceLabel = if (isStaleDay) "On Track" else (widgetData.getString("pace_label", "On Track") ?: "On Track")
        val streak = widgetData.getInt("streak", 0)
        val moodEmoji = if (isStaleDay) "😎" else (widgetData.getString("mood_emoji", "😎") ?: "😎")
        val blurBalances = widgetData.getBoolean("blur_balances", false)

        val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 110)
        val isWide = minWidth >= 220

        val masked = "••••"
        val displayRemaining = if (blurBalances) masked else "$currency$remaining"
        val displaySpent = if (blurBalances) "Spent $masked" else "Spent $currency$spent"
        val displayBudget = if (blurBalances) "Budget $masked" else "Budget $currency$budget"

        val accentColor = context.getColor(R.color.widget_accent)
        val errorColor = context.getColor(R.color.widget_error)
        val amberColor = 0xFFEF6C00.toInt()
        val paceColor = when {
            isOver || paceLabel.equals("Over", ignoreCase = true) -> errorColor
            paceLabel.equals("Tight", ignoreCase = true) -> amberColor
            else -> accentColor
        }

        views.setTextViewText(R.id.widget_title, if (isOver) "Over budget" else "Left today")
        views.setTextViewText(R.id.widget_pace, paceLabel)
        views.setTextColor(R.id.widget_pace, paceColor)

        if (streak > 0) {
            views.setViewVisibility(R.id.widget_streak, View.VISIBLE)
            views.setTextViewText(R.id.widget_streak, "🔥 $streak")
        } else {
            views.setViewVisibility(R.id.widget_streak, View.GONE)
        }

        views.setTextViewText(R.id.widget_remaining, displayRemaining)
        views.setTextColor(R.id.widget_remaining, if (isOver) errorColor else accentColor)
        views.setTextViewText(R.id.widget_mood, moodEmoji)
        views.setProgressBar(R.id.widget_progress, 100, progress.coerceIn(0, 100), false)

        views.setViewVisibility(R.id.widget_summary_row, if (isWide) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.widget_spent, displaySpent)
        views.setTextViewText(R.id.widget_budget, displayBudget)

        // Tap anywhere on the card to open Quick Budget
        val openAppIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java
        )
        views.setOnClickPendingIntent(R.id.widget_root, openAppIntent)

        // Tap + button to open directly into the Quick Add sheet
        val quickAddIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("quickbudget://add")
        )
        views.setOnClickPendingIntent(R.id.widget_add_btn, quickAddIntent)

        appWidgetManager.updateAppWidget(widgetId, views)
    }
}
