package ru.lampada.lampada

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Имена канала и методов повторяет notification_service.dart.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "ru.lampada.lampada/notifications",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openSettings" -> {
                    openNotificationSettings()
                    result.success(null)
                }
                "canAskAgain" -> result.success(canAskAgain())
                else -> result.notImplemented()
            }
        }
    }

    // Верно только после отказа: до первого запроса Android тоже отвечает false.
    private fun canAskAgain(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)

    private fun openNotificationSettings() {
        val details = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null),
        )
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            startActivity(details)
            return
        }
        try {
            startActivity(
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName),
            )
        } catch (_: ActivityNotFoundException) {
            startActivity(details)
        }
    }
}
