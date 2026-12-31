export type LockStatus = 'available' | 'unavailable' | 'simulated';

const CRED_KEY = 'gw_device_cred';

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

function loadCredId(): string | null {
  try {
    return window.localStorage.getItem(CRED_KEY);
  } catch {
    return null;
  }
}

function saveCredId(id: string): void {
  try {
    window.localStorage.setItem(CRED_KEY, id);
  } catch {
    // ignore
  }
}

function base64UrlToBuffer(value: string): ArrayBuffer {
  const pad = '='.repeat((4 - (value.length % 4)) % 4);
  const b64 = (value + pad).replace(/-/g, '+').replace(/_/g, '/');
  const raw = atob(b64);
  const buf = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) buf[i] = raw.charCodeAt(i);
  return buf.buffer;
}

function bufferToBase64Url(buf: ArrayBuffer): string {
  const bytes = new Uint8Array(buf);
  let s = '';
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

export async function verifyDeviceLock(): Promise<boolean> {
  if (isSimulatedBuild()) {
    return true;
  }
  try {
    const stored = loadCredId();
    if (stored) {
      const challenge = new Uint8Array(32);
      crypto.getRandomValues(challenge);
      const credential = await navigator.credentials.get({
        publicKey: {
          challenge,
          rpId: window.location.hostname || 'localhost',
          userVerification: 'required',
          timeout: 60000,
          allowCredentials: [{ type: 'public-key', id: base64UrlToBuffer(stored) }],
        },
      });
      return Boolean(credential);
    }
    // First run: create a credential.
    const challenge = new Uint8Array(32);
    crypto.getRandomValues(challenge);
    const userId = new Uint8Array(16);
    crypto.getRandomValues(userId);
    const credential = (await navigator.credentials.create({
      publicKey: {
        challenge,
        rp: { name: 'Gate Wan', id: window.location.hostname || 'localhost' },
        user: { id: userId, name: 'gatewan-user', displayName: 'Gate Wan' },
        pubKeyCredParams: [{ type: 'public-key', alg: -7 }, { type: 'public-key', alg: -257 }],
        authenticatorSelection: { userVerification: 'required', residentKey: 'preferred' },
        timeout: 60000,
      },
    })) as PublicKeyCredential | null;
    if (credential) {
      saveCredId(bufferToBase64Url(credential.rawId));
      return true;
    }
    return false;
  } catch {
    return false;
  }
}