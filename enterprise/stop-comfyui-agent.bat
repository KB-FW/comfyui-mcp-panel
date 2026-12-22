@echo off
chcp 65001 >nul
echo [KB-FW ComfyUI MCP Agent] 포트 9199 에이전트 프로세스를 종료합니다...
powershell -NoProfile -Command "Get-NetTCPConnection -LocalPort 9199 -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique | ForEach-Object { Stop-Process -Id $_ -Force; Write-Host ('종료 완료 (PID: ' + $_ + ')') }"
echo 완료되었습니다.
timeout /t 2 >nul
