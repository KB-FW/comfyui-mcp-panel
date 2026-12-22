$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  KB-FW ComfyUI Agent Panel (사내 보안 강화판) 설치 도구" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host ""

$enterpriseDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$repoRoot = Split-Path -Parent $enterpriseDir

# 1. Node.js 버전 확인 (22.14+ 또는 24+)
try {
    $nodeVerRaw = (& node -v).Trim()
} catch {
    Write-Host "[오류] Node.js가 설치되어 있지 않습니다. Node.js 22.14 이상(또는 24 LTS)을 먼저 설치해 주세요." -ForegroundColor Red
    exit 1
}

if ($nodeVerRaw -match '^v(\d+)\.(\d+)\.(\d+)') {
    $maj = [int]$Matches[1]
    $min = [int]$Matches[2]
    $validNode = (($maj -eq 22 -and $min -ge 14) -or ($maj -ge 24))
    if (-not $validNode) {
        Write-Host "[오류] 현재 Node.js 버전($nodeVerRaw)은 지원되지 않습니다. Node.js 22.14 이상(22.x) 또는 24 이상이 필요합니다." -ForegroundColor Red
        exit 1
    }
    Write-Host "[확인] Node.js 버전: $nodeVerRaw" -ForegroundColor Green
}

# 2. ComfyUI 설치 경로 자동 탐지
$detectedComfy = $null

# 2-1. 이미 custom_nodes 안에 클론된 경우
$parentDir = Split-Path -Parent $repoRoot
if ((Split-Path -Leaf $parentDir) -eq "custom_nodes") {
    $candidateRoot = Split-Path -Parent $parentDir
    if (Test-Path (Join-Path $candidateRoot "main.py")) {
        $detectedComfy = $candidateRoot
    }
}

# 2-2. 현재 실행 중인 ComfyUI 프로세스에서 탐지
if (-not $detectedComfy) {
    $procs = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'main\.py' -and $_.CommandLine -match 'Comfy' }
    foreach ($p in $procs) {
        if ($p.ExecutablePath -and $p.ExecutablePath -match '^(.*\\ComfyUI)\\\.venv\\') {
            if (Test-Path (Join-Path $Matches[1] "custom_nodes")) {
                $detectedComfy = $Matches[1]
                break
            }
        }
    }
}

# 2-3. Comfy Desktop 기본 설치 위치 및 일반 경로 탐지
if (-not $detectedComfy) {
    $desktopInstalls = Join-Path $env:LOCALAPPDATA "Comfy-Desktop\ComfyUI-Installs"
    if (Test-Path $desktopInstalls) {
        $latestInstall = Get-ChildItem -Path $desktopInstalls -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($latestInstall) {
            $cand = Join-Path $latestInstall.FullName "ComfyUI"
            if (Test-Path (Join-Path $cand "custom_nodes")) {
                $detectedComfy = $cand
            }
        }
    }
}

if (-not $detectedComfy) {
    $commonPaths = @(
        "$env:USERPROFILE\Documents\ComfyUI",
        "$env:USERPROFILE\ComfyUI",
        "C:\ComfyUI",
        "D:\ComfyUI"
    )
    foreach ($cp in $commonPaths) {
        if (Test-Path (Join-Path $cp "custom_nodes")) {
            $detectedComfy = $cp
            break
        }
    }
}

if (-not $detectedComfy) {
    Write-Host "[입력 필요] ComfyUI 폴더(custom_nodes가 들어 있는 상위 폴더)를 자동으로 찾지 못했습니다." -ForegroundColor Yellow
    $inputPath = Read-Host "ComfyUI 경로를 직접 입력해 주세요 (예: C:\ComfyUI)"
    $inputPath = $inputPath.Trim('"').Trim()
    if (-not (Test-Path (Join-Path $inputPath "custom_nodes"))) {
        Write-Host "[오류] 입력하신 경로에 custom_nodes 폴더가 없습니다: $inputPath" -ForegroundColor Red
        exit 1
    }
    $detectedComfy = $inputPath
}

Write-Host "[확인] ComfyUI 경로: $detectedComfy" -ForegroundColor Green

# 3. custom_nodes\comfyui-mcp-panel 설치/동기화
$panelTarget = Join-Path $detectedComfy "custom_nodes\comfyui-mcp-panel"
$sameLocation = ([System.IO.Path]::GetFullPath($repoRoot).TrimEnd('\') -ieq [System.IO.Path]::GetFullPath($panelTarget).TrimEnd('\'))

if ($sameLocation) {
    Write-Host "[확인] 이미 custom_nodes\comfyui-mcp-panel 내부에서 실행 중이므로 파일 복사를 생략합니다." -ForegroundColor Green
} else {
    Write-Host "[진행] ComfyUI custom_nodes에 보안 강화 패널(v1.1.0-kbfw) 설치 중..." -ForegroundColor Cyan
    if (-not (Test-Path $panelTarget)) {
        New-Item -ItemType Directory -Path $panelTarget -Force | Out-Null
    }
    $itemsToCopy = @("__init__.py", "pyproject.toml", "LICENSE", "README.md", "py", "web", "locales", "assets")
    foreach ($item in $itemsToCopy) {
        $srcItem = Join-Path $repoRoot $item
        $dstItem = Join-Path $panelTarget $item
        if (Test-Path $srcItem) {
            if (Test-Path $dstItem) { Remove-Item -Recurse -Force $dstItem }
            Copy-Item -Path $srcItem -Destination $dstItem -Recurse -Force
        }
    }
    Write-Host "[완료] 패널 설치 완료: $panelTarget" -ForegroundColor Green
}

# 4. 고정 버전 에이전트(comfyui-mcp@1.0.1) 설치
Write-Host "[진행] 검수된 고정 버전 에이전트(comfyui-mcp@1.0.1) 설치 중..." -ForegroundColor Cyan
Push-Location $enterpriseDir
try {
    if (Test-Path (Join-Path $enterpriseDir "package-lock.json")) {
        & npm ci --no-audit --no-fund
    } else {
        & npm install --save-exact --no-audit --no-fund
    }
    if ($LASTEXITCODE -ne 0) { throw "npm 설치 실패 (코드: $LASTEXITCODE)" }
} finally {
    Pop-Location
}

# 5. 로컬 환경 경로 파일(.comfy-env.cmd) 생성
$venvPy = Join-Path $detectedComfy ".venv\Scripts\python.exe"
$envLines = @(
    "@echo off",
    "set `"COMFYUI_PATH=$detectedComfy`""
)
if (Test-Path $venvPy) {
    $envLines += "set `"COMFYUI_PYTHON=$venvPy`""
}
Set-Content -Path (Join-Path $enterpriseDir ".comfy-env.cmd") -Value ($envLines -join "`r`n") -Encoding UTF8

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "  설치가 모두 완료되었습니다!" -ForegroundColor Green
Write-Host "  1. ComfyUI(또는 Comfy Desktop)를 재시작해 주세요." -ForegroundColor White
Write-Host "  2. enterprise\start-comfyui-agent.bat 를 실행해 에이전트를 켜세요." -ForegroundColor White
Write-Host "  3. ComfyUI 왼쪽 사이드바 말풍선(Agent) 아이콘 -> 연결(Connect) 클릭!" -ForegroundColor White
Write-Host "==========================================================" -ForegroundColor Green
