$ErrorActionPreference = 'Continue'
$bk  = 'C:\Users\Administrator\WorkBuddy\2026-12-18-21-49-36\startup-backup\round3'
$log = Join-Path $bk 'fix_result.txt'
$lines = @()
$lines += "Run at: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
$lines += "User: $([Security.Principal.WindowsIdentity]::GetCurrent().Name)"
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$lines += "IsAdmin: $admin"
if (-not $admin) {
    $lines += 'ABORT: not elevated.'
    $lines | Out-File $log -Encoding UTF8
    exit 1
}

# 1. yy service - name read from backup CSV to avoid encoding issue
$csv = Join-Path $bk 'services_before.csv'
$yyName = $null
if (Test-Path $csv) {
    foreach ($row in (Import-Csv $csv -Encoding UTF8)) {
        if ($row.Name -like 'yy*') { $yyName = $row.Name; break }
    }
}
if ($yyName) {
    try {
        $s = Get-Service -Name $yyName -ErrorAction Stop
        if ($s.StartType -eq 'Manual') {
            $lines += "SKIP [Svc] yy service (already Manual)"
        } else {
            Set-Service -Name $yyName -StartupType Manual -ErrorAction Stop
            $lines += "OK   [Svc] yy service -> Manual (name from CSV)"
        }
    } catch {
        $lines += "FAIL [Svc] yy service ($yyName) :: $($_.Exception.Message)"
    }
} else {
    $lines += "FAIL [Svc] yy service name not found in CSV"
}

# 2. Office tasks - with -TaskPath
$office = @(
    'Office Actions Server',
    'Office Automatic Updates 2.0',
    'Office Background Push Maintenance',
    'Office Feature Updates Logon',
    'Office Startup Maintenance'
)
foreach ($name in $office) {
    try {
        $t = Get-ScheduledTask -TaskName $name -TaskPath '\Microsoft\Office\' -ErrorAction Stop
        if ($t.State -eq 'Disabled') {
            $lines += "SKIP [Task] $name (already disabled)"
        } else {
            Disable-ScheduledTask -TaskName $name -TaskPath '\Microsoft\Office\' -ErrorAction Stop | Out-Null
            $lines += "OK   [Task] $name -> disabled"
        }
    } catch {
        $lines += "FAIL [Task] $name :: $($_.Exception.Message)"
    }
}

$lines += 'DONE'
$lines | Out-File $log -Encoding UTF8
$lines | ForEach-Object { Write-Host $_ }
