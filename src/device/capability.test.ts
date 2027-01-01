import { describe, expect, it } from 'vitest';
import { classifyDevice, coreScore, fpsScore, gpuScore, memoryScore, scoreDevice, tierFromScore } from './capability';

describe('device scoring', () => {
  it('scores each signal from 0 to 2', () => {
    expect(memoryScore(null)).toBe(1);
    expect(memoryScore(2)).toBe(0);
    expect(memoryScore(4)).toBe(1);
    expect(memoryScore(8)).toBe(2);
    expect(coreScore(2)).toBe(0);
    expect(coreScore(4)).toBe(1);
    expect(coreScore(8)).toBe(2);
    expect(coreScore(null)).toBe(1);
    expect(gpuScore(null)).toBe(1);
    expect(gpuScore('Google SwiftShader')).toBe(0);
    expect(gpuScore('NVIDIA GeForce RTX 4070')).toBe(2);
    expect(gpuScore('Adreno (TM) 640')).toBe(1);
    expect(fpsScore(null)).toBe(1);
    expect(fpsScore(20)).toBe(0);
    expect(fpsScore(30)).toBe(1);
    expect(fpsScore(60)).toBe(2);
  });

  it('unknown device is medium', () => {
    expect(classifyDevice({ memoryGb: null, cores: null, gpu: null, fps: null })).toBe('medium');
  });

  it('weak device is low and strong device is high', () => {
    expect(classifyDevice({ memoryGb: 2, cores: 2, gpu: 'Google SwiftShader', fps: 18 })).toBe('low');
    expect(classifyDevice({ memoryGb: 8, cores: 8, gpu: 'Apple M2', fps: 60 })).toBe('high');
  });

  it('tier thresholds', () => {
    expect(tierFromScore(0)).toBe('low');
    expect(tierFromScore(3)).toBe('low');
    expect(tierFromScore(4)).toBe('medium');
    expect(tierFromScore(5)).toBe('medium');
    expect(tierFromScore(6)).toBe('high');
    expect(tierFromScore(8)).toBe('high');
  });

  it('score is the sum of the signals', () => {
    expect(scoreDevice({ memoryGb: 4, cores: 4, gpu: null, fps: 30 })).toBe(4);
  });
});
