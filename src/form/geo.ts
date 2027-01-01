export type LocateOutcome =
  | { ok: true; lat: number; lon: number }
  | { ok: false; reason: 'denied' | 'error' };

function hasTauri(): boolean {
  const tauri = (window as unknown as { __TAURI__?: { core?: { invoke?: unknown } } }).__TAURI__;
  return typeof tauri?.core?.invoke === 'function';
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
      if (permissions.location === 'prompt' || permissions.location === 'prompt-with-rationale') {
        permissions = await geo.requestPermissions(['location']);
      }
      if (permissions.location !== 'granted') return { ok: false, reason: 'denied' };
      const position = await geo.getCurrentPosition({
        enableHighAccuracy: true,
        timeout: 15000,
        maximumAge: 0,
      });
      return { ok: true, lat: position.coords.latitude, lon: position.coords.longitude };
    } catch {
      // Fall back to the browser API below.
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
