export type LocateOutcome =
  | { ok: true; lat: number; lon: number }
  | { ok: false; reason: 'denied' | 'disabled' | 'error' };

function hasTauri(): boolean {
  const tauri = (window as unknown as { __TAURI__?: { core?: { invoke?: unknown } } }).__TAURI__;
  return typeof tauri?.core?.invoke === 'function';
}

function errorText(error: unknown): string {
  if (typeof error === 'string') return error;
  if (error && typeof error === 'object' && 'message' in error) {
    return String((error as { message?: unknown }).message ?? '');
  }
  return '';
}

function isLocationDisabledError(text: string): boolean {
  const lower = text.toLowerCase();
  return (
    lower.includes('location services are disabled') ||
    lower.includes('location disabled') ||
    lower.includes('location is disabled')
  );
}

/**
 * Opens the phone's location (GPS) settings screen. Android does not let an app
 * turn location on by itself, so the user turns the switch on there.
 * Returns false when the screen could not be opened (for example in the web build).
 */
export async function openLocationSettings(): Promise<boolean> {
  if (!hasTauri()) return false;
  try {
    const { invoke } = await import('@tauri-apps/api/core');
    await invoke('open_location_settings');
    return true;
  } catch {
    return false;
  }
}

/**
 * Current device position. Uses the native Tauri geolocation plugin on devices
 * and the browser geolocation API in the web test build.
 */
export async function locate(): Promise<LocateOutcome> {
  if (hasTauri()) {
    try {
      const geo = await import('@tauri-apps/plugin-geolocation');
      let permissions = await geo.checkPermissions();
      if (permissions.location !== 'granted') {
        // Always ask the system for location permission. Android shows its own
        // permission dialog so the user never has to open settings by hand.
        permissions = await geo.requestPermissions(['location']);
      }
      if (permissions.location !== 'granted') return { ok: false, reason: 'denied' };
      const position = await geo.getCurrentPosition({
        enableHighAccuracy: true,
        timeout: 15000,
        maximumAge: 0,
      });
      return { ok: true, lat: position.coords.latitude, lon: position.coords.longitude };
    } catch (error) {
      const text = errorText(error);
      if (isLocationDisabledError(text)) return { ok: false, reason: 'disabled' };
      const lower = text.toLowerCase();
      if (lower.includes('permission') || lower.includes('denied')) {
        return { ok: false, reason: 'denied' };
      }
      // Unexpected plugin error: fall back to the browser API below.
    }
  }
  if (typeof navigator === 'undefined' || !navigator.geolocation) {
    return { ok: false, reason: 'error' };
  }
  return await new Promise<LocateOutcome>((resolve) => {
    navigator.geolocation.getCurrentPosition(
      (position) => resolve({ ok: true, lat: position.coords.latitude, lon: position.coords.longitude }),
      (error) =>
        resolve({ ok: false, reason: error.code === error.PERMISSION_DENIED ? 'denied' : 'error' }),
      { enableHighAccuracy: true, timeout: 15000, maximumAge: 0 },
    );
  });
}
