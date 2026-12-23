@{
    # IP addressing plan (Chapter 4 design). Update to match the VMs as actually built;
    # this file is the single source of truth for Test-Network.ps1.
    Subnets = @{
        LAN = '10.10.10.0/24'
        DMZ = '10.10.20.0/24'
        WAN = 'NAT (host-provided)'
    }

    VMs = @(
        @{ Name = 'FW01'; Role = 'Firewall/router (pfSense)'; Network = 'WAN, LAN, DMZ'; IP = @{ LAN = '10.10.10.1'; DMZ = '10.10.20.1' } }
        @{ Name = 'DC01'; Role = 'AD DS, DNS, DHCP'; Network = 'LAN'; IP = '10.10.10.10' }
        @{ Name = 'SRV01'; Role = 'Member server (management/backup)'; Network = 'LAN'; IP = '10.10.10.11' }
        @{ Name = 'FS01'; Role = 'File server'; Network = 'LAN'; IP = '10.10.10.12' }
        @{ Name = 'WEB01'; Role = 'IIS web server'; Network = 'DMZ'; IP = '10.10.20.10' }
        @{ Name = 'CL01'; Role = 'Domain-joined client'; Network = 'LAN'; IP = '10.10.10.101' }
        @{ Name = 'CL02'; Role = 'Domain-joined client'; Network = 'LAN'; IP = '10.10.10.102' }
    )

    # Checks run by Test-Network.ps1. Adjust targets once the design in Chapter 4 is finalised.
    Ping = @(
        '10.10.10.10' # DC01
        '10.10.10.12' # FS01
        '10.10.20.10' # WEB01
    )

    Dns = @(
        @{ Name = 'dc01.lab.local'; ExpectedIP = '10.10.10.10' }
        @{ Name = 'web01.lab.local'; ExpectedIP = '10.10.20.10' }
    )

    Http = @(
        'http://web01.lab.local'
    )

    Shares = @(
        '\\fs01\Public'
    )
}
