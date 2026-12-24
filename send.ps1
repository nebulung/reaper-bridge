# Send a Lua command file to reaper_bridge.lua running inside REAPER and print its report.
# Usage: powershell -ExecutionPolicy Bypass -File send.ps1 command.lua [timeout seconds, default 30]
# The command must contain the line "-- project: <file name of the open project>".
param([Parameter(Mandatory=$true)][string]$Command, [int]$Timeout = 30)
$ErrorActionPreference = "Stop"
$dir = Join-Path $PSScriptRoot "bridge"
$alive = Join-Path $dir "alive.txt"
if (-not (Test-Path -LiteralPath $alive)) { Write-Output "bridge is not running (no alive.txt): run reaper_bridge.lua in REAPER"; exit 2 }
$state = @(Get-Content -LiteralPath $alive -Encoding UTF8)
if ("$($state[0])" -notlike "running*") { Write-Output "bridge is stopped:"; $state; exit 2 }
$age = [int]((Get-Date) - (Get-Item -LiteralPath $alive).LastWriteTime).TotalSeconds
if ($age -gt 15) { Write-Output "bridge is not answering (alive.txt is ${age}s old; is REAPER open?)"; exit 2 }
$id = (Get-Date -Format "yyyyMMdd-HHmmss") + "-$PID"
$in = Join-Path $dir "inbox\$id.lua"
$out = Join-Path $dir "outbox\$id.txt"
Copy-Item -LiteralPath $Command -Destination "$in.tmp"
Move-Item -LiteralPath "$in.tmp" -Destination $in
$end = (Get-Date).AddSeconds($Timeout)
while ((Get-Date) -lt $end) {
  if (Test-Path -LiteralPath $out) { Get-Content -LiteralPath $out -Encoding UTF8; exit 0 }
  Start-Sleep -Milliseconds 200
}
if (Test-Path -LiteralPath $in) { Remove-Item -LiteralPath $in }
Write-Output "no answer after ${Timeout}s (if the command was still waiting, it was withdrawn)"
exit 1
