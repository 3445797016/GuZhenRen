# Policy tests only. No network or executable required.
$ErrorActionPreference = 'Stop'
function Get-Service($Name) { @{Status='Running'} }
function Get-NetFirewallProfile($PolicyStore) {
    foreach ($n in 'Domain','Private','Public') { [pscustomobject]@{Name=$n;Enabled=$true} }
}
function Get-NetFirewallRule($Name,$PolicyStore) {
    @{Direction=$Name.Split('-')[-1];Enabled='True';Action=$action;Profile='Any';EnforcementStatus='Full';PrimaryStatus='OK'}
}
function Get-NetFirewallApplicationFilter { @{Program=$path;Package='Any'} }
function Get-NetFirewallAddressFilter { @{LocalAddress='Any';RemoteAddress=$remote} }
function Get-NetFirewallPortFilter { @{Protocol='Any';LocalPort='Any';RemotePort='Any'} }
function Get-NetFirewallServiceFilter { @{Service='Any'} }
function Get-NetFirewallInterfaceFilter { @{InterfaceAlias='Any'} }
function Get-NetFirewallInterfaceTypeFilter { @{InterfaceType='Any'} }
$path = Join-Path $env:TEMP ("qa-" + [guid]::NewGuid() + "\Godot-Volume199.exe")
$action = 'Block'
$remote = 'Any'
$runner = Join-Path $PSScriptRoot 'run_volume_windows.ps1'
$testFile = New-Item -Path $path -ItemType File -Force
try {
    & $runner -Engine $testFile.FullName -CheckOnly
    foreach ($case in 'allow','scoped','other') {
        $action = if ($case -eq 'allow') {'Allow'} else {'Block'}
        $remote = if ($case -eq 'scoped') {'LocalSubnet'} else {'Any'}
        if ($case -eq 'other') { $path = 'other.exe' }
        $rejected = $false
        try { & $runner -Engine $testFile.FullName -CheckOnly }
        catch { $rejected = $_.Exception.Message -match '^(Wrong|Inactive|Scoped) Inbound' }
        if (!$rejected) { throw "Failed case $case" }
        Write-Output "Rejected $case"
    }
} finally {
    Remove-Item -LiteralPath $testFile.FullName
    [IO.Directory]::Delete($testFile.DirectoryName,$false)
}
