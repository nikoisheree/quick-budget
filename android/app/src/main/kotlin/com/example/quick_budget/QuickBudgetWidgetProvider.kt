package com.example.quick_budget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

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
        val remaining = widgetData.getString("remaining", "50") ?: "50"
        val budget = widgetData.getString("budget", "50") ?: "50"
        val spent = widgetData.getString("spent", "0") ?: "0"
        val progress = widgetData.getInt("progress", 0)
        val isOver = widgetData.getBoolean("is_over", false)

        val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 110)
        val isWide = minWidth >= 220

        views.setTextViewText(R.id.widget_title, if (isOver) "Over budget" else "Left today")
        views.setTextViewText(R.id.widget_remaining, "$currency$remaining")
        views.setTextColor(
            R.id.widget_remaining,
            if (isOver) Color.parseColor("#B3261E") else Color.parseColor("#0B6E4F")
        )
        views.setProgressBar(R.id.widget_progress, 100, progress.coerceIn(0, 100), false)

        views.setViewVisibility(R.id.widget_summary_row, if (isWide) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.widget_spent, "Spent $currency$spent")
        views.setTextViewText(R.id.widget_budget, "Budget $currency$budget")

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
