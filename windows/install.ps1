param([switch]$ApplyOnly)
$ErrorActionPreference = 'Stop'
$python = (Get-Command python.exe).Source
& $python -X utf8 "$PSScriptRoot\install.py"
if ($LASTEXITCODE) { throw 'Workflow installation failed' }
if ($ApplyOnly) { return }

$user = [Security.Principal.WindowsIdentity]::GetCurrent()
$name = "Agent workflows - $($user.User.Value)"
$action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -Argument (
    '-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "{0}\sync.ps1"' -f $PSScriptRoot
) -WorkingDirectory (Split-Path -Parent $PSScriptRoot)
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $user.Name
$trigger.Delay = 'PT30S'
$principal = New-ScheduledTaskPrincipal -UserId $user.Name -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force
