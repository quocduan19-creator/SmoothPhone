package com.smoothphone.ai

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.PowerManager
import android.os.StatFs
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.RandomAccessFile

/**
 * Real device metrics for SmoothPhone AI.
 *
 * Only public, permission-free Android APIs are used. Anything the OS does not
 * expose is returned as null (never estimated). This code never kills other
 * apps and never deletes anything outside this app's own cache directory.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "smoothphone/device"
    private var lastCpuTotal: Long? = null
    private var lastCpuIdle: Long? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "getSnapshot" -> result.success(snapshot())
                        "clearOwnCache" -> result.success(clearOwnCache())
                        "openSettings" -> {
                            val target = call.argument<String>("target") ?: "app"
                            result.success(openSettings(target))
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("NATIVE_ERROR", e.message, null)
                }
            }
    }

    private fun snapshot(): Map<String, Any?> {
        val map = HashMap<String, Any?>()
        map["deviceName"] = "${Build.MANUFACTURER.replaceFirstChar { it.uppercase() }} ${Build.MODEL}"
        map["osName"] = "Android"
        map["osVersion"] = "${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})"
        map["cpuCores"] = Runtime.getRuntime().availableProcessors()

        // RAM: ActivityManager.MemoryInfo is public and needs no permission.
        val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val mi = ActivityManager.MemoryInfo()
        am.getMemoryInfo(mi)
        map["ramTotalBytes"] = mi.totalMem
        map["ramAvailableBytes"] = mi.availMem
        map["lowMemory"] = mi.lowMemory

        // Storage of the user data partition.
        try {
            val stat = StatFs(Environment.getDataDirectory().path)
            map["storageTotalBytes"] = stat.totalBytes
            map["storageFreeBytes"] = stat.availableBytes
        } catch (_: Exception) {
        }
        map["appCacheBytes"] = dirSize(cacheDir) + (externalCacheDir?.let { dirSize(it) } ?: 0L)

        // Battery via the sticky broadcast (no permission, no receiver needed).
        val b = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        if (b != null) {
            val level = b.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
            val scale = b.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
            if (level >= 0 && scale > 0) map["batteryLevel"] = (level * 100) / scale
            val status = b.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
            map["batteryCharging"] = status == BatteryManager.BATTERY_STATUS_CHARGING ||
                status == BatteryManager.BATTERY_STATUS_FULL
            val temp = b.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, Int.MIN_VALUE)
            if (temp != Int.MIN_VALUE) map["batteryTemperatureC"] = temp / 10.0
            map["batteryHealth"] = when (b.getIntExtra(BatteryManager.EXTRA_HEALTH, -1)) {
                BatteryManager.BATTERY_HEALTH_GOOD -> "good"
                BatteryManager.BATTERY_HEALTH_OVERHEAT -> "overheat"
                BatteryManager.BATTERY_HEALTH_DEAD -> "dead"
                BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE -> "over_voltage"
                BatteryManager.BATTERY_HEALTH_COLD -> "cold"
                BatteryManager.BATTERY_HEALTH_UNSPECIFIED_FAILURE -> "failure"
                else -> null
            }
        }

        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        map["lowPowerMode"] = pm.isPowerSaveMode
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            map["thermalState"] = when (pm.currentThermalStatus) {
                PowerManager.THERMAL_STATUS_NONE -> "nominal"
                PowerManager.THERMAL_STATUS_LIGHT -> "fair"
                PowerManager.THERMAL_STATUS_MODERATE -> "fair"
                PowerManager.THERMAL_STATUS_SEVERE -> "serious"
                else -> "critical"
            }
        }

        map["cpuUsagePercent"] = readCpuUsage()
        return map
    }

    /**
     * System-wide CPU usage from /proc/stat. Android 8+ blocks this file for
     * normal apps on most devices; in that case we return null (unavailable).
     */
    private fun readCpuUsage(): Double? {
        return try {
            RandomAccessFile("/proc/stat", "r").use { f ->
                val parts = f.readLine().trim().split(Regex("\\s+"))
                if (parts.size < 8 || parts[0] != "cpu") return null
                val v = parts.drop(1).take(8).map { it.toLong() }
                val idle = v[3] + v[4]
                val total = v.sum()
                val pt = lastCpuTotal
                val pi = lastCpuIdle
                lastCpuTotal = total
                lastCpuIdle = idle
                if (pt == null || pi == null || total <= pt) return null
                val dTotal = (total - pt).toDouble()
                val dIdle = (idle - pi).toDouble()
                ((dTotal - dIdle) / dTotal * 100.0).coerceIn(0.0, 100.0)
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun dirSize(dir: File?): Long {
        if (dir == null || !dir.exists()) return 0L
        return dir.walkTopDown().filter { it.isFile }.sumOf { it.length() }
    }

    /** Deletes only this app's own cache. Returns bytes freed. */
    private fun clearOwnCache(): Long {
        val before = dirSize(cacheDir) + (externalCacheDir?.let { dirSize(it) } ?: 0L)
        cacheDir.deleteRecursively()
        externalCacheDir?.deleteRecursively()
        cacheDir.mkdirs()
        return before
    }

    private fun openSettings(target: String): Boolean {
        val intent = when (target) {
            "battery" -> Intent(Settings.ACTION_BATTERY_SAVER_SETTINGS)
            "storage" -> Intent(Settings.ACTION_INTERNAL_STORAGE_SETTINGS)
            "developer" -> Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS)
            else -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(Uri.fromParts("package", packageName, null))
        }
        return try {
            startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            true
        } catch (_: Exception) {
            false
        }
    }
}
