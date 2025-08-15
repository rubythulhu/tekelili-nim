import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import { TanStackRouterVite } from '@tanstack/router-plugin/vite'
import path from 'path'

export default defineConfig({
  plugins: [
    TanStackRouterVite(),
    react()
  ],
  resolve: {
    alias: {
      '@': path.resolve(__dirname, './src'),
    },
  },
  build: {
    outDir: 'dist',
    emptyOutDir: true,
    assetsDir: 'assets',
    // Generate manifest for host integration
    manifest: true,
    rollupOptions: {
      input: path.resolve(__dirname, 'index.html'),
    },
  },
  define: {
    // Allow configurable API base URL
    'import.meta.env.VITE_API_BASE_URL': JSON.stringify(process.env.VITE_API_BASE_URL || 'http://localhost:24608'),
  },
  server: {
    port: 24609, // Different from server port (24608)
    cors: true,
    proxy: {
      // Proxy API requests to main server during development
      '/api': {
        target: process.env.VITE_API_BASE_URL || 'http://localhost:24608',
        changeOrigin: true,
      },
      '/themes.css': {
        target: process.env.VITE_API_BASE_URL || 'http://localhost:24608',
        changeOrigin: true,
      },
      '/logo': {
        target: process.env.VITE_API_BASE_URL || 'http://localhost:24608',
        changeOrigin: true,
      },
    },
  },
})