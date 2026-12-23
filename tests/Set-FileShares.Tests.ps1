BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..\src\VirtualNetworkAutomation\VirtualNetworkAutomation.psd1') -Force

    $script:sharePath = Join-Path $TestDrive 'Public'
    $script:configPath = Join-Path $TestDrive 'Shares.psd1'

    @"
@{
    Shares = @(
        @{
            Name         = 'Public'
            Path         = '$($script:sharePath -replace '\\','\\\\')'
            Description  = 'Test share'
            FullAccess   = @('Administrators')
            ChangeAccess = @('Everyone')
            ReadAccess   = @()
        }
    )
}
"@ | Set-Content -Path $script:configPath
}

Describe 'Set-FileShares' {
    BeforeEach {
        Mock -ModuleName VirtualNetworkAutomation Get-SmbShare { $null }
        Mock -ModuleName VirtualNetworkAutomation New-SmbShare { }
        # Get-Acl/Set-Acl need elevated privileges this build agent does not have;
        # an in-memory DirectorySecurity object exercises the same reconciliation logic.
        Mock -ModuleName VirtualNetworkAutomation Get-Acl { [System.Security.AccessControl.DirectorySecurity]::new() }
        Mock -ModuleName VirtualNetworkAutomation Set-Acl { }
    }

    It 'creates the backing folder when it does not exist' {
        Set-FileShares -ConfigPath $script:configPath -Confirm:$false
        Test-Path -Path $script:sharePath | Should -BeTrue
    }

    It 'creates the SMB share when it does not already exist' {
        Set-FileShares -ConfigPath $script:configPath -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName New-SmbShare -Times 1
    }

    It 'does not recreate a share that already exists (idempotent)' {
        Mock -ModuleName VirtualNetworkAutomation Get-SmbShare { [pscustomobject]@{ Name = 'Public' } }
        Set-FileShares -ConfigPath $script:configPath -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName New-SmbShare -Times 0
    }

    It 'reports one result row per configured share' {
        $result = @(Set-FileShares -ConfigPath $script:configPath -Confirm:$false)
        $result.Count | Should -Be 1
        $result[0].Name | Should -Be 'Public'
    }

    It 'throws, rather than reporting success, when the share cannot actually be created' {
        Mock -ModuleName VirtualNetworkAutomation New-SmbShare { throw 'Access is denied.' }
        { Set-FileShares -ConfigPath $script:configPath -Confirm:$false } | Should -Throw
    }
}
