#Requires -Version 5.1
<#
.SYNOPSIS
    Runs the Nmap exposure scans described in the methodology (Section 3.8.4) and appends the
    result to results/exposure-log.csv.

.DESCRIPTION
    Runs a TCP SYN scan of all 65,535 ports and a UDP scan of the most common ports, with
    service detection, against one or more targets, using the same scan profile every time so
    repetitions are comparable. Requires Nmap (nmap.org) to be installed and on PATH, and an
    elevated PowerShell session (SYN scans need raw-socket access).

.PARAMETER Run
    The repetition number, recorded in the log (see docs/evaluation/measurement-log-templates.md).

.PARAMETER HardeningState
    'Before' or 'After' the security baseline is applied (Section 3.7, H3).

.PARAMETER ScanOrigin
    Where the scan is run from, e.g. 'LAN' or 'DMZ'  -  must match the host you actually run this
    on, since Nmap reports what that host can reach, not an abstract network location.

.PARAMETER Targets
    One or more IP addresses or hostnames to scan.

.PARAMETER LogPath
    Folder the exposure-log.csv is appended to. Defaults to '.\results'.

.EXAMPLE
    .\Invoke-ExposureScan.ps1 -Run 1 -HardeningState Before -ScanOrigin LAN -Targets '10.10.10.10','10.10.10.12','10.10.20.10'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [int]$Run,

    [Parameter(Mandatory)]
    [ValidateSet('Before', 'After')]
    [string]$HardeningState,

    [Parameter(Mandatory)]
    [string]$ScanOrigin,

    [Parameter(Mandatory)]
    [string[]]$Targets,

    [Parameter()]
    [string]$LogPath = '.\results'
)

if (-not (Get-Command -Name nmap -ErrorAction SilentlyContinue)) {
    throw "Nmap was not found on PATH. Install it from https://nmap.org/download.html before running this script."
}

if (-not (Test-Path -Path $LogPath)) {
    New-Item -Path $LogPath -ItemType Directory -Force | Out-Null
}

$results = [System.Collections.Generic.List[pscustomobject]]::new()

foreach ($target in $Targets) {
    $xmlPath = Join-Path $LogPath "nmap-$($target -replace '[^\w.-]','_')-$(Get-Date -Format 'yyyyMMdd-HHmmss').xml"

    # -sS: TCP SYN scan, all ports. -sU: UDP scan of the 100 most common ports (--top-ports 100).
    # -sV: service/version detection. -oX: XML output for reliable parsing.
    & nmap -sS -p- -sU --top-ports 100 -sV -oX $xmlPath $target | Out-Null

    [xml]$report = Get-Content -Path $xmlPath
    $ports = $report.nmaprun.host.ports.port
    $openTcp = @($ports | Where-Object { $_.protocol -eq 'tcp' -and $_.state.state -eq 'open' })
    $openUdp = @($ports | Where-Object { $_.protocol -eq 'udp' -and $_.state.state -eq 'open' })

    $results.Add([pscustomobject]@{
        Run            = $Run
        HardeningState = $HardeningState
        ScanOrigin     = $ScanOrigin
        TargetHost     = $target
        OpenTcpPorts   = ($openTcp.portid -join ';')
        OpenUdpPorts   = ($openUdp.portid -join ';')
        Notes          = "Raw XML: $xmlPath"
    })
}

$logFile = Join-Path $LogPath 'exposure-log.csv'
$writeHeader = -not (Test-Path -Path $logFile)
$results | Export-Csv -Path $logFile -NoTypeInformation -Append:(!$writeHeader)

$results
