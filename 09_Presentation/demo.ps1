<#
  PyTodo Pro - live demo runner (about 5 minutes)

  Requirement shown: "a user may only see and delete their own tasks."
  The presenter only presses Enter between steps. Every command is printed
  before it runs, so the audience can see exactly what is being executed.

  From the repository root, with the virtual environment active:

      powershell -ExecutionPolicy Bypass -File 09_Presentation\demo.ps1 -Check   # the day before
      powershell -ExecutionPolicy Bypass -File 09_Presentation\demo.ps1          # on stage
      powershell -ExecutionPolicy Bypass -File 09_Presentation\demo.ps1 -From 3  # resume at step 3

  The app code in app\ is never changed. Only app\pytodo_pro.db (the local
  demo database) is deleted at the start, so the browser part starts clean.
#>
param(
    [switch]$Check,      # run the pre-flight checks only
    [int]$From = 1,      # start at this step (1-6)
    [switch]$NoServer    # do not start the app (if it is already running)
)

$ErrorActionPreference = "Continue"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
$BaseUrl = "http://127.0.0.1:5000"

# ------------------------------------------------------------------ helpers
function Write-Rule([string]$Color = "DarkMagenta") { Write-Host ("=" * 72) -ForegroundColor $Color }

function Step([int]$N, [string]$Who, [string]$Title) {
    Write-Host ""
    Write-Rule
    Write-Host ("  STEP {0} of 6   |   {1}   |   {2}" -f $N, $Who, $Title) -ForegroundColor Magenta
    Write-Rule
}

function Say([string]$Text) { Write-Host ("  SAY: " + $Text) -ForegroundColor Cyan }
function Info([string]$Text) { Write-Host ("  " + $Text) -ForegroundColor Gray }

function Wait-Enter([string]$Msg = "Press Enter for the next step") {
    Write-Host ""
    [void](Read-Host ("  >> " + $Msg))
}

function Run([string]$Cmd) {
    Write-Host ""
    Write-Host ("PS> " + $Cmd) -ForegroundColor Yellow
    Invoke-Expression $Cmd
}

function Get-Python {
    $venvWin = Join-Path $Root ".venv\Scripts\python.exe"
    $venvNix = Join-Path $Root ".venv/bin/python"
    if (Test-Path $venvWin) { return $venvWin }
    if (Test-Path $venvNix) { return $venvNix }
    return (Get-Command python -ErrorAction SilentlyContinue).Source
}

function Open-File([string]$Path, [int]$Line = 0) {
    $full = Join-Path $Root $Path
    if (Get-Command code -ErrorAction SilentlyContinue) {
        if ($Line -gt 0) { & code -g ("{0}:{1}" -f $full, $Line) } else { & code $full }
    } else {
        Invoke-Item $full
    }
}

function Test-App {
    try { $r = Invoke-WebRequest -Uri ($BaseUrl + "/login") -UseBasicParsing -TimeoutSec 2; return ($r.StatusCode -eq 200) }
    catch { return $false }
}

$Py = Get-Python

# ------------------------------------------------------------------ pre-flight
function Invoke-Preflight {
    Write-Rule "DarkCyan"
    Write-Host "  PRE-FLIGHT CHECK" -ForegroundColor Cyan
    Write-Rule "DarkCyan"
    $ok = $true
    $need = @(
        "app\app.py", "app\helpers.py",
        "04_Web_API\test_api.py",
        "05_Security_Performance\test_security.py",
        "06_Automation_Regression\test_ui_selenium.py",
        "07_Test_Management\Defect_Reports.md",
        "07_Test_Management\PyTodo_Test_Management.xlsx",
        ".github\workflows\qa.yml"
    )
    foreach ($f in $need) {
        $p = Join-Path $Root $f
        if (Test-Path $p) { Write-Host ("  [ok]      " + $f) -ForegroundColor Green }
        else { Write-Host ("  [MISSING] " + $f) -ForegroundColor Red; $ok = $false }
    }
    if (-not $Py) { Write-Host "  [MISSING] python (activate .venv first)" -ForegroundColor Red; return $false }
    Write-Host ("  python:   " + $Py) -ForegroundColor Gray
    Run ("& '{0}' -m pytest test_setup_check.py -q" -f $Py)
    if ($LASTEXITCODE -ne 0) { $ok = $false }
    if ($ok) { Write-Host "`n  READY: all files present and the setup check passed." -ForegroundColor Green }
    else     { Write-Host "`n  NOT READY: fix the red items above before presenting." -ForegroundColor Red }
    return $ok
}

if ($Check) { [void](Invoke-Preflight); exit }

