export type LockStatus = 'available' | 'unavailable' | 'simulated';

function isTauri(): boolean {
  const tauri = (window as unknown as { __TAURI__?: unknown }).__TAURI__;
  return Boolean(tauri);
}

export function isSimulatedBuild(): boolean {
  return !isTauri();
}

export async function getLockStatus(): Promise<LockStatus> {
  if (isSimulatedBuild()) return 'simulated';
  try {
    const available = await PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable();
    return available ? 'available' : 'unavailable';
  } catch {
    return 'unavailable';
  }
}

export async function verifyDeviceLock(): Promise<boolean> {
  if (isSimulatedBuild()) {
    // The web test build simulates the device lock.
    return true;
  }
  try {
    const challenge = new Uint8Array(32);
    crypto.getRandomValues(challenge);
    const credential = await navigator.credentials.get({
      publicKey: {
        challenge,
        rpId: window.location.hostname || 'localhost',
        userVerification: 'required',
        timeout: 60000,
        allowCredentials: [],
      },
    });
    return Boolean(credential);
  } catch {
    return false;
  }
}
