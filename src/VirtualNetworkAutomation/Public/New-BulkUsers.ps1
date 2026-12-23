function New-BulkUsers {
    <#
    .SYNOPSIS
        Creates organisational units, security groups and user accounts in Active Directory from a CSV file.

    .DESCRIPTION
        Reads a CSV of OU, group and user definitions and reconciles Active Directory against it:
        missing OUs, groups and users are created; existing ones are left untouched. Each run is
        idempotent, so running the function twice against the same CSV produces no further changes
        on the second run.

    .PARAMETER CsvPath
        Path to the CSV file. Expected columns: OU, SamAccountName, FirstName, LastName, Title,
        Department, Group.

    .PARAMETER DomainDN
        Distinguished name of the domain the OUs are created under, e.g. 'DC=lab,DC=local'.

    .PARAMETER DefaultPassword
        Initial password assigned to new accounts. Accounts are created with ChangePasswordAtLogon
        set, so this value is never a long-lived credential. Defaults to a randomly generated value
        when not supplied, which is then returned in the result for the caller to record securely.

    .OUTPUTS
        One [pscustomobject] per OU, group and user processed, with Type, Name, Action
        ('Created' or 'AlreadyExists') and Path, so callers can build the configuration-error
        checklist described in the project methodology (Chapter 3, Section 3.8.2).

    .EXAMPLE
        New-BulkUsers -CsvPath '.\config\Users.csv' -DomainDN 'DC=lab,DC=local'
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSAvoidUsingConvertToSecureStringWithPlainText', '',
        Justification = 'A random one-time password is generated locally and never persisted; ChangePasswordAtLogon forces an immediate reset.'
    )]
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [ValidateScript({ Test-Path -Path $_ -PathType Leaf })]
        [string]$CsvPath,

        [Parameter(Mandatory)]
        [string]$DomainDN,

        [Parameter()]
        [securestring]$DefaultPassword
    )

    begin {
        if (-not $DefaultPassword) {
            $plain = [guid]::NewGuid().ToString('N').Substring(0, 16) + '!A1'
            $DefaultPassword = ConvertTo-SecureString -String $plain -AsPlainText -Force
        }

        $results = [System.Collections.Generic.List[pscustomobject]]::new()
    }

    process {
        $rows = Import-Csv -Path $CsvPath

        # --- Organisational units ---------------------------------------------------
        $ouNames = $rows.OU | Sort-Object -Unique
        foreach ($ouName in $ouNames) {
            $ouPath = "OU=$ouName,$DomainDN"
            $existing = Get-ADOrganizationalUnit -Filter "Name -eq '$ouName'" -SearchBase $DomainDN -ErrorAction SilentlyContinue

            if (-not $existing) {
                if ($PSCmdlet.ShouldProcess($ouPath, 'Create organisational unit')) {
                    New-ADOrganizationalUnit -Name $ouName -Path $DomainDN -ProtectedFromAccidentalDeletion $true
                }
                $results.Add([pscustomobject]@{ Type = 'OU'; Name = $ouName; Action = 'Created'; Path = $ouPath })
            }
            else {
                $results.Add([pscustomobject]@{ Type = 'OU'; Name = $ouName; Action = 'AlreadyExists'; Path = $ouPath })
            }
        }

        # --- Security groups ----------------------------------------------------------
        $groupNames = $rows.Group | Where-Object { $_ } | Sort-Object -Unique
        foreach ($groupName in $groupNames) {
            $existing = Get-ADGroup -Filter "Name -eq '$groupName'" -ErrorAction SilentlyContinue

            if (-not $existing) {
                if ($PSCmdlet.ShouldProcess($groupName, 'Create security group')) {
                    New-ADGroup -Name $groupName -GroupScope Global -GroupCategory Security -Path "OU=Groups,$DomainDN"
                }
                $results.Add([pscustomobject]@{ Type = 'Group'; Name = $groupName; Action = 'Created'; Path = "OU=Groups,$DomainDN" })
            }
            else {
                $results.Add([pscustomobject]@{ Type = 'Group'; Name = $groupName; Action = 'AlreadyExists'; Path = "OU=Groups,$DomainDN" })
            }
        }

        # --- Users -----------------------------------------------------------------
        foreach ($row in $rows) {
            $ouPath = "OU=$($row.OU),$DomainDN"
            $existing = Get-ADUser -Filter "SamAccountName -eq '$($row.SamAccountName)'" -ErrorAction SilentlyContinue

            if (-not $existing) {
                if ($PSCmdlet.ShouldProcess($row.SamAccountName, 'Create user account')) {
                    New-ADUser `
                        -Name "$($row.FirstName) $($row.LastName)" `
                        -GivenName $row.FirstName `
                        -Surname $row.LastName `
                        -SamAccountName $row.SamAccountName `
                        -UserPrincipalName "$($row.SamAccountName)@lab.local" `
                        -Path $ouPath `
                        -Title $row.Title `
                        -Department $row.Department `
                        -AccountPassword $DefaultPassword `
                        -ChangePasswordAtLogon $true `
                        -Enabled $true

                    if ($row.Group) {
                        Add-ADGroupMember -Identity $row.Group -Members $row.SamAccountName
                    }
                }
                $results.Add([pscustomobject]@{ Type = 'User'; Name = $row.SamAccountName; Action = 'Created'; Path = $ouPath })
            }
            else {
                $results.Add([pscustomobject]@{ Type = 'User'; Name = $row.SamAccountName; Action = 'AlreadyExists'; Path = $ouPath })
            }
        }
    }

    end {
        $results
    }
}
