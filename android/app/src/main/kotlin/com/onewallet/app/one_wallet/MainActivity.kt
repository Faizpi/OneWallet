package com.onewallet.app.one_wallet

import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "com.onewallet.app/floating_bubble"
    private val notifChannelName = "com.onewallet.app/notification_capture"
    private var launchedFromBubble = false
    private var notifChannel: MethodChannel? = null

    private fun hasNotificationListenerPermission(): Boolean {
        val enabled = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners"
        ) ?: return false
        return enabled.contains("$packageName/")
    }

    override fun onDestroy() {
        TransactionNotificationListenerService.liveCallback = null
        super.onDestroy()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableTrueEdgeToEdge()
    }

    @Suppress("DEPRECATION")
    private fun enableTrueEdgeToEdge() {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isStatusBarContrastEnforced = false
            window.isNavigationBarContrastEnforced = false
        }

        val controller = WindowInsetsControllerCompat(window, window.decorView)
        controller.isAppearanceLightStatusBars = false
        controller.isAppearanceLightNavigationBars = false
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.getBooleanExtra("launched_from_bubble", false)) {
            launchedFromBubble = true
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (intent?.getBooleanExtra("launched_from_bubble", false) == true) {
            launchedFromBubble = true
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasOverlayPermission" -> {
                        val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Settings.canDrawOverlays(this)
                        } else {
                            true
                        }
                        result.success(allowed)
                    }

                    "requestOverlayPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                            !Settings.canDrawOverlays(this)
                        ) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                        }
                        result.success(null)
                    }

                    "startBubble" -> {
                        val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Settings.canDrawOverlays(this)
                        } else {
                            true
                        }
                        if (!allowed) {
                            result.success(false)
                        } else {
                            val serviceIntent = Intent(this, FloatingBubbleService::class.java)
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(serviceIntent)
                            } else {
                                startService(serviceIntent)
                            }
                            result.success(true)
                        }
                    }

                    "stopBubble" -> {
                        stopService(Intent(this, FloatingBubbleService::class.java))
                        result.success(true)
                    }

                    "isRunning" -> {
                        result.success(FloatingBubbleService.isRunning)
                    }

                    "consumeLaunchedFromBubble" -> {
                        val flag = launchedFromBubble
                        launchedFromBubble = false
                        result.success(flag)
                    }

                    else -> result.notImplemented()
                }
            }

        val captureChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            notifChannelName
        )
        notifChannel = captureChannel

        TransactionNotificationListenerService.liveCallback = { payload ->
            runOnUiThread {
                notifChannel?.invokeMethod("onNotificationPosted", payload)
            }
        }

        captureChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasPermission" -> {
                    result.success(hasNotificationListenerPermission())
                }

                "openSettings" -> {
                    val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                    result.success(null)
                }

                "setEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    TransactionNotificationListenerService.setEnabled(applicationContext, enabled)
                    result.success(enabled && hasNotificationListenerPermission())
                }

                "consumePending" -> {
                    val pending = TransactionNotificationListenerService.consumePending(applicationContext)
                    result.success(pending)
                }

                else -> result.notImplemented()
            }
        }
    }
}
