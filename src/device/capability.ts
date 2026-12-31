export type GraphicsTier = 'low' | 'medium' | 'high';

export interface DeviceSignals {
  /** RAM in gigabytes. null when the device does not report it. */
  memoryGb: number | null;
  /** Logical CPU cores. null when the device does not report it. */
  cores: number | null;
  /** WebGL renderer string. null when it cannot be read. */
  gpu: string | null;
  /** Measured frames per second. null when not measured. */
  fps: number | null;
}

const SOFTWARE_GPU = /swiftshader|llvmpipe|software|basic render/i;
const STRONG_GPU = /rtx|radeon rx|apple m[1-9]|adreno (7|8)\d{2}|mali-g[7-9]\d/i;

/** Each signal gives 0 (weak), 1 (unknown or middle) or 2 (strong). */
export function memoryScore(memoryGb: number | null): 0 | 1 | 2 {
  if (memoryGb === null) return 1;
  if (memoryGb >= 8) return 2;
  if (memoryGb >= 4) return 1;
  return 0;
}

export function coreScore(cores: number | null): 0 | 1 | 2 {
  if (cores === null) return 1;
  if (cores >= 8) return 2;
  if (cores >= 4) return 1;
  return 0;
}

export function gpuScore(gpu: string | null): 0 | 1 | 2 {
  if (gpu === null) return 1;
  if (SOFTWARE_GPU.test(gpu)) return 0;
  if (STRONG_GPU.test(gpu)) return 2;
  return 1;
}

export function fpsScore(fps: number | null): 0 | 1 | 2 {
  if (fps === null) return 1;
  if (fps >= 50) return 2;
  if (fps >= 30) return 1;
  return 0;
}

export function scoreDevice(signals: DeviceSignals): number {
  return (
    memoryScore(signals.memoryGb) + coreScore(signals.cores) + gpuScore(signals.gpu) + fpsScore(signals.fps)
  );
}

export function tierFromScore(score: number): GraphicsTier {
  if (score <= 3) return 'low';
  if (score >= 6) return 'high';
  return 'medium';
}

export function classifyDevice(signals: DeviceSignals): GraphicsTier {
  return tierFromScore(scoreDevice(signals));
}
