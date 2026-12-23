function Set-FileShares {
    <#
    .SYNOPSIS
        Creates SMB file shares and applies NTFS permissions from a configuration data file.

    .DESCRIPTION
        Reads an array of share definitions (Name, Path, Description, FullAccess, ChangeAccess,
        ReadAccess) from a .psd1 data file and reconciles the file server against it: missing
        folders and shares are created, and NTFS access rules that do not match the definition
        are reset. Running the function twice against the same configuration makes no further
        changes on the second run.

    .PARAMETER ConfigPath
        Path to a .psd1 file that returns a hashtable with a 'Shares' array. See
        config/Shares.psd1 for the schema.

    .OUTPUTS
        One [pscustomobject] per share, with Name, Path, Action ('Created', 'AlreadyExists' or
        'PermissionsUpdated').

    .EXAMPLE
        Set-FileShares -ConfigPath '.\config\Shares.psd1'
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [ValidateScript({ Test-Path -Path $_ -PathType Leaf })]
        [string]$ConfigPath
    )

    $config = Import-PowerShellDataFile -Path $ConfigPath
    $results = [System.Collections.Generic.List[pscustomobject]]::new()

    foreach ($share in $config.Shares) {
        $action = 'AlreadyExists'

        if (-not (Test-Path -Path $share.Path)) {
            if ($PSCmdlet.ShouldProcess($share.Path, 'Create folder')) {
                # -ErrorAction Stop: PowerShell's default ErrorActionPreference is 'Continue', so
                # a failure here (e.g. the drive does not exist) would otherwise be written to
                # the error stream and the function would carry on, wrongly reporting the share
                # as 'Created' even though nothing was actually created.
                New-Item -Path $share.Path -ItemType Directory -Force -ErrorAction Stop | Out-Null
            }
        }

        $existingShare = Get-SmbShare -Name $share.Name -ErrorAction SilentlyContinue
        if (-not $existingShare) {
            if ($PSCmdlet.ShouldProcess($share.Name, 'Create SMB share')) {
                New-SmbShare -Name $share.Name -Path $share.Path -Description $share.Description -FullAccess 'SYSTEM', 'Administrators' -ErrorAction Stop | Out-Null
            }
            $action = 'Created'
        }

        $desiredAccess = @()
        foreach ($principal in $share.FullAccess)   { $desiredAccess += @{ Principal = $principal; Rights = 'FullControl' } }
        foreach ($principal in $share.ChangeAccess) { $desiredAccess += @{ Principal = $principal; Rights = 'Modify' } }
        foreach ($principal in $share.ReadAccess)   { $desiredAccess += @{ Principal = $principal; Rights = 'ReadAndExecute' } }

        $acl = Get-Acl -Path $share.Path -ErrorAction Stop
        $currentRules = @($acl.Access | ForEach-Object { "$($_.IdentityReference)|$($_.FileSystemRights)" })
        $desiredRules = @($desiredAccess | ForEach-Object { "$($_.Principal)|$($_.Rights)" })

        $isInSync = -not (Compare-Object -ReferenceObject $currentRules -DifferenceObject $desiredRules)

        if (-not $isInSync) {
            if ($PSCmdlet.ShouldProcess($share.Path, 'Apply NTFS permissions')) {
                $acl.SetAccessRuleProtection($true, $false)
                foreach ($rule in @($acl.Access)) {
                    $acl.RemoveAccessRule($rule) | Out-Null
                }
                foreach ($entry in $desiredAccess) {
                    $rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
                        $entry.Principal, $entry.Rights, 'ContainerInherit,ObjectInherit', 'None', 'Allow'
                    )
                    $acl.AddAccessRule($rule)
                }
                Set-Acl -Path $share.Path -AclObject $acl -ErrorAction Stop
            }
            if ($action -ne 'Created') { $action = 'PermissionsUpdated' }
        }

        $results.Add([pscustomobject]@{ Name = $share.Name; Path = $share.Path; Action = $action })
    }

    $results
}
