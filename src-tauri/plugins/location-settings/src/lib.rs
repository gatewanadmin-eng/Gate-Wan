use tauri::plugin::{Builder, TauriPlugin};
use tauri::{AppHandle, Runtime};

#[cfg(target_os = "android")]
use tauri::plugin::PluginHandle;
#[cfg(target_os = "android")]
use tauri::Manager;

#[cfg(target_os = "android")]
const ANDROID_IDENTIFIER: &str = "com.gatewan.locationsettings";
#[cfg(target_os = "android")]
const ANDROID_CLASS: &str = "LocationSettingsPlugin";

#[cfg(target_os = "android")]
pub struct LocationSettings<R: Runtime>(PluginHandle<R>);

/// Registers the Android plugin that gets the current location and opens the
/// phone's location settings screen when GPS is off.
pub fn init<R: Runtime>() -> TauriPlugin<R> {
    Builder::new("location-settings")
        .setup(|app, api| {
            #[cfg(target_os = "android")]
            {
                let handle =
                    api.register_android_plugin(ANDROID_IDENTIFIER, ANDROID_CLASS)?;
                app.manage(LocationSettings(handle));
            }
            #[cfg(not(target_os = "android"))]
            {
                let _ = (app, &api);
            }
            Ok(())
        })
        .build()
}

/// Gets the current device location. Returns `{ "lat": f64, "lon": f64 }`.
/// On Android this asks for the location permission and opens the location
/// settings screen when GPS is off.
pub fn get_location<R: Runtime>(app: &AppHandle<R>) -> Result<serde_json::Value, String> {
    #[cfg(target_os = "android")]
    {
        let state = app.state::<LocationSettings<R>>();
        let value = state
            .0
            .run_mobile_plugin::<serde_json::Value>("getLocation", ())
            .map_err(|e| e.to_string())?;
        Ok(value)
    }
    #[cfg(not(target_os = "android"))]
    {
        let _ = app;
        Err("unsupported".to_string())
    }
}

/// Opens the phone's location (GPS) settings screen. Does nothing on other platforms.
pub fn open<R: Runtime>(app: &AppHandle<R>) -> Result<(), String> {
    #[cfg(target_os = "android")]
    {
        let state = app.state::<LocationSettings<R>>();
        state
            .0
            .run_mobile_plugin::<serde_json::Value>("open", ())
            .map_err(|e| e.to_string())?;
    }
    #[cfg(not(target_os = "android"))]
    {
        let _ = app;
    }
    Ok(())
}
