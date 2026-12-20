$ErrorActionPreference = 'Continue'
$bk  = 'C:\Users\Administrator\WorkBuddy\2026-12-18-21-49-36\startup-backup'
$log = Join-Path $bk 'apply_result.txt'
$lines = @()
$lines += "Run at: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
$lines += "User: $([Security.Principal.WindowsIdentity]::GetCurrent().Name)"
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$lines += "IsAdmin: $admin"

if (-not $admin) {
    $lines += 'ABORT: please run this script as Administrator.'
    $lines | Out-File $log -Encoding UTF8
    Write-Host 'ABORT: not elevated. Right-click PowerShell -> Run as Administrator.'
    exit 1
}

# 1. Synapse3 under SYSTEM / .DEFAULT hives
foreach ($hive in @(
    'Registry::HKEY_USERS\S-1-5-18\Software\Microsoft\Windows\CurrentVersion\Run',
    'Registry::HKEY_USERS\.DEFAULT\Software\Microsoft\Windows\CurrentVersion\Run'
)) {
    try {
        if (Get-ItemProperty -Path $hive -Name 'Synapse3' -ErrorAction SilentlyContinue) {
            Remove-ItemProperty -Path $hive -Name 'Synapse3' -ErrorAction Stop
            $lines += "OK registry: $hive :: Synapse3"
        } else {
            $lines += "SKIP registry: $hive :: Synapse3 (not found)"
        }
    } catch {
        $lines += "FAIL registry: $hive :: $($_.Exception.Message)"
    }
}

# 2. Scheduled tasks
foreach ($t in @('WpsUpdateLogonTask_Administrator', 'iTopEN ST2026 Task (One-Time)')) {
    try {
        Disable-ScheduledTask -TaskName $t -ErrorAction Stop | Out-Null
        $lines += "OK task disabled: $t"
    } catch {
        $lines += "FAIL task: $t :: $($_.Exception.Message)"
    }
}

# 3. Services -> Manual (names read from backup CSV to avoid encoding issues)
$csv = Join-Path $bk 'services_before.csv'
if (Test-Path $csv) {
    foreach ($row in (Import-Csv $csv -Encoding UTF8)) {
        $s = $row.Name
        try {
            Set-Service -Name $s -StartupType Manual -ErrorAction Stop
            $lines += "OK service manual: $s"
        } catch {
            $lines += "FAIL service: $s :: $($_.Exception.Message)"
        }
    }
} else {
    $lines += "FAIL: backup CSV not found: $csv"
}

$lines += 'DONE'
$lines | Out-File $log -Encoding UTF8
$lines | ForEach-Object { Write-Host $_ }
