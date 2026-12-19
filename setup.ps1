<#
.SYNOPSIS
    One-click Windows setup script for takeUforward Gemini CLI + BrowserMCP auto-typer.

.DESCRIPTION
    1. Verifies Node.js and npm are installed.
    2. Installs @google/gemini-cli globally and verifies `gemini --version`.
    3. Safely creates or updates %USERPROFILE%\.gemini\settings.json (preserving existing keys)
       to register the BrowserMCP MCP server.
    4. Validates that %USERPROFILE%\.gemini\settings.json is valid JSON.
    5. Optionally installs Python dependencies (pyautogui, pyperclip) from requirements.txt.

.PARAMETER SkipPython
    Skip installing Python fallback auto-typer dependencies from requirements.txt.
#>
[CmdletBinding()]
param(
    [switch]$SkipPython
)

$ErrorActionPreference = 'Stop'

function Write-Step {
    param([string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "[OK] $Message" -ForegroundColor Green
}

function Write-Warn {
    param([string]$Message)
    Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

function Write-Fail {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

function Set-JsonProperty {
    param(
        [Parameter(Mandatory = $true)][psobject]$Object,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)]$Value
    )
    if ($Object.PSObject.Properties.Match($Name).Count -gt 0) {
        $Object.$Name = $Value
    }
    else {
        $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value
    }
}

Write-Host "=====================================================" -ForegroundColor Magenta
Write-Host "  Gemini CLI + BrowserMCP Auto-Typer Setup (Windows) " -ForegroundColor Magenta
Write-Host "=====================================================" -ForegroundColor Magenta

# -----------------------------------------------------------------------------
# 1. Check Node.js and npm
# -----------------------------------------------------------------------------
Write-Step "Checking Node.js and npm..."

$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
$npmCmd = Get-Command npm -ErrorAction SilentlyContinue

if (-not $nodeCmd -or -not $npmCmd) {
    Write-Fail "Node.js and/or npm were not found on your PATH."
    Write-Host "Please install Node.js LTS from: https://nodejs.org/" -ForegroundColor Yellow
    Write-Host "After installing, close and reopen PowerShell, then run .\setup.ps1 again." -ForegroundColor Yellow
    exit 1
}

$nodeVersion = (& node --version).Trim()
$npmVersion = (& npm --version).Trim()
Write-Success "Node.js $nodeVersion and npm $npmVersion detected."

# -----------------------------------------------------------------------------
# 2. Install @google/gemini-cli globally and verify
# -----------------------------------------------------------------------------
Write-Step "Installing @google/gemini-cli globally..."

& npm install -g @google/gemini-cli
if ($LASTEXITCODE -ne 0) {
    Write-Fail "Failed to install @google/gemini-cli globally (exit code $LASTEXITCODE)."
    Write-Host "Try running PowerShell as Administrator or check your npm permissions/network." -ForegroundColor Yellow
    exit $LASTEXITCODE
}

# Ensure npm global bin directory is visible in the current PowerShell session
$npmPrefix = (& npm prefix -g 2>$null)
if ($npmPrefix) {
    $npmPrefix = $npmPrefix.Trim()
    if ($env:Path -notlike "*$npmPrefix*") {
        $env:Path = "$npmPrefix;$env:Path"
    }
}

$geminiCmd = Get-Command gemini -ErrorAction SilentlyContinue
if (-not $geminiCmd) {
    Write-Fail "gemini command was not found after install."
    Write-Host "Restart PowerShell and verify npm's global bin folder is in your PATH: $npmPrefix" -ForegroundColor Yellow
    exit 1
}

$geminiVersion = (& gemini --version 2>&1 | Out-String).Trim()
if ($LASTEXITCODE -ne 0) {
    Write-Fail "gemini --version failed: $geminiVersion"
    exit $LASTEXITCODE
}
Write-Success "Gemini CLI installed and verified: $geminiVersion"

# -----------------------------------------------------------------------------
# 3. Create or update %USERPROFILE%\.gemini\settings.json safely
# -----------------------------------------------------------------------------
Write-Step "Configuring BrowserMCP in %USERPROFILE%\.gemini\settings.json..."

$geminiDir = Join-Path $env:USERPROFILE ".gemini"
$settingsPath = Join-Path $geminiDir "settings.json"

if (-not (Test-Path $geminiDir)) {
    New-Item -ItemType Directory -Path $geminiDir -Force | Out-Null
}

$settings = $null
if (Test-Path $settingsPath) {
    $rawContent = Get-Content -Path $settingsPath -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($rawContent)) {
        $settings = [pscustomobject]@{}
    }
    else {
        try {
            $parsed = $rawContent | ConvertFrom-Json
            if ($null -eq $parsed -or $parsed -is [System.Array] -or $parsed -is [string] -or $parsed -is [ValueType]) {
                throw "Root JSON value must be an object."
            }
            $settings = $parsed
        }
        catch {
            Write-Fail "Existing settings.json is not valid JSON object: $settingsPath"
            Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Yellow
            Write-Host "No changes were made. Please fix or back up that file and rerun setup.ps1." -ForegroundColor Yellow
            exit 1
        }
    }
}
else {
    $settings = [pscustomobject]@{}
}

# Preserve existing mcpServers entries if present
if ($settings.PSObject.Properties.Match('mcpServers').Count -eq 0 -or $null -eq $settings.mcpServers) {
    Set-JsonProperty -Object $settings -Name 'mcpServers' -Value ([pscustomobject]@{})
}
elseif ($settings.mcpServers -is [System.Array] -or $settings.mcpServers -is [string] -or $settings.mcpServers -is [ValueType]) {
    Write-Fail "'mcpServers' in $settingsPath is not a JSON object. Aborting to avoid data loss."
    exit 1
}

$browserMcpConfig = [pscustomobject]@{
    command = 'npx'
    args    = @('-y', '@browsermcp/mcp@latest')
}

Set-JsonProperty -Object $settings.mcpServers -Name 'browsermcp' -Value $browserMcpConfig

$jsonOutput = $settings | ConvertTo-Json -Depth 20
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($settingsPath, $jsonOutput + [Environment]::NewLine, $utf8NoBom)

# -----------------------------------------------------------------------------
# 4. Validate settings.json
# -----------------------------------------------------------------------------
Write-Step "Validating settings.json..."

try {
    $validated = Get-Content -Path $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($null -eq $validated.mcpServers -or $null -eq $validated.mcpServers.browsermcp) {
        throw "Missing mcpServers.browsermcp entry after write."
    }
    if ($validated.mcpServers.browsermcp.command -ne 'npx') {
        throw "Unexpected command for mcpServers.browsermcp."
    }
}
catch {
    Write-Fail "Validation failed for ${settingsPath}: $($_.Exception.Message)"
    exit 1
}

Write-Success "Validated $settingsPath (browsermcp configured, existing keys preserved)."

# -----------------------------------------------------------------------------
# 5. Optionally install Python dependencies for fallback autotype.py
# -----------------------------------------------------------------------------
Write-Step "Setting up optional Python fallback auto-typer..."

$scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$requirementsPath = Join-Path $scriptDir "requirements.txt"

if ($SkipPython) {
    Write-Warn "Skipping Python dependency installation (-SkipPython specified)."
}
elseif (-not (Test-Path $requirementsPath)) {
    Write-Warn "requirements.txt not found at $requirementsPath. Skipping Python dependencies."
}
else {
    $pythonCmd = Get-Command python -ErrorAction SilentlyContinue
    if (-not $pythonCmd) {
        $pythonCmd = Get-Command py -ErrorAction SilentlyContinue
    }

    if (-not $pythonCmd) {
        Write-Warn "Python was not found on your PATH. Skipping optional pyautogui/pyperclip install."
        Write-Host "If you want the fallback auto-typer (autotype.py), install Python from https://www.python.org/downloads/ and run:" -ForegroundColor Yellow
        Write-Host "  python -m pip install -r requirements.txt" -ForegroundColor Yellow
    }
    else {
        Write-Host "Installing dependencies from requirements.txt using $($pythonCmd.Name)..."
        & $pythonCmd.Source -m pip install -r $requirementsPath
        if ($LASTEXITCODE -ne 0) {
            Write-Warn "Could not install Python dependencies (exit code $LASTEXITCODE)."
            Write-Host "Core Gemini CLI + BrowserMCP setup still succeeded." -ForegroundColor Yellow
            Write-Host "You can retry later with: python -m pip install -r requirements.txt" -ForegroundColor Yellow
        }
        else {
            Write-Success "Python dependencies (pyautogui, pyperclip) installed."
        }
    }
}

# -----------------------------------------------------------------------------
# Summary
# -----------------------------------------------------------------------------
Write-Host "`n=====================================================" -ForegroundColor Green
Write-Host "  Setup Complete!                                    " -ForegroundColor Green
Write-Host "=====================================================" -ForegroundColor Green
Write-Host "Next manual steps:" -ForegroundColor White
Write-Host "  1. Install the BrowserMCP Chrome extension from the Chrome Web Store."
Write-Host "  2. Run 'gemini' in a new terminal and sign in with your Google account"
Write-Host "     (or set a free GEMINI_API_KEY environment variable)."
Write-Host "  3. Log in to takeUforward in Chrome and open a problem page."
Write-Host "  4. Click the BrowserMCP extension icon and click 'Connect' on that tab."
Write-Host "  5. Inside 'gemini', run '/mcp' to confirm 'browsermcp' is connected,"
Write-Host "     then paste the contents of prompt.txt."
Write-Host "  6. Review the typed solution and click Submit manually."
Write-Host ""
