import { defineConfig, loadEnv } from 'vite'
import vue from '@vitejs/plugin-vue'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

// 项目根目录（frontend/ 的上一级）——.env 统一放在那里，前后端共用
const rootDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')

export default defineConfig(({ mode }) => {
  // 从项目根目录的 .env 读取 VITE_ 前缀变量，前端无需单独建 .env。
  const env = loadEnv(mode, rootDir, 'VITE_')

  const apiProxy = {
    // 开发 / 预览服务器代理后端 API，避免跨域。
    // 优先用进程环境变量（一键脚本已 source .env），其次读 .env 文件。
    '/api': {
      target: process.env.VITE_API_TARGET || env.VITE_API_TARGET || 'http://localhost:8080',
      changeOrigin: true
    }
  }

  return {
    plugins: [vue()],
    // 让 import.meta.env.VITE_API_BASE_URL 也从项目根目录的 .env 读取
    envDir: rootDir,
    // host: true 监听 0.0.0.0，手机等局域网设备才能通过电脑 IP 访问
    // allowedHosts 允许 Cloudflare 临时隧道域名访问（公网演示用）
    server: {
      host: true,
      port: 5173,
      allowedHosts: ['.trycloudflare.com'],
      proxy: apiProxy
    },
    // npm run preview 同样代理，避免预览时接口 404
    preview: {
      host: true,
      port: 4173,
      allowedHosts: ['.trycloudflare.com'],
      proxy: apiProxy
    }
  }
})
