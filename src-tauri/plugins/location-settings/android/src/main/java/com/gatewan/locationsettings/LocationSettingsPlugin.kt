package com.gatewan.locationsettings

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.activity.result.ActivityResult
import androidx.core.content.ContextCompat
import app.tauri.annotation.ActivityCallback
import app.tauri.annotation.Command
import app.tauri.annotation.Permission
import app.tauri.annotation.PermissionCallback
import app.tauri.annotation.TauriPlugin
import app.tauri.plugin.Invoke
import app.tauri.plugin.JSObject
import app.tauri.plugin.Plugin

/**
 * Gets the phone's current location with the system permission dialog and
 * the system location (GPS) screen. Android does not let an app turn location
 * on by itself, so when GPS is off the plugin opens the location settings
 * screen automatically and continues as soon as the user comes back.
 */
@TauriPlugin(
  permissions = [
    Permission(
      strings = [
        Manifest.permission.ACCESS_FINE_LOCATION,
        Manifest.permission.ACCESS_COARSE_LOCATION
      ],
      alias = "location"
    )
  ]
)
class LocationSettingsPlugin(private val activity: Activity) : Plugin(activity) {
  private val handler = Handler(Looper.getMainLooper())
  private var pendingInvoke: Invoke? = null
  private var locationListener: LocationListener? = null
  private var timeoutRunnable: Runnable? = null
  private var openedSettings = false

  private fun locationManager(): LocationManager =
    activity.getSystemService(Context.LOCATION_SERVICE) as LocationManager

  private fun hasLocationPermission(): Boolean {
    val fine = ContextCompat.checkSelfPermission(activity, Manifest.permission.ACCESS_FINE_LOCATION)
    val coarse = ContextCompat.checkSelfPermission(activity, Manifest.permission.ACCESS_COARSE_LOCATION)
    return fine == PackageManager.PERMISSION_GRANTED || coarse == PackageManager.PERMISSION_GRANTED
  }

  private fun isLocationEnabled(): Boolean {
    val manager = locationManager()
    return if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P) {
      manager.isLocationEnabled
    } else {
      manager.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
        manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
    }
  }

  private fun cleanup() {
    locationListener?.let { listener ->
      try {
        locationManager().removeUpdates(listener)
      } catch (_: Exception) {
      }
    }
    locationListener = null
    timeoutRunnable?.let { handler.removeCallbacks(it) }
    timeoutRunnable = null
  }

  private fun finishWithError(invoke: Invoke, message: String) {
    cleanup()
    pendingInvoke = null
    openedSettings = false
    try {
      invoke.reject(message)
    } catch (_: Exception) {
    }
  }

  private fun finishWithLocation(invoke: Invoke, location: Location) {
    cleanup()
    pendingInvoke = null
    openedSettings = false
    val result = JSObject()
    result.put("lat", location.latitude)
    result.put("lon", location.longitude)
    invoke.resolve(result)
  }

  /** Kept for backwards compatibility: open the location settings screen directly. */
  @Command
  fun open(invoke: Invoke) {
    try {
      val intent = Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
      intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
      activity.runOnUiThread { activity.startActivity(intent) }
      invoke.resolve()
    } catch (error: Exception) {
      invoke.reject(error.message ?: "Could not open location settings")
    }
  }

  @Command
  fun getLocation(invoke: Invoke) {
    cleanup()
    if (pendingInvoke != null) {
      try {
        pendingInvoke?.reject("busy")
      } catch (_: Exception) {
      }
    }
    pendingInvoke = invoke
    openedSettings = false
    if (!hasLocationPermission()) {
      requestPermissionForAlias("location", invoke, "permissionResult")
      return
    }
    proceedAfterPermission(invoke)
  }

  @PermissionCallback
  fun permissionResult(invoke: Invoke) {
    if (pendingInvoke !== invoke) return
    if (!hasLocationPermission()) {
      finishWithError(invoke, "denied")
      return
    }
    proceedAfterPermission(invoke)
  }

  private fun proceedAfterPermission(invoke: Invoke) {
    if (!isLocationEnabled()) {
      if (!openedSettings) {
        openedSettings = true
        try {
          val intent = Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
          startActivityForResult(invoke, intent, "settingsResult")
        } catch (_: Exception) {
          finishWithError(invoke, "disabled")
        }
        return
      }
      finishWithError(invoke, "disabled")
      return
    }
    requestLocation(invoke)
  }

  @ActivityCallback
  fun settingsResult(invoke: Invoke, result: ActivityResult) {
    if (pendingInvoke !== invoke) return
    if (!hasLocationPermission()) {
      finishWithError(invoke, "denied")
      return
    }
    if (!isLocationEnabled()) {
      finishWithError(invoke, "disabled")
      return
    }
    requestLocation(invoke)
  }

  private fun requestLocation(invoke: Invoke) {
    val manager = locationManager()
    val providers = listOf(
      LocationManager.GPS_PROVIDER,
      LocationManager.NETWORK_PROVIDER
    ).filter { provider ->
      try {
        manager.isProviderEnabled(provider)
      } catch (_: Exception) {
        false
      }
    }

    // Use a very recent last known fix when one exists.
    var bestLast: Location? = null
    for (provider in providers + LocationManager.PASSIVE_PROVIDER) {
      try {
        val last = manager.getLastKnownLocation(provider)
        if (last != null && (bestLast == null || last.time > bestLast.time)) {
          bestLast = last
        }
      } catch (_: Exception) {
      }
    }
    if (bestLast != null && System.currentTimeMillis() - bestLast.time <= 30_000L) {
      finishWithLocation(invoke, bestLast)
      return
    }

    cleanup()
    val listener = object : LocationListener {
      override fun onLocationChanged(location: Location) {
        // Prefer a precise fix, but accept the first good fix quickly.
        if (pendingInvoke !== invoke) return
        finishWithLocation(invoke, location)
      }

      @Deprecated("Deprecated in Java")
      override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}

      override fun onProviderEnabled(provider: String) {}

      override fun onProviderDisabled(provider: String) {}
    }
    locationListener = listener
    var started = false
    for (provider in providers) {
      try {
        manager.requestLocationUpdates(
          provider,
          0L,
          0f,
          listener,
          Looper.getMainLooper()
        )
        started = true
      } catch (_: SecurityException) {
        finishWithError(invoke, "denied")
        return
      } catch (_: Exception) {
      }
    }
    if (!started) {
      if (bestLast != null && System.currentTimeMillis() - bestLast.time <= 10 * 60_000L) {
        finishWithLocation(invoke, bestLast)
      } else {
        finishWithError(invoke, "unavailable")
      }
      return
    }
    val runnable = Runnable {
      if (pendingInvoke !== invoke) return@Runnable
      val managerNow = locationManager()
      var fallback: Location? = bestLast
      for (provider in providers + LocationManager.PASSIVE_PROVIDER) {
        try {
          val last = managerNow.getLastKnownLocation(provider)
          if (last != null && (fallback == null || last.time > fallback.time)) {
            fallback = last
          }
        } catch (_: Exception) {
        }
      }
      if (fallback != null && System.currentTimeMillis() - fallback.time <= 10 * 60_000L) {
        finishWithLocation(invoke, fallback)
      } else {
        finishWithError(invoke, "unavailable")
      }
    }
    timeoutRunnable = runnable
    handler.postDelayed(runnable, 20_000L)
  }

}
