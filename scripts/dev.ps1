# ErgeHash 桌面 dev 启动器（统一底座薄壳）。
# 优先委托 D:\Workspace\Code\_devkit\scripts\tauri-dev.ps1；找不到时回退到 Vite/Tauri 直接启动。
$ErrorActionPreference = 'Stop'
$ScriptDirLocal = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRootLocal = Split-Path -Parent $ScriptDirLocal
$LauncherLocal = Join-Path (Split-Path -Parent $RepoRootLocal) '_devkit\scripts\tauri-dev.ps1'
if (-not (Test-Path -LiteralPath $LauncherLocal)) {
    Write-Host '警告：找不到统一启动器 _devkit\scripts\tauri-dev.ps1；回退 pnpm tauri dev。' -ForegroundColor Yellow
    Push-Location $RepoRootLocal
    try { pnpm tauri dev; $exit = $LASTEXITCODE } finally { Pop-Location }
    exit $exit
}
& pwsh -NoProfile -ExecutionPolicy Bypass -File $LauncherLocal -ProjectRoot $RepoRootLocal -CleanIncremental
exit $LASTEXITCODE
