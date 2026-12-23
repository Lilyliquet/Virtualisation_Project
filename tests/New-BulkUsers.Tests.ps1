BeforeAll {
    # The ActiveDirectory module is not installed on this build agent. Define empty stub
    # commands for the AD cmdlets this module calls, purely so Pester's module-scoped Mock
    # has something to intercept; their real behaviour is provided by the Mock in each test.
    foreach ($name in 'Get-ADOrganizationalUnit', 'New-ADOrganizationalUnit', 'Get-ADGroup', 'New-ADGroup', 'Get-ADUser', 'New-ADUser', 'Add-ADGroupMember') {
        if (-not (Get-Command -Name $name -ErrorAction SilentlyContinue)) {
            New-Item -Path "function:global:$name" -Value { } -Force | Out-Null
        }
    }

    Import-Module (Join-Path $PSScriptRoot '..\src\VirtualNetworkAutomation\VirtualNetworkAutomation.psd1') -Force

    $script:csvPath = Join-Path $TestDrive 'users.csv'
    @'
OU,SamAccountName,FirstName,LastName,Title,Department,Group
Staff,jdoe,Jane,Doe,Analyst,Finance,Finance-Staff
'@ | Set-Content -Path $script:csvPath
}

Describe 'New-BulkUsers' {
    BeforeEach {
        Mock -ModuleName VirtualNetworkAutomation Get-ADOrganizationalUnit { $null }
        Mock -ModuleName VirtualNetworkAutomation New-ADOrganizationalUnit { }
        Mock -ModuleName VirtualNetworkAutomation Get-ADGroup { $null }
        Mock -ModuleName VirtualNetworkAutomation New-ADGroup { }
        Mock -ModuleName VirtualNetworkAutomation Get-ADUser { $null }
        Mock -ModuleName VirtualNetworkAutomation New-ADUser { }
        Mock -ModuleName VirtualNetworkAutomation Add-ADGroupMember { }
    }

    It 'creates the OU when it does not already exist' {
        New-BulkUsers -CsvPath $script:csvPath -DomainDN 'DC=lab,DC=local' -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName New-ADOrganizationalUnit -Times 1
    }

    It 'does not recreate an OU that already exists (idempotent)' {
        Mock -ModuleName VirtualNetworkAutomation Get-ADOrganizationalUnit { [pscustomobject]@{ Name = 'Staff' } }
        New-BulkUsers -CsvPath $script:csvPath -DomainDN 'DC=lab,DC=local' -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName New-ADOrganizationalUnit -Times 0
    }

    It 'creates the security group named in the CSV' {
        New-BulkUsers -CsvPath $script:csvPath -DomainDN 'DC=lab,DC=local' -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName New-ADGroup -Times 1
    }

    It 'creates the user when absent and adds it to its group' {
        New-BulkUsers -CsvPath $script:csvPath -DomainDN 'DC=lab,DC=local' -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName New-ADUser -Times 1
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName Add-ADGroupMember -Times 1
    }

    It 'does not recreate a user that already exists (idempotent)' {
        Mock -ModuleName VirtualNetworkAutomation Get-ADUser { [pscustomobject]@{ SamAccountName = 'jdoe' } }
        New-BulkUsers -CsvPath $script:csvPath -DomainDN 'DC=lab,DC=local' -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName New-ADUser -Times 0
    }

    It 'reports one result row per OU, group and user processed' {
        $result = New-BulkUsers -CsvPath $script:csvPath -DomainDN 'DC=lab,DC=local' -Confirm:$false
        @($result | Where-Object Type -eq 'OU').Count    | Should -Be 1
        @($result | Where-Object Type -eq 'Group').Count | Should -Be 1
        @($result | Where-Object Type -eq 'User').Count  | Should -Be 1
    }
}
