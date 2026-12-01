# One command from a clean checkout:  powershell -ExecutionPolicy Bypass -File tools\terrain\run.ps1
# Extra arguments go to run.py, e.g.  run.ps1 memtest   or   run.ps1 --no-godot
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$py = if ($env:PYTHON) { $env:PYTHON } elseif (Test-Path "C:\Python314\python.exe") { "C:\Python314\python.exe" } else { "python" }
$venv = Join-Path $here ".venv"
if (-not (Test-Path (Join-Path $venv "Scripts\python.exe"))) {
    & $py -m venv $venv
    if ($LASTEXITCODE -ne 0) { throw "could not create venv" }
}
$vpy = Join-Path $venv "Scripts\python.exe"
& $vpy -m pip install --quiet --disable-pip-version-check -r (Join-Path $here "requirements.txt")
if ($LASTEXITCODE -ne 0) { throw "pip install failed" }
Push-Location $here
try {
    & $vpy run.py @args
    if ($LASTEXITCODE -ne 0) { throw "run.py failed with exit code $LASTEXITCODE" }
} finally {
    Pop-Location
}
