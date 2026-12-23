@{
    RootModule        = 'VirtualNetworkAutomation.psm1'
    ModuleVersion     = '0.1.0'
    GUID              = 'b1b6f1b0-3c0a-4a3c-9a5e-7e5a7c1d9f2a'
    Author            = 'Lilyliquet'
    Description       = 'Automation module for the virtualised Windows Server enterprise network project: bulk Active Directory provisioning, file share configuration, CIS security baseline hardening, and network/service validation.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @(
        'New-BulkUsers'
        'Set-FileShares'
        'Set-SecurityBaseline'
        'Test-Network'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags = @('ActiveDirectory', 'IaC', 'PowerShell', 'Virtualisation')
        }
    }
}
