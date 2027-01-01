package com.gatewan.locationsettings

import android.app.Activity
import android.content.Intent
import android.provider.Settings
import app.tauri.annotation.Command
import app.tauri.annotation.TauriPlugin
import app.tauri.plugin.Invoke
import app.tauri.plugin.Plugin

/**
 * Opens the phone's location (GPS) settings screen. Android does not let an app
 * turn location on by itself, so the app opens this screen and the user turns
 * the switch on there.
 */
@TauriPlugin
class LocationSettingsPlugin(private val activity: Activity) : Plugin(activity) {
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
}
