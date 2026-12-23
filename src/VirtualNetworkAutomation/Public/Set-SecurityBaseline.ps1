function Set-SecurityBaseline {
    <#
    .SYNOPSIS
        Imports a Group Policy security baseline and links it to a target OU.

    .DESCRIPTION
        Imports a backed-up GPO (for example a CIS-derived baseline exported with Backup-GPO)
        and links it to the target OU if it is not already linked. This script applies the
        hardening settings described in the project's design checklist and CIS control subset
        (docs/evaluation/cis-control-subset.md); it does not itself choose which controls to
        harden, so the GPO backup must be produced separately before this function is run.

    .PARAMETER GpoBackupPath
        Folder containing the GPO backup produced by Backup-GPO.

    .PARAMETER GpoName
        Display name to give the GPO when it is imported.

    .PARAMETER TargetOU
        Distinguished name of the OU the GPO should be linked to.

    .OUTPUTS
        A [pscustomobject] with GpoName, Imported (bool) and Linked (bool), describing the
        action actually taken.

    .EXAMPLE
        Set-SecurityBaseline -GpoBackupPath '.\gpo\CIS-Level1-Baseline' -GpoName 'CIS-Level1-Baseline' -TargetOU 'OU=Staff,DC=lab,DC=local'
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [ValidateScript({ Test-Path -Path $_ -PathType Container })]
        [string]$GpoBackupPath,

        [Parameter(Mandatory)]
        [string]$GpoName,

        [Parameter(Mandatory)]
        [string]$TargetOU
    )

    $imported = $false
    $linked = $false

    $existingGpo = Get-GPO -Name $GpoName -ErrorAction SilentlyContinue
    if (-not $existingGpo) {
        if ($PSCmdlet.ShouldProcess($GpoName, 'Import GPO backup')) {
            Import-GPO -BackupGpoName $GpoName -Path $GpoBackupPath -TargetName $GpoName -CreateIfNeeded | Out-Null
        }
        $imported = $true
    }

    $currentLinks = Get-GPInheritance -Target $TargetOU
    $alreadyLinked = $currentLinks.GpoLinks | Where-Object { $_.DisplayName -eq $GpoName }

    if (-not $alreadyLinked) {
        if ($PSCmdlet.ShouldProcess($TargetOU, "Link GPO '$GpoName'")) {
            New-GPLink -Name $GpoName -Target $TargetOU | Out-Null
        }
        $linked = $true
    }

    [pscustomobject]@{
        GpoName  = $GpoName
        Imported = $imported
        Linked   = $linked
    }
}
