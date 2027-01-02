import type { Page1Form, Page2Form, Page4Form, Page5Form, Page6Form, Page7Form, Page8Form, Page9Form } from './validation';

export interface RegistrationDraft {
  page1: Page1Form;
  page2: Page2Form;
  page4: Page4Form;
  page5: Page5Form;
  page6: Page6Form;
  page7: Page7Form;
  page8: Page8Form;
  page9: Page9Form;
}

const STORAGE_KEY = 'gatewan.registrationDraft';

function tauriInvoke(): ((command: string, args?: Record<string, unknown>) => Promise<unknown>) | null {
  const tauri = (window as unknown as { __TAURI__?: { core?: { invoke?: unknown } } }).__TAURI__;
  const invoke = tauri?.core?.invoke;
  return typeof invoke === 'function' ? (invoke as (command: string, args?: Record<string, unknown>) => Promise<unknown>) : null;
}

export async function saveDraft(draft: RegistrationDraft): Promise<void> {
  const invoke = tauriInvoke();
  if (invoke) {
    await invoke('save_registration_draft', { draft: JSON.stringify(draft) });
    return;
  }
  try {
    window.localStorage.setItem(STORAGE_KEY, JSON.stringify(draft));
  } catch {
    // Storage can be blocked. The draft stays in memory for this session.
  }
}

export async function loadDraft(): Promise<RegistrationDraft | null> {
  const invoke = tauriInvoke();
  if (invoke) {
    const value = await invoke('load_registration_draft');
    if (typeof value !== 'string' || value === '') return null;
    try {
      return JSON.parse(value) as RegistrationDraft;
    } catch {
      return null;
    }
  }
  try {
    const value = window.localStorage.getItem(STORAGE_KEY);
    if (!value) return null;
    return JSON.parse(value) as RegistrationDraft;
  } catch {
    return null;
  }
}

export async function hasCompletedRegistration(): Promise<boolean> {
  try {
    const draft = await loadDraft();
    return Boolean(draft?.page9?.photoDataUrl);
  } catch {
    return false;
  }
}