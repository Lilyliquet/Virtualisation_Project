BeforeAll {
    # The GroupPolicy module is not installed on this build agent. Define empty stub
    # commands purely so Pester's module-scoped Mock has something to intercept.
    foreach ($name in 'Get-GPO', 'Import-GPO', 'Get-GPInheritance', 'New-GPLink') {
        if (-not (Get-Command -Name $name -ErrorAction SilentlyContinue)) {
            New-Item -Path "function:global:$name" -Value { } -Force | Out-Null
        }
    }

    Import-Module (Join-Path $PSScriptRoot '..\src\VirtualNetworkAutomation\VirtualNetworkAutomation.psd1') -Force

    $script:backupPath = Join-Path $TestDrive 'CIS-Level1-Baseline'
    New-Item -Path $script:backupPath -ItemType Directory -Force | Out-Null
}

Describe 'Set-SecurityBaseline' {
    BeforeEach {
        Mock -ModuleName VirtualNetworkAutomation Get-GPO { $null }
        Mock -ModuleName VirtualNetworkAutomation Import-GPO { }
        Mock -ModuleName VirtualNetworkAutomation Get-GPInheritance { [pscustomobject]@{ GpoLinks = @() } }
        Mock -ModuleName VirtualNetworkAutomation New-GPLink { }
    }

    It 'imports the GPO backup when the GPO does not already exist' {
        Set-SecurityBaseline -GpoBackupPath $script:backupPath -GpoName 'CIS-Level1-Baseline' -TargetOU 'OU=Staff,DC=lab,DC=local' -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName Import-GPO -Times 1
    }

    It 'does not reimport a GPO that already exists (idempotent)' {
        Mock -ModuleName VirtualNetworkAutomation Get-GPO { [pscustomobject]@{ DisplayName = 'CIS-Level1-Baseline' } }
        Set-SecurityBaseline -GpoBackupPath $script:backupPath -GpoName 'CIS-Level1-Baseline' -TargetOU 'OU=Staff,DC=lab,DC=local' -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName Import-GPO -Times 0
    }

    It 'links the GPO to the target OU when not already linked' {
        Set-SecurityBaseline -GpoBackupPath $script:backupPath -GpoName 'CIS-Level1-Baseline' -TargetOU 'OU=Staff,DC=lab,DC=local' -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName New-GPLink -Times 1
    }

    It 'does not relink a GPO that is already linked (idempotent)' {
        Mock -ModuleName VirtualNetworkAutomation Get-GPInheritance { [pscustomobject]@{ GpoLinks = @([pscustomobject]@{ DisplayName = 'CIS-Level1-Baseline' }) } }
        Set-SecurityBaseline -GpoBackupPath $script:backupPath -GpoName 'CIS-Level1-Baseline' -TargetOU 'OU=Staff,DC=lab,DC=local' -Confirm:$false
        Should -Invoke -ModuleName VirtualNetworkAutomation -CommandName New-GPLink -Times 0
    }
}