# ------------------------------------------------------------------ start the app
if (-not $NoServer -and -not (Test-App)) {
    $db = Join-Path $Root "app\pytodo_pro.db"
    if (Test-Path $db) { Remove-Item $db -Force; Info "Removed old demo database (app\pytodo_pro.db)." }
    Info "Starting PyTodo Pro in a second window..."
    $appDir = Join-Path $Root "app"
    Start-Process -FilePath $Py -ArgumentList "app.py" -WorkingDirectory $appDir
    for ($i = 0; $i -lt 20 -and -not (Test-App); $i++) { Start-Sleep -Milliseconds 500 }
}
if (Test-App) { Info ("App is running at " + $BaseUrl) }
else { Write-Host "  The app did not start. Run it by hand: cd app; python app.py" -ForegroundColor Red }

Write-Host ""
Write-Host "  PyTodo Pro - live demo" -ForegroundColor White
Write-Host '  Requirement: "a user may only see and delete their own tasks"' -ForegroundColor White
Say "Nureen: Our demo follows one requirement: a user may only see and delete their own tasks."
Wait-Enter "Press Enter to start"

# ------------------------------------------------------------------ 1  browser (Afiqah)
if ($From -le 1) {
    Step 1 "Afiqah" "Boundary bugs in the browser"
    Start-Process ($BaseUrl + "/register")
    Info "1. Register: username demo_user, password abcdefgh (exactly 8 characters)"
    Info "   -> 'Password must be at least 8 characters' appears."
    Say  "The rule says at least 8, but exactly 8 is rejected. That's DEF-002, found by boundary value analysis."
    Info "2. Register again with password abcdefghi, log in, click + New Task,"
    Info "   title 'Demo task', due date = TODAY, Save."
    Say  "A task due today shows Overdue, not Due Today. That's DEF-001. Both bugs sit exactly on a boundary."
    Wait-Enter
}

# ------------------------------------------------------------------ 2  unit tests (Shervona)
if ($From -le 2) {
    Step 2 "Shervona" "White-box unit tests on helpers.py"
    Run ("& '{0}' -m pytest -m unit -q --tb=no -rf" -f $Py)
    Say "Expected: 26 passed, 3 failed. The tests cover all 5 basis paths we drew, yet 3 fail. Coverage is not correctness."
    Wait-Enter
}

# ------------------------------------------------------------------ 3  API ownership (Shervona)
if ($From -le 3) {
    Step 3 "Shervona" "One requirement, three API tests"
    Run ("& '{0}' -m pytest -k ""tc_api_043 or tc_api_024 or tc_api_042"" -v --tb=short" -f $Py)
    Say "TC-API-043: logged out, DELETE is blocked with 401."
    Say "TC-API-024: reading another user's task is blocked with 404."
    Say "TC-API-042: but deleting it returns 200, and the task is gone. That's DEF-005."
    Wait-Enter
}

# ------------------------------------------------------------------ 4  defect report (Syafiqah)
if ($From -le 4) {
    Step 4 "Syafiqah" "The defect report for DEF-005"
    Open-File "07_Test_Management\Defect_Reports.md" 75
    Info "Scroll to: DEF-005: Any logged-in user can delete another user's task through the API"
    Say  "Steps, expected versus actual result, severity Critical, priority High."
    Say  "The GET route checks the owner, but DELETE doesn't. Each endpoint must check on its own."
    Say  "After a fix, TC-API-042 becomes the regression check."
    Wait-Enter
}

# ------------------------------------------------------------------ 5  Selenium (Shervona)
if ($From -le 5) {
    Step 5 "Shervona" "Selenium + Page Object Model in Chrome"
    $env:HEADLESS = "0"
    Run ("& '{0}' -m pytest -m ui -k ""at_004"" -v --tb=line" -f $Py)
    Remove-Item Env:\HEADLESS -ErrorAction SilentlyContinue
    Say "Chrome drives itself. AT-004 fails: the same DEF-001, now end to end in a real browser."
    Wait-Enter
}

# ------------------------------------------------------------------ 6  traceability + CI (Nureen)
if ($From -le 6) {
    Step 6 "Nureen" "Traceability and CI"
    Invoke-Item (Join-Path $Root "07_Test_Management\PyTodo_Test_Management.xlsx")
    Info "Show the RTM sheet, then the Defect Log sheet."
    Say  "Every requirement traces to its tests, and every failed test traces to a defect."
    Wait-Enter "Press Enter to open the CI workflow"
    Open-File ".github\workflows\qa.yml"
    Say  "In CI, static analysis, unit and API regression tests run on every change, so a fixed bug can't quietly come back."
}

Write-Host ""
Write-Rule "DarkGreen"
Write-Host "  Demo finished. Back to the slides (slide 17)." -ForegroundColor Green
Write-Rule "DarkGreen"
