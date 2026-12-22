package com.example.quick_budget

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject
import java.util.regex.Pattern

class PaymentNotificationListener : NotificationListenerService() {

    companion object {
        const val PREFS_NAME = "QuickBudgetDetectorPrefs"
        const val KEY_ENABLED = "auto_detect_enabled"
        const val KEY_PENDING_JSON = "pending_detected_expenses"

        // Matches "RM12.50", "RM 12", "MYR 25.00"
        private val AMOUNT_PATTERN: Pattern = Pattern.compile(
            "(?:RM|MYR)\\s*(\\d+(?:[.,]\\d{1,2})?)",
            Pattern.CASE_INSENSITIVE
        )

        // Common Malaysian bank & e-wallet package names
        private val PAYMENT_PACKAGES = setOf(
            "com.google.android.apps.walletnfcrel", // Google Wallet
            "my.com.tngdigital.ewallet",            // Touch 'n Go eWallet
            "com.grabtaxi.passenger",               // Grab / GrabPay
            "com.maybank2u.life",                   // Maybank MAE
            "com.cimb.octo",                        // CIMB Octo
            "com.transferwise.android",             // Wise
            "com.rhb.mobilebanking",                // RHB
            "com.publicbank.pbengage",              // Public Bank
            "com.hongleong.hlbconnect",             // Hong Leong Connect
            "com.bankislam.bimbmobile"              // Bank Islam
        )

        fun guessCategory(text: String): String {
            val lower = text.lowercase()
            return when {
                lower.contains("coffee") || lower.contains("zus") || lower.contains("starbucks") ||
                    lower.contains("latte") || lower.contains("kopi") || lower.contains("tealive") -> "coffee"
                lower.contains("petronas") || lower.contains("shell") || lower.contains("petron") ||
                    lower.contains("caltex") || lower.contains("fuel") || lower.contains("petrol") -> "fuel"
                lower.contains("grab") || lower.contains("rapid") || lower.contains("mrt") ||
                    lower.contains("lrt") || lower.contains("ktm") || lower.contains("toll") ||
                    lower.contains("parking") || lower.contains("tng rfid") -> "transport"
                lower.contains("food") || lower.contains("cafe") || lower.contains("restaurant") ||
                    lower.contains("kfc") || lower.contains("mcd") || lower.contains("mamak") ||
                    lower.contains("nasi") || lower.contains("bakery") || lower.contains("mart") -> "food"
                else -> "other"
            }
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        if (sbn == null) return

        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ENABLED, true)) return

        val pkg = sbn.packageName ?: return
        if (!PAYMENT_PACKAGES.contains(pkg)) return

        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty()
        val combined = "$title $text".trim()
        if (combined.isEmpty()) return

        // Only detect outgoing spending hints
        val lower = combined.lowercase()
        val looksLikePayment = lower.contains("paid") || lower.contains("payment") ||
            lower.contains("spent") || lower.contains("purchase") ||
            lower.contains("deducted") || lower.contains("charged") ||
            lower.contains("transfer") || lower.contains("transaction")
        if (!looksLikePayment) return

        val matcher = AMOUNT_PATTERN.matcher(combined)
        if (!matcher.find()) return

        val rawAmount = matcher.group(1)?.replace(",", "") ?: return
        val amount = rawAmount.toDoubleOrNull() ?: return
        if (amount <= 0.0) return

        val category = guessCategory(combined)
        val note = if (title.isNotBlank()) title.take(40) else "Auto-detected payment"

        val item = JSONObject().apply {
            put("amount", amount)
            put("category", category)
            put("note", note)
            put("source", pkg)
            put("timestamp", System.currentTimeMillis())
        }

        val current = prefs.getString(KEY_PENDING_JSON, "[]") ?: "[]"
        val array = try {
            JSONArray(current)
        } catch (_: Exception) {
            JSONArray()
        }
        array.put(item)
        prefs.edit().putString(KEY_PENDING_JSON, array.toString()).apply()
    }
}
