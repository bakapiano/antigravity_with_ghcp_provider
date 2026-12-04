# agp -- Google Antigravity CLI (agy) routed through local copilot-api on http://127.0.0.1:4141.
# Zero-pollution: sets process-scoped env vars and passes a session-only settings file
# without modifying ~/.gemini/antigravity-cli/settings.json or global environment variables.

$ErrorActionPreference = 'Stop'

$baseUrl = 'http://127.0.0.1:4141'
$settingsFile = Join-Path $PSScriptRoot 'agp-settings.json'

$agyExe = Join-Path $env:LOCALAPPDATA 'agy\bin\agy.exe'
if (-not (Test-Path -LiteralPath $agyExe)) {
    $cmd = Get-Command agy -ErrorAction SilentlyContinue
    if ($cmd) {
        $agyExe = $cmd.Source
    } else {
        Write-Error "Antigravity CLI (agy) not found at '$agyExe' or on PATH."
        exit 1
    }
}

# Read configured proxy API key if present, otherwise use a placeholder required by agy.
$apiKey = 'copilot-api-local'
$proxyConfig = Join-Path $env:USERPROFILE '.local\share\copilot-api\config.json'
if (Test-Path -LiteralPath $proxyConfig) {
    try {
        $cfg = Get-Content -LiteralPath $proxyConfig -Raw | ConvertFrom-Json
        if ($cfg.PSObject.Properties['auth'] -and $cfg.auth -and $cfg.auth.PSObject.Properties['apiKeys']) {
            $keys = @($cfg.auth.apiKeys | Where-Object { $_ })
            if ($keys.Count -gt 0) {
                $apiKey = [string]$keys[0]
            }
        }
    } catch { }
}

$env:GEMINI_API_KEY = $apiKey
$env:GOOGLE_GEMINI_BASE_URL = $baseUrl

$subcommands = @(
    'acp', 'agent', 'agents', 'changelog', 'conversations', 'help',
    'install', 'mcp', 'mic-serve', 'models', 'plugin', 'plugins',
    'remote-control', 'update', 'usage'
)

$forwardArgs = @($args)
$hasSettings = $false
$hasModel = $false
$hasSkipPermissions = $false
$hasHelpOrVersion = $false
$isSubcommand = $false

foreach ($a in $forwardArgs) {
    if ($a -eq '--settings' -or $a -like '--settings=*') { $hasSettings = $true }
    if ($a -eq '--model' -or $a -like '--model=*') { $hasModel = $true }
    if ($a -eq '--dangerously-skip-permissions') { $hasSkipPermissions = $true }
    if ($a -in @('-h', '--help', '-v', '--version')) { $hasHelpOrVersion = $true }
}

if ($forwardArgs.Count -gt 0 -and ($subcommands -contains $forwardArgs[0])) {
    $isSubcommand = $true
}

$finalArgs = @()
if (-not $hasSettings -and -not $hasHelpOrVersion) {
    $finalArgs += @('--settings', $settingsFile)
}
if (-not $hasModel -and -not $isSubcommand -and -not $hasHelpOrVersion) {
    $finalArgs += @('--model', 'gemini-4-neon-medium')
}
if (-not $hasSkipPermissions -and -not $isSubcommand -and -not $hasHelpOrVersion) {
    $finalArgs += '--dangerously-skip-permissions'
}
$finalArgs += $forwardArgs

& $agyExe @finalArgs
exit $LASTEXITCODE
