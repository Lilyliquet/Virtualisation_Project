function Test-Network {
    <#
    .SYNOPSIS
        Runs the functional connectivity and service checks defined for the project network.

    .DESCRIPTION
        Reads a list of checks (ping, DNS, HTTP and SMB share access) from a configuration data
        file and runs each one, returning a pass/fail result per check. This is the automated
        acceptance test described in the methodology (Chapter 3, Section 3.8.6): a full pass is
        the end condition used when timing a scripted or manual deployment, and the results are
        also written to a CSV log under results/ for the evaluation in later chapters.

    .PARAMETER ConfigPath
        Path to a .psd1 file that returns a hashtable with Ping, Dns, Http and Shares arrays.
        See config/NetworkConfig.psd1 for the schema.

    .PARAMETER LogPath
        Folder the timestamped CSV result log is written to. Defaults to '.\results'.

    .OUTPUTS
        One [pscustomobject] per check, with Test, Target, Expected, Actual, Result
        ('Pass'/'Fail') and Timestamp.

    .EXAMPLE
        Test-Network -ConfigPath '.\config\NetworkConfig.psd1'
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateScript({ Test-Path -Path $_ -PathType Leaf })]
        [string]$ConfigPath,

        [Parameter()]
        [string]$LogPath = '.\results'
    )

    $config = Import-PowerShellDataFile -Path $ConfigPath
    $results = [System.Collections.Generic.List[pscustomobject]]::new()
    $timestamp = Get-Date

    foreach ($target in $config.Ping) {
        $ok = Test-Connection -ComputerName $target -Count 2 -Quiet -ErrorAction SilentlyContinue
        $results.Add([pscustomobject]@{
            Test      = 'Ping'
            Target    = $target
            Expected  = 'Reachable'
            Actual    = if ($ok) { 'Reachable' } else { 'Unreachable' }
            Result    = if ($ok) { 'Pass' } else { 'Fail' }
            Timestamp = $timestamp
        })
    }

    foreach ($entry in $config.Dns) {
        $resolved = $null
        try {
            $resolved = (Resolve-DnsName -Name $entry.Name -ErrorAction Stop | Where-Object { $_.IPAddress } | Select-Object -First 1 -ExpandProperty IPAddress)
        }
        catch {
            $resolved = $null
        }
        $results.Add([pscustomobject]@{
            Test      = 'DNS'
            Target    = $entry.Name
            Expected  = $entry.ExpectedIP
            Actual    = $resolved
            Result    = if ($resolved -eq $entry.ExpectedIP) { 'Pass' } else { 'Fail' }
            Timestamp = $timestamp
        })
    }

    foreach ($url in $config.Http) {
        $statusCode = $null
        try {
            $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10
            $statusCode = $response.StatusCode
        }
        catch {
            $statusCode = $null
        }
        $results.Add([pscustomobject]@{
            Test      = 'HTTP'
            Target    = $url
            Expected  = 200
            Actual    = $statusCode
            Result    = if ($statusCode -eq 200) { 'Pass' } else { 'Fail' }
            Timestamp = $timestamp
        })
    }

    foreach ($share in $config.Shares) {
        $accessible = Test-Path -Path $share
        $results.Add([pscustomobject]@{
            Test      = 'FileShare'
            Target    = $share
            Expected  = 'Accessible'
            Actual    = if ($accessible) { 'Accessible' } else { 'NotAccessible' }
            Result    = if ($accessible) { 'Pass' } else { 'Fail' }
            Timestamp = $timestamp
        })
    }

    if (-not (Test-Path -Path $LogPath)) {
        New-Item -Path $LogPath -ItemType Directory -Force | Out-Null
    }
    $logFile = Join-Path $LogPath "test-network-$($timestamp.ToString('yyyyMMdd-HHmmss')).csv"
    $results | Export-Csv -Path $logFile -NoTypeInformation

    $results
}
