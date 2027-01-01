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

/**
 * Current device position. On Android the native command shows the system
 * permission dialog, opens the location settings screen when GPS is off and
 * finds the position after the user returns. In the web build it uses the
 * browser geolocation API.
 */
export async function locate(): Promise<LocateOutcome> {
  if (hasTauri()) {
    try {
      const { invoke } = await import('@tauri-apps/api/core');
      const result = (await invoke('get_current_location')) as { lat: number; lon: number };
      if (
        result &&
        typeof result.lat === 'number' &&
        typeof result.lon === 'number' &&
        Number.isFinite(result.lat) &&
        Number.isFinite(result.lon)
      ) {
        return { ok: true, lat: result.lat, lon: result.lon };
      }
      return { ok: false, reason: 'error' };
    } catch (error) {
      const text = errorText(error).toLowerCase();
      if (text.includes('denied') || text.includes('permission')) {
        return { ok: false, reason: 'denied' };
      }
      if (text.includes('disabled')) return { ok: false, reason: 'disabled' };
      return { ok: false, reason: 'error' };
    }
  }
  if (typeof navigator === 'undefined' || !navigator.geolocation) {
    return { ok: false, reason: 'error' };
  }
  return await new Promise<LocateOutcome>((resolve) => {
    navigator.geolocation.getCurrentPosition(
      (position) => resolve({ ok: true, lat: position.coords.latitude, lon: position.coords.longitude }),
      (error) => {
        const lower = (error.message || '').toLowerCase();
        if (error.code === error.PERMISSION_DENIED) {
          resolve({ ok: false, reason: 'denied' });
        } else if (lower.includes('location') && lower.includes('disabled')) {
          resolve({ ok: false, reason: 'disabled' });
        } else {
          resolve({ ok: false, reason: 'error' });
        }
      },
      { enableHighAccuracy: true, timeout: 20000, maximumAge: 0 },
    );
  });
}
