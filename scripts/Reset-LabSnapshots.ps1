#Requires -Version 5.1
<#
.SYNOPSIS
    Reverts every lab VM to its clean-base snapshot between repetitions, using VMware's vmrun CLI.

.DESCRIPTION
    This is test-harness tooling, not part of the manual-vs-scripted comparison itself  -  Section
    3.6.3 requires every repetition (manual or scripted) to start from an identical snapshot, and
    doing that by hand in the VMware Workstation GUI for seven VMs between every run is itself a
    source of error. Reverting is identical regardless of which build method is about to be
    timed, so automating it does not bias the comparison.

.PARAMETER ConfigPath
    Path to a .psd1 file returning a hashtable with a 'VMs' array of @{ Name; VmxPath;
    SnapshotName }. See config/Vmx.psd1 for the schema (fill in your own .vmx paths  -  these are
    specific to where you created the VMs locally and are not committed).

.PARAMETER VmrunPath
    Path to vmrun.exe. Defaults to its standard VMware Workstation install location.

.EXAMPLE
    .\Reset-LabSnapshots.ps1 -ConfigPath .\config\Vmx.psd1
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -Path $_ -PathType Leaf })]
    [string]$ConfigPath,

    [Parameter()]
    [string]$VmrunPath = "${env:ProgramFiles(x86)}\VMware\VMware Workstation\vmrun.exe"
)

if (-not (Test-Path -Path $VmrunPath)) {
    throw "vmrun.exe not found at '$VmrunPath'. Pass -VmrunPath, or install VMware Workstation Pro."
}

$config = Import-PowerShellDataFile -Path $ConfigPath
$results = [System.Collections.Generic.List[pscustomobject]]::new()

foreach ($vm in $config.VMs) {
    if ($PSCmdlet.ShouldProcess($vm.Name, "Revert to snapshot '$($vm.SnapshotName)'")) {
        & $VmrunPath -T ws revertToSnapshot $vm.VmxPath $vm.SnapshotName
        $success = $LASTEXITCODE -eq 0
    }
    else {
        $success = $true
    }

    $results.Add([pscustomobject]@{
        Name     = $vm.Name
        Snapshot = $vm.SnapshotName
        Reverted = $success
    })
}

$results
