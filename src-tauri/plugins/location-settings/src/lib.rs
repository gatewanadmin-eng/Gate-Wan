use tauri::plugin::{Builder, TauriPlugin};
use tauri::Runtime;

#[cfg(target_os = "android")]
use tauri::plugin::{PluginApi, PluginHandle};
#[cfg(target_os = "android")]
use tauri::{AppHandle, Manager};

#[cfg(target_os = "android")]
const ANDROID_IDENTIFIER: &str = "com.gatewan.locationsettings";
#[cfg(target_os = "android")]
const ANDROID_CLASS: &str = "LocationSettingsPlugin";

#[cfg(target_os = "android")]
pub struct LocationSettings<R: Runtime>(PluginHandle<R>);

/// Registers the Android plugin that opens the phone's location settings screen.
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
