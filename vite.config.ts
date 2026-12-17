import { defineConfig } from 'vite';
import ruby from 'vite-plugin-ruby';
import vue from '@vitejs/plugin-vue';
import { aliases } from './vite.shared';
import yaml from '@rollup/plugin-yaml';

export default defineConfig({
  plugins: [ruby(), vue(), yaml()],
  css: {
    preprocessorOptions: {
      scss: {
        api: 'modern-compiler',
      },
    },
  },
  resolve: { alias: aliases },
  build: {
    rollupOptions: {
      output: {
        // Each lazily loaded dashboard language becomes one chunk instead of
        // one per JSON file (see app/javascript/dashboard/i18n/index.js).
        manualChunks(id) {
          const lazyLocale = id.match(
            /dashboard\/i18n\/locale\/(?!en\/|pt_BR\/)([^/]+)\//
          );
          return lazyLocale ? `locale-${lazyLocale[1]}` : undefined;
        },
      },
    },
  },
});
