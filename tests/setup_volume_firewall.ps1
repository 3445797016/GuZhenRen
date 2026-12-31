# Run once in an elevated PowerShell 7. Never executes the provided file.
param([Parameter(Mandatory)][string]$Engine)
$ErrorActionPreference = 'Stop'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
if (![Security.Principal.WindowsPrincipal]::new($identity).IsInRole('Administrator')) {
    throw 'Administrator required to provision the two program rules'
}
$src = Get-Item -LiteralPath $Engine
if ($src.Extension -ne '.exe' -or $src.FullName.StartsWith('\') -or
    [IO.DriveInfo]::new($src.PSDrive.Root).DriveType -ne 'Fixed') { throw 'Local exe required' }
$dir = Join-Path $env:ProgramFiles 'GuVolume199'
$dest = Join-Path $dir 'Godot-Volume199.exe'
if (Test-Path -LiteralPath $dir) { throw 'Dedicated folder already exists. No changes made.' }
$created = @()
New-Item -ItemType Directory -Path $dir | Out-Null
try {
    foreach ($direction in 'Inbound','Outbound') {
        $name = "GuVolume199-$direction"
        $created += New-NetFirewallRule -Name $name -DisplayName $name -Program $dest -Direction $direction -Action Block -Profile Any -Enabled True -PolicyStore PersistentStore
    }
    [IO.File]::Copy($src.FullName,$dest,$false)
    Write-Output $dest
} catch {
    foreach ($rule in $created) { $rule | Remove-NetFirewallRule }
    if (!(Test-Path -LiteralPath $dest)) { [IO.Directory]::Delete($dir,$false) }
    throw
}
