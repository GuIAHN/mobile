package com.guiahn.automotriz

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

internal interface MetaAppEventsIntegration {
    fun prepareMetaAppEvents()
    fun recordMetaAppFirstOpen(appId: String?, clientToken: String?): Boolean
}

class MainActivity : FlutterActivity() {
    private var metaAppEventsChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Register the SDK before the first activity resume, but never from a
        // background service that happened to start the application process.
        (application as? MetaAppEventsIntegration)?.prepareMetaAppEvents()
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val integration = application as? MetaAppEventsIntegration ?: return
        metaAppEventsChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.guiahn.automotriz/meta_app_events_test",
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> result.success(
                        integration.recordMetaAppFirstOpen(call.argument("appId"), call.argument("clientToken")),
                    )
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        metaAppEventsChannel?.setMethodCallHandler(null)
        metaAppEventsChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
