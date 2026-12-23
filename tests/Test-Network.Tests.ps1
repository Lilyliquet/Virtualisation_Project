BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..\src\VirtualNetworkAutomation\VirtualNetworkAutomation.psd1') -Force

    $script:logPath = Join-Path $TestDrive 'results'
    New-Item -Path $script:logPath -ItemType Directory -Force | Out-Null
    $script:configPath = Join-Path $TestDrive 'NetworkConfig.psd1'

    @'
@{
    Ping  = @('10.0.0.1')
    Dns   = @(@{ Name = 'dc01.lab.local'; ExpectedIP = '10.0.0.1' })
    Http  = @('http://web01.lab.local')
    Shares = @('\\fs01\Public')
}
'@ | Set-Content -Path $script:configPath
}

Describe 'Test-Network' {
    BeforeEach {
        Mock -ModuleName VirtualNetworkAutomation Test-Connection { $true }
        Mock -ModuleName VirtualNetworkAutomation Resolve-DnsName { [pscustomobject]@{ IPAddress = '10.0.0.1' } }
        Mock -ModuleName VirtualNetworkAutomation Invoke-WebRequest { [pscustomobject]@{ StatusCode = 200 } }
        # Covers both the config-file ValidateScript check and the share-accessibility check.
        Mock -ModuleName VirtualNetworkAutomation Test-Path { $true }
    }

    It 'reports a Pass for every check when all underlying checks succeed' {
        $result = Test-Network -ConfigPath $script:configPath -LogPath $script:logPath
        $result | Where-Object Result -eq 'Fail' | Should -BeNullOrEmpty
    }

    It 'reports a Fail for ping when the host is unreachable' {
        Mock -ModuleName VirtualNetworkAutomation Test-Connection { $false }
        $result = Test-Network -ConfigPath $script:configPath -LogPath $script:logPath
        ($result | Where-Object Test -eq 'Ping').Result | Should -Be 'Fail'
    }

    It 'reports a Fail for DNS when the resolved address does not match' {
        Mock -ModuleName VirtualNetworkAutomation Resolve-DnsName { [pscustomobject]@{ IPAddress = '10.0.0.99' } }
        $result = Test-Network -ConfigPath $script:configPath -LogPath $script:logPath
        ($result | Where-Object Test -eq 'DNS').Result | Should -Be 'Fail'
    }

    It 'writes a timestamped CSV log to the log folder' {
        Test-Network -ConfigPath $script:configPath -LogPath $script:logPath | Out-Null
        (Get-ChildItem -Path $script:logPath -Filter 'test-network-*.csv').Count | Should -Be 1
    }
}
