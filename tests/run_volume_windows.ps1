# Requires PowerShell 7. Does not install rules or change network settings.
param([Parameter(Mandatory)][string]$Engine, [switch]$CheckOnly)
$ErrorActionPreference = 'Stop'

function Assert-EngineBlock([string]$Program) {
    if (-not $IsWindows) { throw 'Windows required' }
    foreach ($name in 'BFE','MpsSvc') {
        if ((Get-Service -Name $name).Status -ne 'Running') { throw "Missing service $name" }
    }
    $profiles = @(Get-NetFirewallProfile -PolicyStore ActiveStore)
    foreach ($name in 'Domain','Private','Public') {
        $selected = @($profiles | Where-Object Name -eq $name)
        if ($selected.Count -ne 1 -or "$($selected[0].Enabled)" -ne 'True' -or
            $selected[0].DisabledInterfaceAliases -match '[^ ]') { throw "Unverified profile $name" }
    }
    foreach ($direction in 'Inbound','Outbound') {
        $rule = @(Get-NetFirewallRule -PolicyStore ActiveStore -Name "GuVolume199-$direction")
        if ($rule.Count -ne 1) { throw "Missing unique $direction rule" }
        $r = $rule[0]
        if ($r.Enabled -ne 'True' -or $r.Direction -ne $direction -or $r.Action -ne 'Block' -or
            $r.Profile -ne 'Any' -or $r.EnforcementStatus -ne 'Full' -or $r.PrimaryStatus -ne 'OK') {
            throw "Inactive $direction block"
        }
        $app = $r | Get-NetFirewallApplicationFilter
        $addr = $r | Get-NetFirewallAddressFilter
        $ports = $r | Get-NetFirewallPortFilter
        if (@($app).Count -ne 1 -or $app.Program -ne $Program) { throw "Wrong $direction program" }
        foreach ($field in @($app.Package, $addr.LocalAddress, $addr.RemoteAddress,
            $ports.Protocol, $ports.LocalPort, $ports.RemotePort,
            ($r | Get-NetFirewallServiceFilter).Service,
            ($r | Get-NetFirewallInterfaceFilter).InterfaceAlias,
            ($r | Get-NetFirewallInterfaceTypeFilter).InterfaceType)) {
            if (@($field).Count -ne 1 -or "$field" -ne 'Any') { throw "Scoped $direction block" }
        }
    }
}

$exe = (Get-Item -LiteralPath $Engine).FullName
if ([IO.Path]::GetExtension($exe) -ne '.exe') { throw 'Expected a local executable' }
if ([IO.Path]::GetFileName($exe) -ne 'Godot-Volume199.exe') { throw 'Use dedicated Godot-Volume199.exe' }
Assert-EngineBlock $exe
if ($CheckOnly) { Write-Output 'Godot program rules verified'; return }
$project = Split-Path $PSScriptRoot
if (!(Test-Path "$project/.godot/global_script_class_cache.cfg")) { throw 'Missing imports' }
$report = Join-Path ([IO.Path]::GetTempPath()) ("volume199-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $report | Out-Null
Write-Output $report
$start = [Diagnostics.ProcessStartInfo]::new($exe)
$start.UseShellExecute = $false
$start.WorkingDirectory = $project
foreach ($key in 'APPDATA','LOCALAPPDATA','TMP','TEMP') { $start.Environment[$key] = $report }
$start.Environment['GU_VOLUME_QA'] = Join-Path $report 'frames'
foreach ($arg in @('--path',$project,'--rendering-method','gl_compatibility','--resolution','1280x720',
    '--audio-driver','Dummy','--log-file',"$report/engine.log",'--script','res://tests/volume_walkthrough.gd')) {
    $start.ArgumentList.Add($arg)
}
Assert-EngineBlock $exe
$engineProcess = [Diagnostics.Process]::Start($start)
try {
    while (!$engineProcess.WaitForExit(1000)) {
        Assert-EngineBlock $exe
    }
    Assert-EngineBlock $exe
    Set-Content "$report/exitcode.txt" $engineProcess.ExitCode -Encoding ascii
} finally {
    if (!$engineProcess.HasExited) { $engineProcess.Kill($true) }
    $engineProcess.Dispose()
}
python "$PSScriptRoot/verify_offline_qa.py" $report
if ($LASTEXITCODE -ne 0) { throw "Verification failed. Inspect $report" }
