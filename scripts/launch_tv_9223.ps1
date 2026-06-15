# Launch TradingView Desktop with Chrome DevTools Protocol on a DEDICATED port (default 9223)
# so it never conflicts with other Electron apps (e.g. Lenovo Vantage) that occupy 9222.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\launch_tv_9223.ps1
#   powershell -ExecutionPolicy Bypass -File scripts\launch_tv_9223.ps1 -Port 9223
#
# After it reports "CDP ready", run the bridge with the matching port, e.g.:
#   $env:TV_CDP_PORT = "9223"; node src\cli\index.js status
param([int]$Port = 9223)

# Reliably locate the Microsoft Store (MSIX) install of TradingView.
$pkg = Get-AppxPackage *TradingView* | Select-Object -First 1
if (-not $pkg) { Write-Error "TradingView Desktop not found via Get-AppxPackage. Is it installed?"; exit 1 }
$exe = Join-Path $pkg.InstallLocation "TradingView.exe"
if (-not (Test-Path $exe)) { Write-Error "TradingView.exe not found at: $exe"; exit 1 }

Write-Host "Closing any running TradingView..."
taskkill /F /IM TradingView.exe 2>$null | Out-Null
Start-Sleep -Seconds 3

Write-Host "Launching: $exe --remote-debugging-port=$Port"
Start-Process -FilePath $exe -ArgumentList "--remote-debugging-port=$Port"

Write-Host "Waiting for CDP on port $Port..."
for ($i = 0; $i -lt 30; $i++) {
  Start-Sleep -Seconds 2
  try {
    $v = Invoke-RestMethod -Uri "http://localhost:$Port/json/version" -TimeoutSec 3 -ErrorAction Stop
    Write-Host ""
    Write-Host "CDP ready: $($v.Browser)  ->  http://localhost:$Port"
    Write-Host "Give the chart ~10-20s to finish loading, then use the bridge with TV_CDP_PORT=$Port."
    exit 0
  } catch { }
}
Write-Warning "CDP did not become available on port $Port within ~60s. The app may still be loading."
exit 1
