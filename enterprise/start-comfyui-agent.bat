@echo off
chcp 65001 >nul
title KB-FW ComfyUI MCP Agent (Pinned v1.0.1 - Hardened)

cd /d "%~dp0"

if not exist "%~dp0node_modules\comfyui-mcp\dist\index.js" (
  echo [안내] 에이전트 런타임이 아직 설치되지 않았습니다. 먼저 install-company.bat 를 실행해 주세요.
  pause
  exit /b 1
)

if exist "%~dp0.comfy-env.cmd" (
  call "%~dp0.comfy-env.cmd"
)

set "COMFYUI_MCP_AUTO_UPDATE_DISABLE=1"
set "COMFYUI_MCP_NO_AUTOSPAWN=1"
set "COMFYUI_MCP_BRIDGE_HOST=127.0.0.1"
set "COMFYUI_MCP_BRIDGE_PORT=9199"
if not defined COMFYUI_URL set "COMFYUI_URL=http://127.0.0.1:8188"

echo ==========================================================
echo  [KB-FW 사내 보안 모드] ComfyUI MCP Agent v1.0.1 실행 중
echo  - 로컬 전용 바인딩 : ws://127.0.0.1:9199
echo  - 무단 자동 업데이트: 차단됨 (AUTO_UPDATE_DISABLE=1)
echo  - 종료하려면 이 창에서 Ctrl+C 를 누르거나 창을 닫으세요.
echo ==========================================================
echo.

node "%~dp0node_modules\comfyui-mcp\dist\index.js" connect
pause
