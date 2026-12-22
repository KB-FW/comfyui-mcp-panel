#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

if [ ! -f "./node_modules/comfyui-mcp/dist/index.js" ]; then
  echo "[안내] npm ci 로 먼저 에이전트 패키지를 설치합니다..."
  npm ci --no-audit --no-fund
fi

export COMFYUI_MCP_AUTO_UPDATE_DISABLE=1
export COMFYUI_MCP_NO_AUTOSPAWN=1
export COMFYUI_MCP_BRIDGE_HOST=127.0.0.1
export COMFYUI_MCP_BRIDGE_PORT=9199
export COMFYUI_URL="${COMFYUI_URL:-http://127.0.0.1:8188}"

echo "[KB-FW 사내 보안 모드] ComfyUI MCP Agent v1.0.1 실행 중 (127.0.0.1:9199)..."
exec node "./node_modules/comfyui-mcp/dist/index.js" connect
