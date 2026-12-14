package com.onewallet.app.one_wallet

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

class TransactionNotificationListenerService : NotificationListenerService() {

    companion object {
        private const val PREFS_NAME = "one_wallet_notif_capture"
        private const val KEY_ENABLED = "enabled"
        private const val KEY_PENDING = "pending_queue"
        private const val MAX_PENDING = 50

        private val MONITORED_PACKAGES = mapOf(
            "com.bca" to "BCA mobile",
            "com.bca.mybca.omni.android" to "myBCA",
            "id.bmri.livin" to "Livin' by Mandiri",
            "id.co.bri.brimo" to "BRImo",
            "src.com.bni" to "BNI Mobile",
            "id.bni.wondr" to "wondr by BNI",
            "com.bsm.activity2" to "BSI Mobile",
            "id.co.bankbsi.superapp" to "BYOND by BSI",
            "com.gojek.app" to "GoPay",
            "com.gojek.gopay" to "GoPay",
            "id.dana" to "DANA",
            "ovo.id" to "OVO",
            "com.shopee.id" to "ShopeePay",
            "com.shopeepay.id" to "ShopeePay",
            "id.co.bankbkemobile.digitalbank" to "SeaBank",
            "com.bcadigital.blu" to "blu by BCA",
            "com.jago.digitalBanking" to "Bank Jago",
            "com.bibit.bibitid" to "Bibit",
            "id.co.cimbniaga.mobile.android" to "OCTO Mobile",
        )

        @Volatile
        var liveCallback: ((Map<String, Any>) -> Unit)? = null

        private var lastSignature: String = ""
        private var lastTimestampMs: Long = 0L

        fun isEnabled(context: Context): Boolean {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return prefs.getBoolean(KEY_ENABLED, false)
        }

        fun setEnabled(context: Context, enabled: Boolean) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putBoolean(KEY_ENABLED, enabled).apply()
        }

        fun enqueuePending(context: Context, payload: Map<String, Any>) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val existingRaw = prefs.getString(KEY_PENDING, "[]") ?: "[]"
            val arr = try {
                JSONArray(existingRaw)
            } catch (_: Exception) {
                JSONArray()
            }
            val obj = JSONObject()
            payload.forEach { (k, v) -> obj.put(k, v) }
            arr.put(obj)

            val trimmed = JSONArray()
            val start = if (arr.length() > MAX_PENDING) arr.length() - MAX_PENDING else 0
            for (i in start until arr.length()) {
                trimmed.put(arr.get(i))
            }
            prefs.edit().putString(KEY_PENDING, trimmed.toString()).apply()
        }

        fun consumePending(context: Context): List<Map<String, Any>> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_PENDING, "[]") ?: "[]"
            prefs.edit().putString(KEY_PENDING, "[]").apply()

            val result = mutableListOf<Map<String, Any>>()
            try {
                val arr = JSONArray(raw)
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    result.add(
                        mapOf(
                            "packageName" to obj.optString("packageName", ""),
                            "appName" to obj.optString("appName", ""),
                            "title" to obj.optString("title", ""),
                            "body" to obj.optString("body", ""),
                            "timestamp" to obj.optLong("timestamp", System.currentTimeMillis()),
                        )
                    )
                }
            } catch (_: Exception) {
            }
            return result
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        if (!isEnabled(applicationContext)) return

        val pkg = sbn.packageName ?: return
        if (pkg == applicationContext.packageName) return

        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim().orEmpty()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim().orEmpty()
        val body = if (bigText.length >= text.length && bigText.isNotEmpty()) bigText else text
        if (title.isEmpty() && body.isEmpty()) return

        val combined = "$title $body"
        val isMonitoredApp = MONITORED_PACKAGES.containsKey(pkg)
        val hasCurrency = combined.contains("Rp", ignoreCase = true) ||
            combined.contains("IDR", ignoreCase = true)

        if (!isMonitoredApp && !hasCurrency) return

        val now = System.currentTimeMillis()
        val signature = "$pkg|$title|$body"
        if (signature == lastSignature && (now - lastTimestampMs) < 8000L) {
            return
        }
        lastSignature = signature
        lastTimestampMs = now

        val appName = MONITORED_PACKAGES[pkg] ?: pkg.substringAfterLast('.').replaceFirstChar { it.uppercase() }
        val payload = mapOf<String, Any>(
            "packageName" to pkg,
            "appName" to appName,
            "title" to title,
            "body" to body,
            "timestamp" to now,
        )

        val callback = liveCallback
        if (callback != null) {
            callback.invoke(payload)
        } else {
            enqueuePending(applicationContext, payload)
        }
    }
}
