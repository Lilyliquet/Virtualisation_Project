#Requires -Version 5.1
<#
.SYNOPSIS
    Produces the descriptive statistics and exploratory comparison the methodology (Section 3.10)
    requires, from the raw logs under results/.

.DESCRIPTION
    Reads results/deployment-time-log.csv and results/configuration-errors-log.csv (the other
    logs in docs/evaluation/measurement-log-templates.md can be added the same way once they
    exist) and reports, per BuildMethod: mean, median, standard deviation and range  -  plus the
    absolute and percentage difference between Manual and Scripted, and an exploratory
    Mann-Whitney U test (Section 3.10: "treated as exploratory only" given the small sample size).
    Writes a Markdown summary to results/summary-report.md and also returns the stats as objects.

.PARAMETER ResultsPath
    Folder containing the raw CSV logs. Defaults to '.\results'.

.EXAMPLE
    .\Analyze-Results.ps1
#>
[CmdletBinding()]
param(
    [Parameter()]
    [string]$ResultsPath = '.\results'
)

function Get-DescriptiveStats {
    param([double[]]$Values)

    if (-not $Values -or $Values.Count -eq 0) {
        return [pscustomobject]@{ Count = 0; Mean = $null; Median = $null; StdDev = $null; Min = $null; Max = $null; Range = $null }
    }

    $sorted = $Values | Sort-Object
    $count = $sorted.Count
    $mean = ($sorted | Measure-Object -Average).Average
    $median = if ($count % 2 -eq 0) {
        ($sorted[$count / 2 - 1] + $sorted[$count / 2]) / 2
    }
    else {
        $sorted[[math]::Floor($count / 2)]
    }
    $variance = (($sorted | ForEach-Object { [math]::Pow($_ - $mean, 2) }) | Measure-Object -Sum).Sum / [math]::Max(1, $count - 1)
    $stdDev = [math]::Sqrt($variance)

    [pscustomobject]@{
        Count  = $count
        Mean   = [math]::Round($mean, 3)
        Median = [math]::Round($median, 3)
        StdDev = [math]::Round($stdDev, 3)
        Min    = $sorted[0]
        Max    = $sorted[-1]
        Range  = $sorted[-1] - $sorted[0]
    }
}

function Get-MannWhitneyU {
    <#
        Exploratory only (Section 3.10)  -  not a substitute for a properly powered test. Returns
        the U statistic for the smaller-ranked group; no p-value, since with 3-5 samples per
        group a p-value would be unreliable (Wohlin et al., cited in Chapter 3).
    #>
    param([double[]]$GroupA, [double[]]$GroupB)

    $combined = @()
    $combined += $GroupA | ForEach-Object { [pscustomobject]@{ Value = $_; Group = 'A' } }
    $combined += $GroupB | ForEach-Object { [pscustomobject]@{ Value = $_; Group = 'B' } }

    $ranked = $combined | Sort-Object Value
    for ($i = 0; $i -lt $ranked.Count; $i++) { Add-Member -InputObject $ranked[$i] -NotePropertyName Rank -NotePropertyValue ($i + 1) -Force }

    # Average tied ranks.
    $ranked | Group-Object Value | Where-Object Count -gt 1 | ForEach-Object {
        $avgRank = ($_.Group.Rank | Measure-Object -Average).Average
        foreach ($item in $_.Group) { $item.Rank = $avgRank }
    }

    $rankSumA = ($ranked | Where-Object Group -eq 'A' | Measure-Object Rank -Sum).Sum
    $nA = $GroupA.Count
    $nB = $GroupB.Count
    $uA = $rankSumA - ($nA * ($nA + 1) / 2)
    $uB = ($nA * $nB) - $uA

    [pscustomobject]@{
        U_A = $uA
        U_B = $uB
        U   = [math]::Min($uA, $uB)
    }
}

$deploymentLog = Join-Path $ResultsPath 'deployment-time-log.csv'
$errorsLog = Join-Path $ResultsPath 'configuration-errors-log.csv'
$report = [System.Text.StringBuilder]::new()
[void]$report.AppendLine("# Results summary`n")
[void]$report.AppendLine("Generated $(Get-Date -Format 'yyyy-MM-dd HH:mm'). See docs/evaluation/measurement-log-templates.md for log schemas and Chapter 3, Section 3.10 for the analysis this mirrors.`n")

$statsOutput = [System.Collections.Generic.List[pscustomobject]]::new()

if (Test-Path -Path $deploymentLog) {
    $rows = Import-Csv -Path $deploymentLog
    $manual = @($rows | Where-Object BuildMethod -eq 'Manual' | ForEach-Object { [double]$_.DurationMinutes })
    $scripted = @($rows | Where-Object BuildMethod -eq 'Scripted' | ForEach-Object { [double]$_.DurationMinutes })

    $manualStats = Get-DescriptiveStats -Values $manual
    $scriptedStats = Get-DescriptiveStats -Values $scripted

    [void]$report.AppendLine("## Deployment time (minutes)`n")
    [void]$report.AppendLine("| | n | Mean | Median | StdDev | Range |")
    [void]$report.AppendLine("|---|---|---|---|---|---|")
    [void]$report.AppendLine("| Manual | $($manualStats.Count) | $($manualStats.Mean) | $($manualStats.Median) | $($manualStats.StdDev) | $($manualStats.Range) |")
    [void]$report.AppendLine("| Scripted | $($scriptedStats.Count) | $($scriptedStats.Mean) | $($scriptedStats.Median) | $($scriptedStats.StdDev) | $($scriptedStats.Range) |")

    if ($manualStats.Mean -and $scriptedStats.Mean) {
        $absDiff = $manualStats.Mean - $scriptedStats.Mean
        $pctDiff = ($absDiff / $manualStats.Mean) * 100
        [void]$report.AppendLine("`nMean reduction (Manual minus Scripted): **$([math]::Round($absDiff,2)) min ($([math]::Round($pctDiff,1))%)**.")
    }

    if ($manual.Count -ge 2 -and $scripted.Count -ge 2) {
        $mw = Get-MannWhitneyU -GroupA $manual -GroupB $scripted
        [void]$report.AppendLine("`nExploratory Mann-Whitney U (not a formal significance test at this sample size, Section 3.10): U = $($mw.U).")
    }

    $statsOutput.Add([pscustomobject]@{ Measure = 'DeploymentTime'; BuildMethod = 'Manual'; Stats = $manualStats })
    $statsOutput.Add([pscustomobject]@{ Measure = 'DeploymentTime'; BuildMethod = 'Scripted'; Stats = $scriptedStats })
}
else {
    [void]$report.AppendLine("## Deployment time`n`n_No data yet  -  $deploymentLog not found._")
}

if (Test-Path -Path $errorsLog) {
    $rows = Import-Csv -Path $errorsLog
    $byMethod = $rows | Group-Object BuildMethod
    [void]$report.AppendLine("`n## Configuration errors`n")
    [void]$report.AppendLine("| BuildMethod | Checklist items checked | Failures |")
    [void]$report.AppendLine("|---|---|---|")
    foreach ($group in $byMethod) {
        $failures = @($group.Group | Where-Object Result -eq 'Fail').Count
        [void]$report.AppendLine("| $($group.Name) | $($group.Count) | $failures |")
    }
}
else {
    [void]$report.AppendLine("`n## Configuration errors`n`n_No data yet  -  $errorsLog not found._")
}

$summaryPath = Join-Path $ResultsPath 'summary-report.md'
$report.ToString() | Set-Content -Path $summaryPath
Write-Verbose "Summary written to $summaryPath"

$statsOutput
