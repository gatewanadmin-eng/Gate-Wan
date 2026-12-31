import react from '@vitejs/plugin-react';
import { defineConfig } from 'vitest/config';

// base './' works for both Tauri (bundled assets) and GitHub Pages project sites.
export default defineConfig({
  plugins: [react()],
  base: './',
  clearScreen: false,
  server: {
    port: 5173,
    strictPort: true,
  },
  build: {
    target: 'es2022',
    sourcemap: false,
  },
  test: {
    environment: 'node',
    include: ['src/**/*.test.ts'],
  },
});
