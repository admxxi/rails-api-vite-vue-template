import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import vuetify from 'vite-plugin-vuetify'

const frontendUrl = new URL(process.env.FRONTEND_URL || 'http://localhost:5174')

export default defineConfig({
  plugins: [vue(), vuetify({ autoImport: true })],
  server: {
    port: Number(frontendUrl.port) || 5174,
    allowedHosts: true,
    proxy: {
      '/api': process.env.API_URL ?? 'http://localhost:3000',
    },
  },
})
