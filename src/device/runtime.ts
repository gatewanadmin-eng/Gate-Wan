import { classifyDevice, type DeviceSignals, type GraphicsTier } from './capability';

interface NavigatorWithMemory extends Navigator {
  deviceMemory?: number;
}

export function readMemoryGb(): number | null {
  if (typeof navigator === 'undefined') return null;
  const value = (navigator as NavigatorWithMemory).deviceMemory;
  return typeof value === 'number' && Number.isFinite(value) && value > 0 ? value : null;
}

export function readCores(): number | null {
  if (typeof navigator === 'undefined') return null;
  const value = navigator.hardwareConcurrency;
  return typeof value === 'number' && Number.isFinite(value) && value > 0 ? value : null;
}

export function readGpuRenderer(): string | null {
  if (typeof document === 'undefined') return null;
  try {
    const canvas = document.createElement('canvas');
    const gl = canvas.getContext('webgl');
    if (!gl) return null;
    const info = gl.getExtension('WEBGL_debug_renderer_info');
    const renderer = info ? gl.getParameter(info.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER);
    return typeof renderer === 'string' && renderer !== '' ? renderer : null;
  } catch {
    return null;
  }
}

/** Measure frames per second over a short window. Returns null when unsupported. */
export function measureFps(maxFrames = 40, maxMs = 1500): Promise<number | null> {
  if (typeof requestAnimationFrame !== 'function') return Promise.resolve(null);
  return new Promise((resolve) => {
    let frames = 0;
    let start = 0;
    let done = false;

    const finish = () => {
      if (done) return;
      done = true;
      const elapsed = performance.now() - start;
      resolve(elapsed > 0 && frames > 0 ? (frames * 1000) / elapsed : null);
    };

    const tick = (now: number) => {
      if (frames === 0) start = now;
      frames += 1;
      if (frames >= maxFrames || now - start >= maxMs) {
        finish();
        return;
      }
      requestAnimationFrame(tick);
    };

    requestAnimationFrame(tick);
    setTimeout(finish, maxMs + 500);
  });
}

export async function detectTier(): Promise<GraphicsTier> {
  const fps = await measureFps();
  const signals: DeviceSignals = {
    memoryGb: readMemoryGb(),
    cores: readCores(),
    gpu: readGpuRenderer(),
    fps,
  };
  return classifyDevice(signals);
}
