# The part of the sample data for the pages All Services, Topology, Service Health, Backup and Capacity.
# It writes rows like the ones of Resource Graph, so that the sample goes through the same code as a real report.

# Called by New-AerSampleReportData, and uses its variables and its function Add-Res.
function Add-AerSampleResources {
    $platform, $apps, $data, $sandbox = $subscriptions
    $net = 'rg-network-prod'
    foreach ($r in @(
        , @($platform, $net, 'vgw-hub-vpn', 'Microsoft.Network/virtualNetworkGateways', 'eastus2')
        , @($platform, $net, 'ergw-hub', 'Microsoft.Network/virtualNetworkGateways', 'eastus2')
        , @($platform, $net, 'lgw-office-sao-paulo', 'Microsoft.Network/localNetworkGateways', 'eastus2')
        , @($platform, $net, 'lgw-factory-curitiba', 'Microsoft.Network/localNetworkGateways', 'eastus2')
        , @($platform, $net, 'cn-office-sao-paulo', 'Microsoft.Network/connections', 'eastus2')
        , @($platform, $net, 'cn-factory-curitiba', 'Microsoft.Network/connections', 'eastus2')
        , @($platform, $net, 'cn-datacenter', 'Microsoft.Network/connections', 'eastus2')
        , @($platform, $net, 'erc-datacenter', 'Microsoft.Network/expressRouteCircuits', 'eastus2')
        , @($platform, $net, 'afw-hub', 'Microsoft.Network/azureFirewalls', 'eastus2')
        , @($platform, $net, 'afwp-hub', 'Microsoft.Network/firewallPolicies', 'eastus2')
        , @($platform, $net, 'bas-hub', 'Microsoft.Network/bastionHosts', 'eastus2')
        , @($apps, $net, 'nat-apps', 'Microsoft.Network/natGateways', 'brazilsouth')
        , @($platform, $net, 'privatelink.database.windows.net', 'Microsoft.Network/privateDnsZones', 'global')
        , @($platform, $net, 'contoso.example', 'Microsoft.Network/dnsZones', 'global')
        , @($platform, 'rg-platform-prod', 'rsv-platform-prod', 'Microsoft.RecoveryServices/vaults', 'eastus2')
        , @($platform, 'rg-platform-prod', 'aa-operations', 'Microsoft.Automation/automationAccounts', 'eastus2')
        , @($apps, 'rg-apps-prod', 'oai-assistants', 'Microsoft.CognitiveServices/accounts', 'eastus2')
        , @($apps, 'rg-apps-prod', 'srch-catalog', 'Microsoft.Search/searchServices', 'brazilsouth')
        , @($data, 'rg-data-prod', 'mlw-forecast', 'Microsoft.MachineLearningServices/workspaces', 'westeurope')
        , @($data, 'rg-data-prod', 'iot-factory', 'Microsoft.Devices/IotHubs', 'westeurope')
        , @($data, 'rg-data-prod', 'evhns-telemetry', 'Microsoft.EventHub/namespaces', 'westeurope')
        , @($apps, 'rg-apps-prod', 'sbns-orders', 'Microsoft.ServiceBus/namespaces', 'brazilsouth')
        , @($sandbox, 'rg-sandbox', 'srv-factory-01', 'Microsoft.HybridCompute/machines', 'eastus')
        , @($sandbox, 'rg-sandbox', 'srv-factory-02', 'Microsoft.HybridCompute/machines', 'eastus')
        , @($apps, 'rg-apps-prod', 'avail-erp', 'Microsoft.Compute/availabilitySets', 'brazilsouth')
    )) { $null = Add-Res $r[0] $r[1] $r[2] $r[3] $r[4] 'Succeeded' (New-FakeTags -Owner 'platform') }
    foreach ($vm in $vms) { $null = Add-Res ($subscriptions | Where-Object Id -eq $vm.SubscriptionId) $vm.ResourceGroup "nic-$($vm.Name)" 'Microsoft.Network/networkInterfaces' $vm.Location 'Succeeded' $vm.Tags.PSObject.Copy() }
}

