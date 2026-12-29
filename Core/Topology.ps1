# The networks of the estate and what is in each subnet, for the Topology page. It uses the rows of Resource
# Graph for the links, and the services of the catalog to know the subnet of each resource.
function New-AerTopology {
    param($Rows, $Services, [hashtable] $SubscriptionMap = @{})

    $byType = @{}
    foreach ($row in @($Rows)) {
        if (-not $row) { continue }
        $type = "$($row.type)".ToLowerInvariant()
        if (-not $byType.ContainsKey($type)) { $byType[$type] = [System.Collections.Generic.List[object]]::new() }
        $byType[$type].Add($row)
    }
    function Get-Rows([string] $Type) { @($byType["microsoft.network/$Type"] | Where-Object { $_ }) }
    function Get-Ids($Object, [string] $Path) { @(Get-AerPathNodes $Object ($Path -split '\.') | ForEach-Object { "$_" } | Where-Object { $_ }) }
    # An array with one item leaves a function as the item, so the first one has its own function.
    function Get-First($Object, [string] $Path) { Get-Ids $Object $Path | Select-Object -First 1 }
    function Get-Leaf([string] $Id) { if ($Id) { ($Id.TrimEnd('/') -split '/')[-1] } else { '' } }
    function New-TopologyItem($Row, [hashtable] $More) {
        $subId = "$($Row.subscriptionId)"
        $item = [ordered]@{
            Id = "$($Row.id)"; Name = "$($Row.name)"
            SubscriptionName = "$(if ($subId) { $SubscriptionMap[$subId.ToLowerInvariant()] ?? $subId })"
            ResourceGroup = "$($Row.resourceGroup)"; Location = "$($Row.location)"
        }
        foreach ($key in $More.Keys) { $item[$key] = $More[$key] }
        [pscustomobject]$item
    }

    # What is in each subnet. A network interface stands for the machine that uses it.
    $inSubnet = @{}
    $virtualMachines = @{}
    foreach ($service in @($Services)) {
        if (-not $service) { continue }
        if ($service.Type -eq 'microsoft.compute/virtualmachines') { foreach ($vm in $service.Items) { $virtualMachines[$vm.Id.ToLowerInvariant()] = $vm.Id } }
    }
    foreach ($service in @($Services)) {
        if (-not $service -or $service.Type -in 'microsoft.network/virtualnetworks', 'microsoft.network/networksecuritygroups', 'microsoft.network/routetables', 'microsoft.network/natgateways') { continue }
        foreach ($item in $service.Items) {
            $subnets = @($item.Details | Where-Object { $_.label -in 'Subnet', 'Control plane subnet', 'Worker subnet' } | ForEach-Object { $_.ids } | Where-Object { $_ -match '/subnets/' } | Select-Object -Unique)
            if (-not $subnets.Count) { continue }
            $entry = [ordered]@{ Id = $item.Id; Name = $item.Name; Type = $service.Type; Address = "$(($item.Details | Where-Object label -eq 'Private IP').value)" }
            if ($service.Type -eq 'microsoft.network/networkinterfaces') {
                $owner = @(($item.Details | Where-Object label -eq 'Attached to').ids)[0]
                if ($owner -match '/privateEndpoints/') { continue }
                if ($owner) {
                    $entry.Id = $virtualMachines[$owner.ToLowerInvariant()] ?? $owner
                    $entry.Name = Get-Leaf $owner
                    $entry.Type = if ($owner -match '/virtualMachines/') { 'microsoft.compute/virtualmachines' } else { $service.Type }
                }
            }
            foreach ($subnet in $subnets) {
                $key = $subnet.ToLowerInvariant()
                if (-not $inSubnet.ContainsKey($key)) { $inSubnet[$key] = [ordered]@{} }
                $inSubnet[$key]["$($entry.Id)".ToLowerInvariant()] = [pscustomobject]$entry
            }
        }
    }

    $networks = foreach ($row in (Get-Rows 'virtualnetworks')) {
        $subnets = foreach ($subnet in (Get-AerPathNodes $row @('properties', 'subnets'))) {
            $id = if ($subnet.id) { "$($subnet.id)" } else { "$($row.id)/subnets/$($subnet.name)" }
            $prefix = Get-Ids $subnet 'properties.addressPrefix'
            if (-not $prefix.Count) { $prefix = Get-Ids $subnet 'properties.addressPrefixes' }
            $content = $inSubnet[$id.ToLowerInvariant()]
            [pscustomobject]@{
                Id = $id; Name = "$($subnet.name)"; Prefix = $prefix -join ', '
                Nsg = Get-Leaf (Get-First $subnet 'properties.networkSecurityGroup.id')
                RouteTable = Get-Leaf (Get-First $subnet 'properties.routeTable.id')
                NatGateway = Get-Leaf (Get-First $subnet 'properties.natGateway.id')
                Delegation = (Get-Ids $subnet 'properties.delegations.properties.serviceName') -join ', '
                Resources = @(if ($content) { $content.Values | Sort-Object Type, Name })
            }
        }
        New-TopologyItem $row @{ AddressSpace = @(Get-Ids $row 'properties.addressSpace.addressPrefixes'); Subnets = @($subnets | Where-Object { $_ }) }
    }
    $networks = @($networks | Where-Object { $_ } | Sort-Object SubscriptionName, Name)

    $hubs = foreach ($row in (Get-Rows 'virtualhubs')) {
        New-TopologyItem $row @{
            AddressSpace = @(Get-Ids $row 'properties.addressPrefix'); Wan = Get-Leaf (Get-First $row 'properties.virtualWan.id')
            Firewall = Get-Leaf (Get-First $row 'properties.azureFirewall.id')
        }
    }
    $hubs = @($hubs | Where-Object { $_ })

    # A peering is on the two sides. The network of a virtual hub belongs to Azure and has the name HV_<hub>_<id>.
    $pairs = @{}
    foreach ($row in (Get-Rows 'virtualnetworks')) {
        foreach ($peering in (Get-AerPathNodes $row @('properties', 'virtualNetworkPeerings'))) {
            $remote = (Get-First $peering 'properties.remoteVirtualNetwork.id')
            if (-not $remote) { continue }
            $hub = if ((Get-Leaf $remote) -match '^HV_(.+)_[0-9a-f-]+$') { $name = $Matches[1]; $hubs | Where-Object Name -eq $name | Select-Object -First 1 } else { $null }
            if ($hub) { $remote = $hub.Id }
            $key = (@("$($row.id)".ToLowerInvariant(), $remote.ToLowerInvariant()) | Sort-Object) -join '|'
            $p = $peering.properties
            if (-not $pairs.ContainsKey($key)) {
                $pairs[$key] = [pscustomobject]@{ Kind = $(if ($hub) { 'Hub' } else { 'Peering' }); From = "$($row.id)"; To = $remote; RemoteName = Get-Leaf $remote; State = "$($p.peeringState)"; GatewayTransit = $false }
            }
            if ("$($p.peeringState)" -ne 'Connected') { $pairs[$key].State = "$($p.peeringState)" }
            if ($p.allowGatewayTransit -or $p.useRemoteGateways) { $pairs[$key].GatewayTransit = $true }
        }
    }

    $gateways = foreach ($row in (Get-Rows 'virtualnetworkgateways')) {
        $subnet = (Get-First $row 'properties.ipConfigurations.properties.subnet.id')
        New-TopologyItem $row @{ Kind = "$($row.properties.gatewayType)"; Sku = "$($row.properties.sku.name)"; Network = "$($subnet -replace '/subnets/.*$', '')" }
    }
    $sites = @(
        foreach ($row in (Get-Rows 'localnetworkgateways')) {
            New-TopologyItem $row @{ Kind = 'Site'; Address = "$(@(Get-Ids $row 'properties.gatewayIpAddress') + @(Get-Ids $row 'properties.fqdn') | Select-Object -First 1)"; AddressSpace = @(Get-Ids $row 'properties.localNetworkAddressSpace.addressPrefixes') }
        }
        foreach ($row in (Get-Rows 'vpnsites')) {
            New-TopologyItem $row @{ Kind = 'Site'; Address = "$((Get-First $row 'properties.vpnSiteLinks.properties.ipAddress'))"; AddressSpace = @(Get-Ids $row 'properties.addressSpace.addressPrefixes') }
        }
        foreach ($row in (Get-Rows 'expressroutecircuits')) {
            $provider = $row.properties.serviceProviderProperties
            New-TopologyItem $row @{ Kind = 'ExpressRoute'; Provider = "$($provider.serviceProviderName)"; Bandwidth = "$($provider.bandwidthInMbps)"; State = "$($row.properties.serviceProviderProvisioningState)"; AddressSpace = @() }
        }
    )

    $connections = @(
        foreach ($row in (Get-Rows 'connections')) {
            $to = 'localNetworkGateway2', 'virtualNetworkGateway2', 'peer' | ForEach-Object { Get-Ids $row "properties.$_.id" } | Select-Object -First 1
            if (-not $to) { continue }
            New-TopologyItem $row @{ From = "$((Get-First $row 'properties.virtualNetworkGateway1.id'))"; To = $to; Kind = "$($row.properties.connectionType)"; State = "$($row.properties.connectionStatus)" }
        }
        # The sites of a virtual hub connect to the gateway of the hub.
        foreach ($row in (Get-Rows 'vpngateways')) {
            $hub = (Get-First $row 'properties.virtualHub.id')
            foreach ($connection in (Get-AerPathNodes $row @('properties', 'connections'))) {
                $site = (Get-First $connection 'properties.remoteVpnSite.id')
                if ($hub -and $site) { [pscustomobject]@{ Id = "$($row.id)"; Name = "$($connection.name)"; From = $hub; To = $site; Kind = 'Vwan'; State = "$($connection.properties.connectionStatus)" } }
            }
        }
    )

    [pscustomobject]@{
        Networks = $networks; Hubs = $hubs; Peerings = @($pairs.Values | Sort-Object From, To)
        Gateways = @($gateways | Where-Object { $_ }); Sites = @($sites | Where-Object { $_ }); Connections = @($connections | Where-Object { $_ })
    }
}
