$ErrorActionPreference = 'Continue'
$bk  = 'C:\Users\Administrator\WorkBuddy\2026-12-18-21-49-36\startup-backup\round2'
$log = Join-Path $bk 'apply_result.txt'
$lines = @()
$lines += "Run at: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
$lines += "User: $([Security.Principal.WindowsIdentity]::GetCurrent().Name)"
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$lines += "IsAdmin: $admin"
if (-not $admin) {
    $lines += 'ABORT: not elevated. Right-click PowerShell -> Run as Administrator.'
    $lines | Out-File $log -Encoding UTF8
    exit 1
}

function Remove-RunValue($path, $name, $desc) {
    try {
        if (Get-ItemProperty -Path $path -Name $name -ErrorAction SilentlyContinue) {
            Remove-ItemProperty -Path $path -Name $name -ErrorAction Stop
            $script:lines += "OK   [Run] $desc"
        } else {
            $script:lines += "SKIP [Run] $desc (already absent)"
        }
    } catch {
        $script:lines += "FAIL [Run] $desc :: $($_.Exception.Message)"
    }
}

function Disable-Task($name) {
    try {
        $t = Get-ScheduledTask -TaskName $name -ErrorAction Stop
        if ($t.State -eq 'Disabled') {
            $script:lines += "SKIP [Task] $name (already disabled)"
        } else {
            Disable-ScheduledTask -TaskName $name -ErrorAction Stop | Out-Null
            $script:lines += "OK   [Task] $name -> disabled"
        }
    } catch {
        $script:lines += "FAIL [Task] $name :: $($_.Exception.Message)"
    }
}

function Set-Manual($name) {
    try {
        $s = Get-Service -Name $name -ErrorAction Stop
        if ($s.StartType -eq 'Manual') {
            $script:lines += "SKIP [Svc] $name (already Manual)"
        } else {
            Set-Service -Name $name -StartupType Manual -ErrorAction Stop
            $script:lines += "OK   [Svc] $name -> Manual"
        }
    } catch {
        $script:lines += "FAIL [Svc] $name :: $($_.Exception.Message)"
    }
}

# ---- 1. Run registry values ----
Remove-RunValue 'Registry::HKEY_USERS\S-1-5-18\Software\Microsoft\Windows\CurrentVersion\Run' 'Synapse3' 'Synapse3 (SYSTEM hive)'
Remove-RunValue 'Registry::HKEY_USERS\.DEFAULT\Software\Microsoft\Windows\CurrentVersion\Run' 'Synapse3' 'Synapse3 (.DEFAULT hive)'
Remove-RunValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' 'Everything' 'Everything (HKLM)'

# ---- 2. Scheduled tasks ----
Disable-Task 'WpsUpdateLogonTask_Administrator'
Disable-Task 'WpsUpdateTask_Administrator'
Disable-Task 'iTopEN ST2026 Task (One-Time)'
Disable-Task 'Office Actions Server'
Disable-Task 'Office Automatic Updates 2.0'
Disable-Task 'Office Background Push Maintenance'
Disable-Task 'Office Feature Updates Logon'
Disable-Task 'Office Startup Maintenance'

# ---- 3. Services -> Manual (batch A: left over from last round) ----
$batchA = @(
    'yy加载服务',
    'JellyfinServer',
    'Apple Mobile Device Service',
    'OfficePLUS Service',
    'gupdate',
    'gupdatem',
    'GoogleUpdaterService160.0.8193.0',
    'GoogleUpdaterInternalService160.0.8193.0',
    'edgeupdate',
    'edgeupdate1dca9622d64a17a'
)
# ---- 3b. Services -> Manual (batch B: newly selected this round) ----
$batchB = @(
    'LDPlayerSvr',
    'Razer Synapse Service',
    'RzActionSvc',
    'Razer Game Manager Service',
    'CodexSandboxService.OpenAI.Codex',
    'WSLService',
    'MapsBroker'
)
foreach ($s in ($batchA + $batchB)) { Set-Manual $s }

$lines += 'DONE'
$lines | Out-File $log -Encoding UTF8
$lines | ForEach-Object { Write-Host $_ }
