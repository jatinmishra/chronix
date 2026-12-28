import { defineConfig, globalIgnores } from 'eslint/config';
import nextVitals from 'eslint-config-next/core-web-vitals';
import nextTypescript from 'eslint-config-next/typescript';

export default defineConfig([
  ...nextVitals,
  ...nextTypescript,
  // chronix-video is its own project with its own lint setup.
  globalIgnores(['.next/**', 'next-env.d.ts', 'chronix-video/**']),
]);