function New-AerSampleServiceRows {
    param($Resources, $Vnets, $Machines, $ScaleSets)

    $byName = @{}; foreach ($r in $Resources) { $byName[$r.name] = $r }
    $idOf = { param($name) $byName[$name].id }
    $ref = { param($name) @{ id = & $idOf $name } }
    $subnet = { param($vnet, $name) @{ id = "$(($Vnets | Where-Object Name -eq $vnet).Id)/subnets/$name" } }
    $sku = { param($name, $tier, $capacity) @{ name = $name; tier = $tier; capacity = $capacity } }
    $rule = { param($name, $priority, $direction, $access, $protocol, $source, $port) @{ name = $name; properties = @{ priority = $priority; direction = $direction; access = $access; protocol = $protocol; sourceAddressPrefix = $source; sourcePortRange = '*'; destinationAddressPrefix = '*'; destinationPortRange = $port } } }
    $vmByName = @{}; foreach ($m in $Machines) { $vmByName[$m.Name] = $m }
    $spokes = 'vnet-shared-5', 'vnet-apps-2', 'vnet-data-3', 'vnet-sandbox-4', 'vnet-dmz-6'
    $n = 0

    $rows = foreach ($r in $Resources) {
        $n++
        $kind = ''; $s = $null; $zones = $null; $managedBy = ''; $p = @{}
        switch -Wildcard ($r.type) {
            'microsoft.compute/virtualmachines' {
                $m = $vmByName[$r.name]
                $offer, $image = if ($m.Os -eq 'Windows') { 'WindowsServer', '2022-datacenter' } else { '0001-com-ubuntu-server-jammy', '22_04-lts' }
                $p = @{
                    hardwareProfile = @{ vmSize = $m.Sku }; licenseType = $(if ($m.Os -eq 'Windows') { 'Windows_Server' }); timeCreated = $m.TimeCreated
                    osProfile = @{ computerName = $m.Name }; diagnosticsProfile = @{ bootDiagnostics = @{ enabled = $m.BootDiagnostics } }
                    storageProfile = @{ osDisk = @{ osType = $m.Os; managedDisk = @{ id = "$($m.Id -replace '/virtualMachines/.*$')/disks/$($m.Name)-os" } }; imageReference = @{ offer = $offer; sku = $image } }
                    networkProfile = @{ networkInterfaces = @(& $ref "nic-$($m.Name)") }
                    extended = @{ instanceView = @{ powerState = @{ displayStatus = "VM $($m.Status)" }; osName = $m.Os; hyperVGeneration = 'V2' } }
                }
                $zones = @("$($n % 3 + 1)")
            }
            'microsoft.compute/virtualmachinescalesets' {
                $m = $ScaleSets | Where-Object Name -eq $r.name; $s = & $sku $m.Sku 'Standard' $m.Capacity
                $p = @{ orchestrationMode = $m.OrchestrationMode; upgradePolicy = @{ mode = 'Rolling' }; platformFaultDomainCount = 1; timeCreated = $m.TimeCreated
                    virtualMachineProfile = @{ storageProfile = @{ osDisk = @{ osType = $m.Os }; imageReference = @{ offer = 'UbuntuServer' } }; networkProfile = @{ networkInterfaceConfigurations = @(@{ properties = @{ enableAcceleratedNetworking = $true; ipConfigurations = @(@{ properties = @{ subnet = & $subnet $m.Vnet $m.Subnet } }) } }) } } }
            }
            'microsoft.compute/disks' { $s = & $sku 'Premium_LRS'; $p = @{ diskSizeGB = 256; diskState = 'Unattached'; diskIOPSReadWrite = 1100; diskMBpsReadWrite = 125; tier = 'P15'; encryption = @{ type = 'EncryptionAtRestWithPlatformKey' }; networkAccessPolicy = 'AllowAll'; publicNetworkAccess = 'Enabled'; timeCreated = '2025-03-11' } }
            'microsoft.compute/availabilitysets' { $p = @{ platformFaultDomainCount = 2; platformUpdateDomainCount = 5; virtualMachines = @() } }
            'microsoft.network/networkinterfaces' {
                $m = $vmByName[($r.name -replace '^nic-')]
                $p = @{ virtualMachine = @{ id = $m.Id }; enableAcceleratedNetworking = ($n % 2 -eq 0); enableIPForwarding = $false; ipConfigurations = @(@{ properties = @{ privateIPAddress = $m.PrivateIp; privateIPAllocationMethod = 'Dynamic'; subnet = & $subnet $m.Vnet $m.Subnet } }) }
            }
            'microsoft.network/virtualnetworks' {
                $v = $Vnets | Where-Object Name -eq $r.name
                $peers = if ($v.Name -eq 'vnet-hub-1') { $spokes } else { @('vnet-hub-1') }
                $p = @{
                    addressSpace = @{ addressPrefixes = @($v.AddressSpace) }; enableDdosProtection = ($v.Name -eq 'vnet-hub-1'); dhcpOptions = @{ dnsServers = @($v.DnsServers -split ', ' | Where-Object { $_ }) }
                    subnets = @($v.Subnets | ForEach-Object {
                        $props = @{ addressPrefix = $_.Prefix }
                        if ($_.RouteTable) { $props.routeTable = @{ id = "/subscriptions/x/routeTables/$($_.RouteTable)" } }
                        if ($_.SubnetName -like 'snet-*') { $props.networkSecurityGroup = & $ref 'networksecuritygroups-1' }
                        if ($_.SubnetName -eq 'snet-app' -and $v.Name -eq 'vnet-apps-2') { $props.natGateway = & $ref 'nat-apps' }
                        if ($_.SubnetName -eq 'snet-web') { $props.delegations = @(@{ properties = @{ serviceName = 'Microsoft.Web/serverFarms' } }) }
                        if ($_.SubnetName -eq 'snet-containers') { $props.delegations = @(@{ properties = @{ serviceName = 'Microsoft.App/environments' } }) }
                        @{ id = "$($v.Id)/subnets/$($_.SubnetName)"; name = $_.SubnetName; properties = $props }
                    })
                    virtualNetworkPeerings = @($peers | ForEach-Object { @{ name = "to-$_"; properties = @{ remoteVirtualNetwork = & $ref $_; peeringState = $(if ("$_$($v.Name)" -match 'sandbox') { 'Disconnected' } else { 'Connected' }); allowForwardedTraffic = $true
                        allowGatewayTransit = ($v.Name -eq 'vnet-hub-1' -and $_ -match 'apps|data'); useRemoteGateways = ($v.Name -match 'apps|data') } } })
                }
            }
            'microsoft.network/networksecuritygroups' { $p = @{ securityRules = @((& $rule 'allow-https' 100 'Inbound' 'Allow' 'Tcp' 'Internet' '443'), (& $rule 'allow-bastion' 110 'Inbound' 'Allow' 'Tcp' 'VirtualNetwork' '22,3389'), (& $rule 'deny-all' 4096 'Inbound' 'Deny' '*' '*' '*')) } }
            'microsoft.network/routetables' { $p = @{ disableBgpRoutePropagation = $true; routes = @(@{ name = 'default'; properties = @{ addressPrefix = '0.0.0.0/0'; nextHopType = 'VirtualAppliance'; nextHopIpAddress = '10.0.5.4' } }) } }
            'microsoft.network/publicipaddresses' { $s = & $sku 'Standard' 'Regional'; $zones = '1', '2', '3'; $p = @{ ipAddress = "20.206.10.$(20 + $n % 9)"; publicIPAllocationMethod = 'Static'; publicIPAddressVersion = 'IPv4' } }
            'microsoft.network/privateendpoints' {
                $target, $group, $home_ = @(@('sqlmi-core-prod', 'managedInstance', 'vnet-data-3'), @('stappsessionprod', 'blob', 'vnet-apps-2'), @('cosmos-orders-prod', 'Sql', 'vnet-data-3'))[[int]($r.name -replace '\D') - 1]
                $p = @{ privateLinkServiceConnections = @(@{ properties = @{ privateLinkServiceId = & $idOf $target; groupIds = @($group); privateLinkServiceConnectionState = @{ status = 'Approved' } } }); subnet = & $subnet $home_ 'snet-private-endpoints'; customDnsConfigs = @(@{ fqdn = "$target.privatelink.example"; ipAddresses = @("$(if ($home_ -like '*apps*') { '10.1.3' } else { '10.2.3' }).$($n % 50 + 4)") }) }
            }
            'microsoft.network/virtualnetworkgateways' {
                $vpn = $r.name -like 'vgw*'
                $p = @{ gatewayType = $(if ($vpn) { 'Vpn' } else { 'ExpressRoute' }); vpnType = 'RouteBased'; sku = @{ name = $(if ($vpn) { 'VpnGw2AZ' } else { 'ErGw1AZ' }) }; vpnGatewayGeneration = 'Generation2'; activeActive = $vpn; enableBgp = $vpn; bgpSettings = @{ asn = 65515 }; ipConfigurations = @(@{ properties = @{ subnet = & $subnet 'vnet-hub-1' 'GatewaySubnet' } }) }
            }
            'microsoft.network/localnetworkgateways' { $o = $r.name -match 'office'; $p = @{ gatewayIpAddress = $(if ($o) { '203.0.113.10' } else { '198.51.100.24' }); localNetworkAddressSpace = @{ addressPrefixes = @($(if ($o) { '192.168.10.0/24' } else { '192.168.40.0/22' })) } } }
            'microsoft.network/connections' {
                $p = switch ($r.name) {
                    'cn-datacenter' { @{ connectionType = 'ExpressRoute'; connectionStatus = 'Connected'; routingWeight = 0; virtualNetworkGateway1 = & $ref 'ergw-hub'; peer = & $ref 'erc-datacenter' } }
                    'cn-office-sao-paulo' { @{ connectionType = 'IPsec'; connectionStatus = 'Connected'; connectionProtocol = 'IKEv2'; enableBgp = $true; routingWeight = 10; virtualNetworkGateway1 = & $ref 'vgw-hub-vpn'; localNetworkGateway2 = & $ref 'lgw-office-sao-paulo' } }
                    default { @{ connectionType = 'IPsec'; connectionStatus = 'NotConnected'; connectionProtocol = 'IKEv2'; routingWeight = 10; virtualNetworkGateway1 = & $ref 'vgw-hub-vpn'; localNetworkGateway2 = & $ref 'lgw-factory-curitiba' } }
                }
            }
            'microsoft.network/expressroutecircuits' { $s = @{ name = 'Premium_MeteredData'; tier = 'Premium'; family = 'MeteredData' }; $p = @{ circuitProvisioningState = 'Enabled'; serviceProviderProvisioningState = 'Provisioned'; serviceProviderProperties = @{ serviceProviderName = 'Contoso Telecom'; peeringLocation = 'Sao Paulo'; bandwidthInMbps = 1000 }; peerings = @(@{ name = 'AzurePrivatePeering'; properties = @{ state = 'Enabled'; azureASN = 12076; peerASN = 65001; vlanId = 100; primaryPeerAddressPrefix = '172.16.0.0/30'; secondaryPeerAddressPrefix = '172.16.0.4/30' } }) } }
            'microsoft.network/azurefirewalls' { $zones = '1', '2', '3'; $p = @{ sku = @{ name = 'AZFW_VNet'; tier = 'Premium' }; threatIntelMode = 'Alert'; firewallPolicy = & $ref 'afwp-hub'; ipConfigurations = @(@{ properties = @{ privateIPAddress = '10.0.5.4'; subnet = & $subnet 'vnet-hub-1' 'AzureFirewallSubnet' } }) } }
            'microsoft.network/firewallpolicies' { $p = @{ sku = @{ tier = 'Premium' }; threatIntelMode = 'Deny'; intrusionDetection = @{ mode = 'Alert' }; dnsSettings = @{ enableProxy = $true }; firewalls = @(& $ref 'afw-hub') } }
            'microsoft.network/bastionhosts' { $s = & $sku 'Standard'; $p = @{ scaleUnits = 2; enableTunneling = $true; ipConfigurations = @(@{ properties = @{ subnet = & $subnet 'vnet-hub-1' 'AzureBastionSubnet' } }) } }
            'microsoft.network/natgateways' { $s = & $sku 'Standard'; $p = @{ idleTimeoutInMinutes = 4; subnets = @(& $subnet 'vnet-apps-2' 'snet-app') } }
            'microsoft.network/loadbalancers' { $s = & $sku 'Standard' 'Regional'; $p = @{ frontendIPConfigurations = @(@{ name = 'frontend-apps'; properties = @{ subnet = & $subnet 'vnet-apps-2' 'snet-app' } }); backendAddressPools = @(@{ name = 'pool-apps' }, @{ name = 'pool-api' })
                loadBalancingRules = @(@{ name = 'tcp-443'; properties = @{ protocol = 'Tcp'; frontendPort = 443; backendPort = 443; loadDistribution = 'Default' } }); probes = @(@{ name = 'tcp-443' }) } }
            'microsoft.network/applicationgateways' { $zones = '1', '2', '3'; $p = @{ operationalState = 'Running'; sku = @{ name = 'WAF_v2'; tier = 'WAF_v2' }; autoscaleConfiguration = @{ minCapacity = 1; maxCapacity = 10 }; webApplicationFirewallConfiguration = @{ enabled = $true }; enableHttp2 = $true; sslPolicy = @{ policyName = 'AppGwSslPolicy20220101' }; gatewayIPConfigurations = @(@{ properties = @{ subnet = & $subnet 'vnet-apps-2' 'snet-appgw' } }) } }
            'microsoft.network/trafficmanagerprofiles' { $p = @{ profileStatus = 'Enabled'; trafficRoutingMethod = 'Priority'; monitorConfig = @{ profileMonitorStatus = 'Online' }; dnsConfig = @{ fqdn = 'contoso.trafficmanager.net' } } }
            'microsoft.cdn/profiles' { $s = & $sku 'Premium_AzureFrontDoor'; $p = @{ resourceState = 'Active'; originResponseTimeoutSeconds = 60 } }
            'microsoft.network/*dnszones' { $p = @{ numberOfRecordSets = 14; numberOfVirtualNetworkLinks = 3 } }
            'microsoft.keyvault/vaults' { $p = @{ sku = @{ name = 'standard' }; vaultUri = "https://$($r.name).vault.azure.net/"; enableRbacAuthorization = $true; enableSoftDelete = $true; softDeleteRetentionInDays = 90; enablePurgeProtection = ($n % 2 -eq 0); publicNetworkAccess = 'Enabled'; networkAcls = @{ defaultAction = 'Allow' }; accessPolicies = @() } }
            'microsoft.managedidentity/*' { $p = @{ clientId = "aaaaaaaa-0000-0000-0000-0000000001$($n % 90 + 10)"; principalId = "bbbbbbbb-0000-0000-0000-0000000001$($n % 90 + 10)" } }
            'microsoft.storage/storageaccounts' { $kind = 'StorageV2'; $s = & $sku 'Standard_GRS' 'Standard'; $p = @{ accessTier = 'Hot'; supportsHttpsTrafficOnly = $true; minimumTlsVersion = 'TLS1_2'; allowBlobPublicAccess = $false; allowSharedKeyAccess = $true; publicNetworkAccess = 'Enabled'; networkAcls = @{ defaultAction = 'Deny'; bypass = 'AzureServices' }; primaryLocation = $r.location; statusOfPrimary = 'available'; creationTime = '2024-08-20' } }
            'microsoft.containerservice/managedclusters' {
                $pool = @{ name = 'system'; mode = 'System'; vmSize = 'Standard_D4s_v5'; count = 3; enableAutoScaling = $true; minCount = 3; maxCount = 6; maxPods = 110; osSKU = 'AzureLinux' }
                if ($r.name -eq 'aks-prod-apps') { $pool.vnetSubnetID = (& $subnet 'vnet-apps-2' 'snet-aks').id }
                $s = & $sku 'Base' 'Standard'; $p = @{ kubernetesVersion = '1.30.7'; powerState = @{ code = 'Running' }; networkProfile = @{ networkPlugin = 'azure'; networkPolicy = 'cilium'; outboundType = 'loadBalancer'; podCidr = '10.244.0.0/16'; serviceCidr = '10.100.0.0/16' }; enableRBAC = $true; agentPoolProfiles = @($pool) }
            }
            'microsoft.app/managedenvironments' { $p = @{ staticIp = '10.1.8.12'; vnetConfiguration = @{ internal = $true; infrastructureSubnetId = (& $subnet 'vnet-apps-2' 'snet-containers').id }; zoneRedundant = $true; publicNetworkAccess = 'Disabled' } }
            'microsoft.app/containerapps' { $p = @{ runningStatus = 'Running'; managedEnvironmentId = & $idOf 'cae-prod-shared'; configuration = @{ ingress = @{ external = $false; targetPort = 8080; transport = 'auto' } }; template = @{ scale = @{ minReplicas = 1; maxReplicas = 10 }; containers = @(@{ name = 'worker'; image = 'acrprodshared.azurecr.io/worker:1.8.2'; resources = @{ cpu = 0.5; memory = '1Gi' }; env = @(@{ name = 'DB_PASSWORD'; value = 'sample-secret-that-must-not-show' }) }) } } }
            'microsoft.web/sites' { $kind = if ($r.name -like 'func*') { 'functionapp,linux' } else { 'app,linux' }; $p = @{ state = 'Running'; defaultHostName = "$($r.name).azurewebsites.net"; serverFarmId = & $idOf 'plan-apps-premium'; httpsOnly = $true; publicNetworkAccess = 'Enabled'; virtualNetworkSubnetId = (& $subnet 'vnet-apps-2' 'snet-web').id } }
            'microsoft.web/serverfarms' { $kind = 'linux'; $s = & $sku 'P1v3' 'PremiumV3' 3; $p = @{ numberOfSites = 5; maximumNumberOfWorkers = 30; zoneRedundant = $true; status = 'Ready' } }
            'microsoft.sql/managedinstances' { $s = & $sku 'BC_Gen5' 'BusinessCritical'; $p = @{ state = 'Ready'; vCores = 16; storageSizeInGB = 1024; subnetId = (& $subnet 'vnet-data-3' 'snet-sqlmi').id; publicDataEndpointEnabled = $false; minimalTlsVersion = '1.2'; administratorLogin = 'sqladmin' } }
            'microsoft.sql/servers/databases' { $s = & $sku 'GP_Gen5' 'GeneralPurpose' 8; $p = @{ status = 'Online'; maxSizeBytes = 274877906944; zoneRedundant = $true; currentBackupStorageRedundancy = 'Geo'; collation = 'SQL_Latin1_General_CP1_CI_AS' } }
            'microsoft.recoveryservices/vaults' { $s = & $sku 'RS0' 'Standard'; $p = @{ redundancySettings = @{ standardTierStorageRedundancy = 'GeoRedundant'; crossRegionRestore = 'Enabled' }; securitySettings = @{ softDeleteSettings = @{ softDeleteState = 'Enabled' }; immutabilitySettings = @{ state = 'Unlocked' } }; publicNetworkAccess = 'Enabled' } }
            'microsoft.cognitiveservices/accounts' { $kind = 'OpenAI'; $s = & $sku 'S0'; $p = @{ endpoint = "https://$($r.name).openai.azure.com/"; publicNetworkAccess = 'Disabled'; disableLocalAuth = $true; dateCreated = '2025-06-02' } }
            'microsoft.search/searchservices' { $s = & $sku 'standard'; $p = @{ status = 'running'; replicaCount = 3; partitionCount = 1; semanticSearch = 'standard'; publicNetworkAccess = 'Enabled' } }
            'microsoft.devices/iothubs' { $s = & $sku 'S1' 'Standard' 2; $p = @{ state = 'Active'; hostName = "$($r.name).azure-devices.net"; minTlsVersion = '1.2'; publicNetworkAccess = 'Enabled'; eventHubEndpoints = @{ events = @{ partitionCount = 4; retentionTimeInDays = 1 } } } }
            'microsoft.hybridcompute/machines' { $p = @{ status = $(if ($r.name -like '*02') { 'Disconnected' } else { 'Connected' }); osType = 'Windows'; osSku = 'Windows Server 2019 Standard'; agentVersion = '1.49.02891'; dnsFqdn = "$($r.name).factory.example"; detectedProperties = @{ manufacturer = 'Contoso'; model = 'Rack 740'; logicalCoreCount = 32; totalPhysicalMemoryInGigabytes = 128 }; mssqlDiscovered = $true } }
            'microsoft.operationalinsights/workspaces' { $p = @{ sku = @{ name = 'PerGB2018' }; retentionInDays = 90; publicNetworkAccessForIngestion = 'Enabled'; publicNetworkAccessForQuery = 'Enabled' } }
            'microsoft.containerregistry/registries' { $s = & $sku 'Premium'; $p = @{ loginServer = "$($r.name).azurecr.io"; adminUserEnabled = $false; publicNetworkAccess = 'Disabled'; zoneRedundancy = 'Enabled'; policies = @{ softDeletePolicy = @{ status = 'enabled' } } } }
            'microsoft.containerinstance/containergroups' { $p = @{ instanceView = @{ state = 'Running' }; osType = 'Linux'; sku = 'Standard'; restartPolicy = 'OnFailure'; containers = @(@{ name = 'batch'; properties = @{ image = 'acrprodshared.azurecr.io/batch:2.1'; resources = @{ requests = @{ cpu = 1; memoryInGB = 2 } }; environmentVariables = @(@{ name = 'API_KEY'; value = 'sample-secret-that-must-not-show' }) } }) } }
            'microsoft.documentdb/databaseaccounts' { $p = @{ EnabledApiTypes = $(if ($r.name -like '*mongo') { 'MongoDB' } else { 'Sql' }); consistencyPolicy = @{ defaultConsistencyLevel = 'Session' }; documentEndpoint = "https://$($r.name).documents.azure.com:443/"; writeLocations = @(@{ locationName = 'East US 2' }); enableAutomaticFailover = $true; backupPolicy = @{ type = 'Continuous' }; publicNetworkAccess = 'Enabled'; disableLocalAuth = $false } }
            'microsoft.cache/redis' { $p = @{ sku = @{ name = 'Premium'; family = 'P'; capacity = 2 }; redisVersion = '6.0'; hostName = "$($r.name).redis.cache.windows.net"; sslPort = 6380; enableNonSslPort = $false; minimumTlsVersion = '1.2'; shardCount = 2 } }
            'microsoft.cache/redisenterprise' { $s = & $sku 'Balanced_B10'; $p = @{ resourceState = 'Running'; redisVersion = '7.4'; minimumTlsVersion = '1.2' } }
            'microsoft.dbfor*/flexibleservers' { $s = & $sku 'Standard_D4ds_v5' 'GeneralPurpose'; $p = @{ state = 'Ready'; version = $(if ($r.name -like 'pg*') { '16' } else { '8.0' }); storage = @{ storageSizeGB = 512 }; highAvailability = @{ mode = 'ZoneRedundant' }; backup = @{ backupRetentionDays = 14; geoRedundantBackup = 'Enabled' }; network = @{ publicNetworkAccess = 'Disabled' }; administratorLogin = 'dbadmin' } }
            'microsoft.apimanagement/service' { $s = & $sku 'Standard' $null 1; $p = @{ gatewayUrl = "https://$($r.name).azure-api.net"; virtualNetworkType = 'None'; publicNetworkAccess = 'Enabled'; platformVersion = 'stv2'; createdAtUtc = '2024-05-14' } }
            'microsoft.insights/components' { $p = @{ Application_Type = 'web'; WorkspaceResourceId = & $idOf 'workspaces-1'; IngestionMode = 'LogAnalytics'; RetentionInDays = 90; CreationDate = '2024-05-14' } }
            'microsoft.insights/metricalerts' { $p = @{ severity = 2; enabled = $true; evaluationFrequency = 'PT5M'; windowSize = 'PT15M'; scopes = @(& $idOf 'sqlmi-core-prod') } }
            'microsoft.kusto/clusters' { $s = & $sku 'Standard_E8ads_v5' 'Standard' 3; $p = @{ state = 'Running'; uri = "https://$($r.name).westeurope.kusto.windows.net"; enableDiskEncryption = $true; publicNetworkAccess = 'Enabled' } }
            'microsoft.databricks/workspaces' { $s = & $sku 'premium'; $p = @{ workspaceUrl = 'adb-1234567890.11.azuredatabricks.net'; publicNetworkAccess = 'Enabled'; parameters = @{ enableNoPublicIp = @{ value = $true } } } }
            'microsoft.synapse/workspaces' { $p = @{ managedVirtualNetwork = 'default'; publicNetworkAccess = 'Enabled'; sqlAdministratorLogin = 'synadmin' } }
            'microsoft.logic/workflows' { $p = @{ state = 'Enabled'; createdTime = '2024-11-02'; changedTime = '2025-10-20' } }
            'microsoft.automation/automationaccounts' { $p = @{ sku = @{ name = 'Basic' }; state = 'Ok'; publicNetworkAccess = $true; creationTime = '2024-02-19' } }
            'microsoft.machinelearningservices/workspaces' { $s = & $sku 'Basic'; $p = @{ friendlyName = 'Demand forecast'; storageAccount = & $idOf 'stplatformauditprod'; keyVault = & $idOf 'vaults-1'; publicNetworkAccess = 'Enabled'; creationTime = '2025-02-11' } }
            'microsoft.sqlvirtualmachine/*' { $p = @{ sqlImageOffer = 'SQL2022-WS2022'; sqlImageSku = 'Enterprise'; sqlServerLicenseType = 'AHUB'; sqlManagement = 'Full' } }
            'microsoft.web/staticsites' { $s = & $sku 'Standard'; $p = @{ defaultHostname = 'swa-marketing.azurestaticapps.net'; branch = 'main' } }
            '*/namespaces' { $s = & $sku 'Standard' 'Standard' 2; $p = @{ status = 'Active'; minimumTlsVersion = '1.2'; publicNetworkAccess = 'Enabled'; zoneRedundant = $true } }
        }
        [pscustomobject]@{ id = $r.id; name = $r.name; type = $r.type; kind = $kind; location = $r.location; subscriptionId = $r.subscriptionId; resourceGroup = $r.resourceGroup; sku = $s; zones = $zones; tags = $r.tags; managedBy = $managedBy; properties = $p }
    }
    # The same shape as the answer of Azure
    return @($rows | ConvertTo-Json -Depth 20 | ConvertFrom-Json)
}

