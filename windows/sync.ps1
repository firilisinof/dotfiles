$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$env:GIT_TERMINAL_PROMPT = '0'
$env:GCM_INTERACTIVE = 'never'
$log = "$HOME\.local\share\agent-workflows\sync.log"
try {
    $branch = git -C $root branch --show-current
    if ($LASTEXITCODE -or $branch -ne 'main') { throw 'Switch to main before syncing.' }
    $changes = git -C $root status --porcelain
    if ($LASTEXITCODE -or $changes) { throw 'Commit or move local edits before syncing.' }
    git -C $root pull --ff-only origin main
    if ($LASTEXITCODE) { throw 'Fast-forward pull failed.' }
    & "$PSScriptRoot\install.ps1" -ApplyOnly 2>> $log
    $head = git -C $root rev-parse HEAD
    "$(Get-Date -Format o) Installed $head" | Set-Content -LiteralPath $log
} catch {
    "$(Get-Date -Format o) $_" | Add-Content -LiteralPath $log
    throw
}
