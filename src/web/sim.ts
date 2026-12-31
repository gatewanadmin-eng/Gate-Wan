export const SIM_PLATFORMS = ['android', 'ios', 'windows', 'linux', 'macos'] as const;
export type SimPlatform = (typeof SIM_PLATFORMS)[number];

/** True when the page runs inside the Tauri shell (device or desktop build). */
export function isTauri(): boolean {
  return typeof window !== 'undefined' && '__TAURI_INTERNALS__' in window;
}
