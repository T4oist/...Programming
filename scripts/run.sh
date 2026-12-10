#!/usr/bin/env bash
# ==============================================================================
# 一键启动脚本（macOS / Linux / Git Bash）
# 用法：在项目根目录执行  ./scripts/run.sh
#       ./scripts/run.sh --tunnel     直接开启公网隧道（跳过询问）
#       ./scripts/run.sh --no-tunnel  只启动本地服务（跳过询问）
# 作用：加载 .env 环境变量 -> 检查依赖 -> （可选）启动 Cloudflare 临时隧道
#       -> 同时启动后端和前端 -> Ctrl+C 一起停止
# ==============================================================================
set -euo pipefail

TUNNEL_MODE="ask"
for arg in "$@"; do
  case "$arg" in
    --tunnel|-t)   TUNNEL_MODE="yes" ;;
    --no-tunnel)   TUNNEL_MODE="no" ;;
    -h|--help)
      echo "用法: $0 [--tunnel|--no-tunnel]"
      echo "  --tunnel     启动 Cloudflare 临时隧道（内网穿透）"
      echo "  --no-tunnel  只启动本地服务，不询问"
      exit 0
      ;;
    *)
      echo "[错误] 未知参数: $arg（用 --help 查看用法）" >&2
      exit 1
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"          # 无论从哪里调用，都切到项目根目录
echo "=============================================="
echo " 高校学生活动全流程管理系统 · 一键启动"
echo "=============================================="

# ---------- 1. 准备 .env ----------
if [ ! -f .env ]; then
  if [ ! -f .env.example ]; then
    echo "[错误] 找不到 .env.example，无法生成配置模板。" >&2
    exit 1
  fi
  cp .env.example .env
  echo "[提示] 未找到 .env，已从 .env.example 生成一份。"
  echo "[提示] 若为首次运行，请先编辑 .env 填好数据库密码和密钥。"
  echo "        数据库需已创建 activity_system 库并执行 backend/src/main/resources/db/ 下的建表脚本。"
  echo "        编辑完成后重新运行本脚本即可（直接回车继续，或按 Ctrl+C 退出去编辑）："
  read -r -p "        按回车继续启动 / Ctrl+C 退出编辑 ... " || true
fi

# ---------- 2. 加载环境变量 ----------
# 只读取 KEY=VALUE 行，忽略 # 注释与空行；值外的引号去掉。
set -a
while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    ''|'#'*) continue ;;
  esac
  key="${line%%=*}"
  value="${line#*=}"
  # 去掉值首尾空格，再去掉成对的单/双引号
  value="$(echo "$value" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  if [[ "$value" == \"*\" && "$value" == *\" ]]; then
    value="${value:1:${#value}-2}"
  elif [[ "$value" == \'*\' && "$value" == *\' ]]; then
    value="${value:1:${#value}-2}"
  fi
  export "$key=$value"
done < .env
set +a
echo "[OK] 已加载 .env 环境变量"
BACKEND_PORT="${SERVER_PORT:-8080}"

# ---------- 3. 询问是否开启公网隧道 ----------
if [ "$TUNNEL_MODE" = "ask" ]; then
  if [ -t 0 ]; then
    read -r -p "是否开启公网隧道 (Cloudflare 临时隧道)? [y/N] " answer || true
    case "$answer" in
      y|Y|yes|YES) TUNNEL_MODE="yes" ;;
      *)           TUNNEL_MODE="no" ;;
    esac
  else
    TUNNEL_MODE="no"
  fi
fi

# ---------- 4. 检查依赖 ----------
if [ ! -x backend/mvnw ]; then
  chmod +x backend/mvnw
fi
if [ ! -d frontend/node_modules ]; then
  echo "[安装] 前端依赖未安装，正在执行 npm install ..."
  (cd frontend && npm install)
fi
echo "[OK] 依赖检查完成"