function New-AerSampleOperations {
    param($Machines, $Resources, [hashtable] $SubscriptionMap)

    $day = { param($days, $format = 'yyyy-MM-dd HH:mm') [datetime]::UtcNow.Date.AddDays($days).AddHours(3).ToString($format) }
    $subs = @($SubscriptionMap.GetEnumerator() | Sort-Object Key | ForEach-Object Value)
    $find = { param($name) $Resources | Where-Object name -eq $name | Select-Object -First 1 }
    $rowOf = { param($r, $more) $o = [ordered]@{ Name = $r.name; Id = $r.id; ResourceGroup = $r.resourceGroup; Location = $r.location; SubscriptionName = $SubscriptionMap[$r.subscriptionId.ToLowerInvariant()] }; foreach ($k in $more.Keys) { $o[$k] = $more[$k] }; [pscustomobject]$o }
    $vault = & $find 'rsv-platform-prod'

    $i = 0
    $items = foreach ($m in $Machines) {
        $i++
        if ($i % 3 -eq 0) { continue }
        [pscustomobject]@{
            Name = $m.Name; Id = "$($vault.id)/backupFabrics/Azure/protectionContainers/c$i/protectedItems/vm$i"; SourceId = $m.Id; Workload = 'VM'; Vault = $vault.name; BackupPolicy = 'policy-daily-30d'
            Health = $(if ($i -eq 7) { 'ActionRequired' } else { 'Passed' }); State = $(if ($i -eq 10) { 'ProtectionStopped' } else { 'Protected' }); LastStatus = $(if ($i -eq 7) { 'Failed' } else { 'Completed' })
            LastBackup = & $day (-1); LastPoint = & $day $(if ($i -eq 7) { -6 } else { -1 }); ResourceGroup = $vault.resourceGroup; SubscriptionName = $m.SubscriptionName
        }
    }
    $covered = @($items.SourceId)
    $retire = { param($name, $problem, $feature, $days, $impact) $r = & $find $name; [pscustomobject]@{ Problem = $problem; Solution = 'Move to the version that Microsoft recommends before the date.'; Service = $feature; Impact = $impact; RetiresOn = & $day $days 'yyyy-MM-dd'; Resource = $r.name; ResourceType = $r.type; ResourceId = $r.id; ResourceGroup = $r.resourceGroup; SubscriptionName = $SubscriptionMap[$r.subscriptionId.ToLowerInvariant()]; HelpUrl = 'https://azure.microsoft.com/updates/' } }
    $quota = { param($name, $used, $limit, $location, $sub) [pscustomobject]@{ Quota = $name; Used = $used; Limit = $limit; Percent = [math]::Round(100 * $used / $limit, 1); Location = $location; SubscriptionName = $subs[$sub] } }

    [ordered]@{
        serviceHealth = [pscustomobject]@{
            FailedChecks = @()
            Events = @(
                [pscustomobject]@{ Type = 'ServiceIssue'; Status = 'Active'; Title = 'Virtual Machines - Brazil South - Investigating connectivity issues'; TrackingId = 'SMPL-001'; Summary = '<p>A subset of customers can see intermittent failures when connecting to virtual machines.</p>'; Started = & $day 0; Ended = ''; AzureServices = @('Virtual Machines', 'Virtual Network'); Regions = @('Brazil South'); Subscriptions = @($subs[1]) }
                [pscustomobject]@{ Type = 'PlannedMaintenance'; Status = 'Active'; Title = 'Planned maintenance for Azure SQL Managed Instance'; TrackingId = 'SMPL-002'; Summary = '<p>A short reconfiguration can happen in this window.</p>'; Started = & $day 9; Ended = & $day 10; AzureServices = @('SQL Managed Instance'); Regions = @('West Europe'); Subscriptions = @($subs[2]) }
                [pscustomobject]@{ Type = 'Retirement'; Status = 'Active'; Title = 'Basic SKU public IP addresses are retired'; TrackingId = 'SMPL-003'; Summary = '<p>Upgrade to the Standard SKU.</p>'; Started = & $day (-40); Ended = & $day 120; AzureServices = @('Virtual Network'); Regions = @('Global'); Subscriptions = @($subs) }
                [pscustomobject]@{ Type = 'ServiceIssue'; Status = 'Resolved'; Title = 'Azure Front Door - Elevated latency'; TrackingId = 'SMPL-004'; Summary = '<p>The issue was mitigated after a configuration change was reverted.</p>'; Started = & $day (-21); Ended = & $day (-20); AzureServices = @('Azure Front Door'); Regions = @('Global'); Subscriptions = @($subs[0]) }
            )
            Retirements = @(
                (& $retire 'aks-prod-apps' 'Upgrade to a supported version of Kubernetes' 'Kubernetes 1.30' 45 'High')
                (& $retire 'redis-commerce-prod' 'Move to Azure Managed Redis' 'Azure Cache for Redis' 300 'Medium')
                (& $retire 'agw-prod-public' 'Stop using TLS 1.0 and 1.1' 'TLS 1.0 and 1.1' 90 'Medium')
            )
            Tickets = @([pscustomobject]@{ Ticket = '2612150040001234'; Title = 'Slow failover of the managed instance'; Service = 'SQL Managed Instance'; Severity = 'moderate'; Status = 'Open'; SupportPlan = 'Standard support'; CreatedOn = & $day (-4); LastChange = & $day (-1); SubscriptionName = $subs[2] })
        }
        backup = [pscustomobject]@{
            FailedChecks = @(); Items = @($items); TotalVMs = @($Machines).Count
            Unprotected = @($Machines | Where-Object { $_.Id -notin $covered } | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Id = $_.Id; ResourceGroup = $_.ResourceGroup; Location = $_.Location; SubscriptionName = $_.SubscriptionName } })
        }
        capacity = [pscustomobject]@{
            FailedChecks = @()
            Quotas = @((& $quota 'Standard DSv5 Family vCPUs' 92 100 'brazilsouth' 1), (& $quota 'Total Regional vCPUs' 148 200 'brazilsouth' 1), (& $quota 'Standard ESv5 Family vCPUs' 48 100 'westeurope' 2), (& $quota 'Virtual Machines' 9 25000 'eastus2' 0))
            Storage = @((& $rowOf (& $find 'stplatformauditprod') @{ UsedGB = 1843.27 }), (& $rowOf (& $find 'stappsessionprod') @{ UsedGB = 212.4 }))
            Reservations = @(
                [pscustomobject]@{ Sku = 'Standard_D4s_v5'; ResourceType = 'virtualMachines'; Location = 'brazilsouth'; Term = 'P3Y'; Quantity = 4; LookBack = 'Last30Days'; CostNow = 3280.0; CostReserved = 1410.0; Savings = 1870.0; Currency = 'BRL'; SubscriptionName = $subs[1] }
                [pscustomobject]@{ Sku = 'Standard_E8s_v5'; ResourceType = 'virtualMachines'; Location = 'westeurope'; Term = 'P1Y'; Quantity = 2; LookBack = 'Last30Days'; CostNow = 2954.0; CostReserved = 1890.0; Savings = 1064.0; Currency = 'BRL'; SubscriptionName = $subs[2] }
            )
        }
    }
}
