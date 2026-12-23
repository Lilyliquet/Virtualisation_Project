@{
    # Copy this file to Vmx.psd1 (gitignored — paths are specific to your machine) and fill in
    # the real .vmx path VMware Workstation created for each VM, and the snapshot name you took
    # in manual-build-runbook.md Step "Before you start" #5.
    VMs = @(
        @{ Name = 'FW01'; VmxPath = 'C:\VMs\FW01\FW01.vmx'; SnapshotName = 'clean-base' }
        @{ Name = 'DC01'; VmxPath = 'C:\VMs\DC01\DC01.vmx'; SnapshotName = 'clean-base' }
        @{ Name = 'SRV01'; VmxPath = 'C:\VMs\SRV01\SRV01.vmx'; SnapshotName = 'clean-base' }
        @{ Name = 'FS01'; VmxPath = 'C:\VMs\FS01\FS01.vmx'; SnapshotName = 'clean-base' }
        @{ Name = 'WEB01'; VmxPath = 'C:\VMs\WEB01\WEB01.vmx'; SnapshotName = 'clean-base' }
        @{ Name = 'CL01'; VmxPath = 'C:\VMs\CL01\CL01.vmx'; SnapshotName = 'clean-base' }
        @{ Name = 'CL02'; VmxPath = 'C:\VMs\CL02\CL02.vmx'; SnapshotName = 'clean-base' }
    )
}