# ---------- 5. （可选）启动 Cloudflare 临时隧道 ----------
TUNNEL_PID=""
TUNNEL_LOG="$ROOT_DIR/.tunnel.log"
if [ "$TUNNEL_MODE" = "yes" ]; then
  if ! command -v cloudflared >/dev/null 2>&1; then
    if [ "$(uname -s)" = "Darwin" ] && command -v brew >/dev/null 2>&1; then
      echo "[安装] 未检测到 cloudflared，正在通过 Homebrew 安装 ..."
      brew install cloudflared || true
    fi
  fi

  if command -v cloudflared >/dev/null 2>&1; then
    : > "$TUNNEL_LOG"
    echo "[启动] Cloudflare 临时隧道，等待公网地址 ..."
    cloudflared tunnel --url http://127.0.0.1:5173 >"$TUNNEL_LOG" 2>&1 &
    TUNNEL_PID=$!

    TUNNEL_URL=""
    for _ in $(seq 1 120); do
      sleep 0.5
      if ! kill -0 "$TUNNEL_PID" 2>/dev/null; then break; fi
      TUNNEL_URL="$(grep -Eo 'https://[a-z0-9-]+\.trycloudflare\.com' "$TUNNEL_LOG" 2>/dev/null | head -n1 || true)"
      if [ -n "$TUNNEL_URL" ]; then break; fi
      if grep -qE 'quick Tunnel.*(failed|429)|status 429' "$TUNNEL_LOG" 2>/dev/null; then break; fi
    done

    if [ -n "$TUNNEL_URL" ]; then
      # 仅本次运行生效；后端启动时继承该变量，.env 无需修改。
      export PUBLIC_BASE_URL="$TUNNEL_URL"
      echo "[OK] 公网地址: $TUNNEL_URL"
      echo "[提示] 本次运行的 PUBLIC_BASE_URL 已自动指向隧道地址，.env 保持不变。"
      echo "[提示] 按 Ctrl+C 停止服务时会一并关闭隧道。"
    else
      echo "[警告] 隧道未启动，继续以本地方式启动。日志: $TUNNEL_LOG"
      tail -n 15 "$TUNNEL_LOG" 2>/dev/null || true
      kill "$TUNNEL_PID" 2>/dev/null || true
      TUNNEL_PID=""
    fi
  else
    echo "[提示] 未安装 cloudflared，跳过内网穿透，继续本地启动。"
    case "$(uname -s)" in
      Darwin) echo "       macOS: brew install cloudflared" ;;
      MINGW*|MSYS*|CYGWIN*) echo "       Windows (Git Bash): winget install --id Cloudflare.cloudflared" ;;
      *) echo "       Linux: https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/" ;;
    esac
  fi
fi

# ---------- 6. 同时启动前后端 ----------
echo "[启动] 后端 http://localhost:$BACKEND_PORT  前端 http://localhost:5173"
if [ -n "${TUNNEL_URL:-}" ]; then
  echo "[公网] $TUNNEL_URL"
fi
echo "[提示] 按 Ctrl+C 停止全部服务"

BACK_PID=""
FRONT_PID=""
cleanup() {
  echo ""
  echo "[停止] 正在关闭后端、前端与隧道 ..."
  [ -n "$TUNNEL_PID" ] && kill "$TUNNEL_PID" 2>/dev/null || true
  [ -n "$BACK_PID" ]  && kill "$BACK_PID"  2>/dev/null || true
  [ -n "$FRONT_PID" ] && kill "$FRONT_PID" 2>/dev/null || true
  [ -n "$TUNNEL_PID" ] && wait "$TUNNEL_PID" 2>/dev/null || true
  wait "$BACK_PID"  2>/dev/null || true
  wait "$FRONT_PID" 2>/dev/null || true
  echo "[完成] 已全部停止。"
}
trap cleanup INT TERM EXIT

(cd backend && ./mvnw spring-boot:run) &
BACK_PID=$!
(cd frontend && npm run dev) &
FRONT_PID=$!

# 等待任一子进程结束；任一退出则整体收尾
wait -n 2>/dev/null || wait "$BACK_PID" "$FRONT_PID" || true
