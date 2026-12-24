import { fileURLToPath, URL } from 'node:url'
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'
import RubyPlugin from 'vite-plugin-ruby'

export default defineConfig({
  plugins: [react(), RubyPlugin()],
  css: {
    preprocessorOptions: {
      scss: {
        // Sass 2 向けに移行した Bootstrap 5 SCSS を依存として解決する
        loadPaths: [fileURLToPath(new URL('./vendor', import.meta.url))],
        // Bootstrap 5 の SCSS が出す非推奨警告（@import / グローバル関数）を抑止する
        quietDeps: true,
      },
    },
  },
})
