#!/usr/bin/env bash
# ==============================================================================
# 一键启动脚本（macOS / Linux / Git Bash）
# 用法：在项目根目录执行  ./scripts/run.sh
# 作用：加载 .env 环境变量 -> 检查依赖 -> 同时启动后端和前端 -> Ctrl+C 一起停止
# ==============================================================================
set -euo pipefail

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

# ---------- 3. 检查依赖 ----------
if [ ! -x backend/mvnw ]; then
  chmod +x backend/mvnw
fi
if [ ! -d frontend/node_modules ]; then
  echo "[安装] 前端依赖未安装，正在执行 npm install ..."
  (cd frontend && npm install)
fi
echo "[OK] 依赖检查完成"

# ---------- 4. 同时启动前后端 ----------
echo "[启动] 后端 http://localhost:$BACKEND_PORT  前端 http://localhost:5173"
echo "[提示] 按 Ctrl+C 停止全部服务"

BACK_PID=""
FRONT_PID=""
cleanup() {
  echo ""
  echo "[停止] 正在关闭后端与前端 ..."
  [ -n "$BACK_PID" ]  && kill "$BACK_PID"  2>/dev/null || true
  [ -n "$FRONT_PID" ] && kill "$FRONT_PID" 2>/dev/null || true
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
