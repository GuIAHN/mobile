package com.guiahn.automotriz

import android.app.Application
import android.content.pm.PackageManager
import android.util.Log
import com.facebook.FacebookSdk
import com.facebook.LoggingBehavior
import com.facebook.appevents.AppEventsConstants
import com.facebook.appevents.AppEventsLogger

internal class MetaAppEventsApplication : Application(), MetaAppEventsIntegration {
    private data class Configuration(val appId: String, val clientToken: String, val production: Boolean)

    private var activeConfiguration: Configuration? = null

    @Suppress("DEPRECATION") // Explicit initialization is needed because the SDK provider is removed.
    override fun prepareMetaAppEvents() {
        if (activeConfiguration != null) return

        try {
            val metadata = packageManager.getApplicationInfo(packageName, PackageManager.GET_META_DATA).metaData
            if (metadata?.getBoolean("com.guiahn.meta.events.enabled") != true) return

            val appId = metadata.getString("com.guiahn.meta.events.app_id").orEmpty().removePrefix("fb")
            val clientToken = metadata.getString("com.guiahn.meta.events.client_token").orEmpty().removePrefix("client-")
            if (!appId.matches(Regex("[0-9]+")) || clientToken.isBlank()) return

            FacebookSdk.setApplicationId(appId)
            FacebookSdk.setClientToken(clientToken)
            // Local diagnostics only; never enable SDK access-token or raw-response logging.
            if (metadata.getBoolean("com.guiahn.meta.events.diagnostics")) {
                FacebookSdk.setIsDebugEnabled(true)
                FacebookSdk.addLoggingBehavior(LoggingBehavior.APP_EVENTS)
                FacebookSdk.addLoggingBehavior(LoggingBehavior.DEVELOPER_ERRORS)
            }
            FacebookSdk.sdkInitialize(this)
            FacebookSdk.fullyInitialize()
            // The SDK handles the actual, deduplicated install. Its automatic session event
            // is off; the first Flutter frame records the standard activation explicitly.
            AppEventsLogger.activateApp(this)
            activeConfiguration = Configuration(
                appId, clientToken, metadata.getBoolean("com.guiahn.meta.events.production"),
            )
        } catch (_: Exception) {
            // Never print tokens or prevent normal app startup if this integration fails.
            Log.w("MetaAppEvents", "Meta App Events SDK initialization did not complete.")
        }
    }

    override fun recordMetaAppFirstOpen(appId: String?, clientToken: String?): Boolean {
        val (id, token, production) = activeConfiguration ?: return false
        if (production) {
            if (appId != null || clientToken != null) return false
        } else if (id != appId || token != clientToken) {
            return false
        }

        val prefs = getSharedPreferences(
            if (production) "guia_meta_events" else "guia_meta_events_test", MODE_PRIVATE,
        )
        val key = "first_open_$id"
        if (prefs.getBoolean(key, false)) return true

        return try {
            val logger = AppEventsLogger.newLogger(this, id)
            // Record Meta's standard activation once, when the app actually renders its first frame.
            // Do not enable broader automatic event collection just to get this one event.
            logger.logEvent(AppEventsConstants.EVENT_NAME_ACTIVATED_APP)
            logger.flush()
            prefs.edit().putBoolean(key, true).apply()
            true
        } catch (_: Exception) {
            Log.w("MetaAppEvents", "Meta App Events first-open event could not be queued.")
            false
        }
    }
}
