# What the report shows of each Azure service. Only the properties of this list leave the collector, so a
# property that can hold a secret, such as the environment variables of a container, never gets in the report.
#
#   # Category
#   ## Service | resource type | kind (a regular expression, optional)
#   Label = path of the property
#   * Table | path of a list | Column = path; Column = path
#
# A path goes through lists. "a ?? b" takes the first with a value, and these can follow a path:
#   |leaf   the name at the end of a resource ID, with a link to that resource
#   |count  how many there are
#   |date   the day
$script:AerServiceCatalogText = @'
# Compute
## Virtual machines | microsoft.compute/virtualmachines
Size = properties.hardwareProfile.vmSize
OS = properties.storageProfile.osDisk.osType
Power state = properties.extended.instanceView.powerState.displayStatus
Computer name = properties.osProfile.computerName
OS name = properties.extended.instanceView.osName
OS version = properties.extended.instanceView.osVersion
Image = properties.storageProfile.imageReference.offer
Image SKU = properties.storageProfile.imageReference.sku
Generation = properties.extended.instanceView.hyperVGeneration
Availability set = properties.availabilitySet.id|leaf
Proximity placement group = properties.proximityPlacementGroup.id|leaf
Zone = zones
Hybrid benefit = properties.licenseType
Security type = properties.securityProfile.securityType
Encryption at host = properties.securityProfile.encryptionAtHost
OS disk = properties.storageProfile.osDisk.managedDisk.id|leaf
Data disks = properties.storageProfile.dataDisks.managedDisk.id|leaf
Network interfaces = properties.networkProfile.networkInterfaces.id|leaf
Boot diagnostics = properties.diagnosticsProfile.bootDiagnostics.enabled
Created = properties.timeCreated|date
## VM extensions | microsoft.compute/virtualmachines/extensions
Publisher = properties.publisher
Extension type = properties.type
Version = properties.typeHandlerVersion
Automatic upgrade = properties.enableAutomaticUpgrade
State = properties.provisioningState
Virtual machine = id|parent
## VM scale sets | microsoft.compute/virtualmachinescalesets
SKU = sku.name
Instances = sku.capacity
Orchestration = properties.orchestrationMode
Upgrade policy = properties.upgradePolicy.mode
OS = properties.virtualMachineProfile.storageProfile.osDisk.osType
Image = properties.virtualMachineProfile.storageProfile.imageReference.offer
Subnet = properties.virtualMachineProfile.networkProfile.networkInterfaceConfigurations.properties.ipConfigurations.properties.subnet.id|leaf
Network security group = properties.virtualMachineProfile.networkProfile.networkInterfaceConfigurations.properties.networkSecurityGroup.id|leaf
Accelerated networking = properties.virtualMachineProfile.networkProfile.networkInterfaceConfigurations.properties.enableAcceleratedNetworking
Fault domains = properties.platformFaultDomainCount
Extensions = properties.virtualMachineProfile.extensionProfile.extensions.name
Zone = zones
Created = properties.timeCreated|date
## Managed disks | microsoft.compute/disks
SKU = sku.name
Size (GB) = properties.diskSizeGB
State = properties.diskState
Attached to = managedBy|leaf
OS = properties.osType
IOPS = properties.diskIOPSReadWrite
MB/s = properties.diskMBpsReadWrite
Performance tier = properties.tier
Encryption = properties.encryption.type
Network access = properties.networkAccessPolicy
Public network access = properties.publicNetworkAccess
Max shares = properties.maxShares
Zone = zones
Created = properties.timeCreated|date
## Snapshots | microsoft.compute/snapshots
SKU = sku.name
Size (GB) = properties.diskSizeGB
Incremental = properties.incremental
Source = properties.creationData.sourceResourceId|leaf
Created = properties.timeCreated|date
## Availability sets | microsoft.compute/availabilitysets
Fault domains = properties.platformFaultDomainCount
Update domains = properties.platformUpdateDomainCount
Virtual machines = properties.virtualMachines.id|leaf
## Proximity placement groups | microsoft.compute/proximityplacementgroups
Virtual machines = properties.virtualMachines.id|leaf
Availability sets = properties.availabilitySets.id|leaf
VM scale sets = properties.virtualMachineScaleSets.id|leaf
## Cloud services | microsoft.compute/cloudservices
State = properties.provisioningState
Upgrade mode = properties.upgradeMode
## Cloud services (classic) | microsoft.classiccompute/domainnames
State = properties.status
Host name = properties.hostName
## Virtual Desktop host pools | microsoft.desktopvirtualization/hostpools
Host pool type = properties.hostPoolType
Load balancing = properties.loadBalancerType
Max sessions = properties.maxSessionLimit
Preferred app group = properties.preferredAppGroupType
Start VM on connect = properties.startVMOnConnect
Validation environment = properties.validationEnvironment
Public network access = properties.publicNetworkAccess
## Virtual Desktop session hosts | microsoft.desktopvirtualization/hostpools/sessionhosts
Status = properties.status
Host pool = id|parent
Virtual machine = properties.resourceId|leaf
Sessions = properties.sessions
Allows new sessions = properties.allowNewSession
Agent version = properties.agentVersion
OS version = properties.osVersion
Update state = properties.updateState
## Azure VMware Solution | microsoft.avs/privateclouds
SKU = sku.name
Cluster size = properties.managementCluster.clusterSize
Availability strategy = properties.availability.strategy
Internet = properties.internet
Encryption = properties.encryption.status
Network block = properties.networkBlock
ExpressRoute circuit = properties.circuit.expressRouteID|leaf
# Containers
## AKS clusters | microsoft.containerservice/managedclusters
Kubernetes version = properties.currentKubernetesVersion ?? properties.kubernetesVersion
SKU tier = sku.tier
Power state = properties.powerState.code
Network plugin = properties.networkProfile.networkPlugin
Plugin mode = properties.networkProfile.networkPluginMode
Network policy = properties.networkProfile.networkPolicy
Outbound type = properties.networkProfile.outboundType
Pod CIDR = properties.networkProfile.podCidr
Service CIDR = properties.networkProfile.serviceCidr
Private cluster = properties.apiServerAccessProfile.enablePrivateCluster
API server = properties.fqdn ?? properties.privateFQDN
RBAC = properties.enableRBAC
Entra ID integration = properties.aadProfile.managed
Local accounts disabled = properties.disableLocalAccounts
Automatic upgrade = properties.autoUpgradeProfile.upgradeChannel
Node OS upgrade = properties.autoUpgradeProfile.nodeOSUpgradeChannel
Node resource group = properties.nodeResourceGroup
Subnet = properties.agentPoolProfiles.vnetSubnetID|leaf
Container insights = properties.addonProfiles.omsagent.enabled
* Node pools | properties.agentPoolProfiles | Name = name; Mode = mode; Size = vmSize; Nodes = count; Autoscale = enableAutoScaling; Minimum = minCount; Maximum = maxCount; Max pods = maxPods; Os = osSKU; Version = currentOrchestratorVersion; Zones = availabilityZones; Subnet = vnetSubnetID|leaf
## OpenShift clusters | microsoft.redhatopenshift/openshiftclusters
Version = properties.clusterProfile.version
Domain = properties.clusterProfile.domain
API visibility = properties.apiserverProfile.visibility
API server = properties.apiserverProfile.url
Ingress visibility = properties.ingressProfiles.visibility
Control plane size = properties.masterProfile.vmSize
Control plane subnet = properties.masterProfile.subnetId|leaf
Worker size = properties.workerProfiles.vmSize
Workers = properties.workerProfiles.count
Worker subnet = properties.workerProfiles.subnetId|leaf
Pod CIDR = properties.networkProfile.podCidr
Service CIDR = properties.networkProfile.serviceCidr
Outbound type = properties.networkProfile.outboundType
## Container apps | microsoft.app/containerapps
Status = properties.runningStatus
Environment = properties.managedEnvironmentId ?? properties.environmentId|leaf
Workload profile = properties.workloadProfileName
Host name = properties.configuration.ingress.fqdn
External ingress = properties.configuration.ingress.external
Ingress port = properties.configuration.ingress.targetPort
Transport = properties.configuration.ingress.transport
Insecure connections = properties.configuration.ingress.allowInsecure
Dapr = properties.configuration.dapr.enabled
Min replicas = properties.template.scale.minReplicas
Max replicas = properties.template.scale.maxReplicas
* Containers | properties.template.containers | Name = name; Image = image; CPU = resources.cpu; Memory = resources.memory
## Container apps environments | microsoft.app/managedenvironments
Static IP = properties.staticIp
Internal = properties.vnetConfiguration.internal
Subnet = properties.vnetConfiguration.infrastructureSubnetId|leaf
Zone redundant = properties.zoneRedundant
Public network access = properties.publicNetworkAccess
Workload profiles = properties.workloadProfiles.name
Dapr version = properties.daprConfiguration.version
KEDA version = properties.kedaConfiguration.version
## Container instances | microsoft.containerinstance/containergroups
State = properties.instanceView.state ?? properties.provisioningState
OS = properties.osType
SKU = properties.sku
IP address = properties.ipAddress.ip
IP type = properties.ipAddress.type
Ports = properties.ipAddress.ports.port
Restart policy = properties.restartPolicy
Subnet = properties.subnetIds.id|leaf
* Containers | properties.containers | Name = name; Image = properties.image; CPU = properties.resources.requests.cpu; Memory GB = properties.resources.requests.memoryInGB; State = properties.instanceView.currentState.state; Restarts = properties.instanceView.restartCount
## Container registries | microsoft.containerregistry/registries
SKU = sku.name
Login server = properties.loginServer
Admin user = properties.adminUserEnabled
Anonymous pull = properties.anonymousPullEnabled
Public network access = properties.publicNetworkAccess
Zone redundant = properties.zoneRedundancy
Encryption = properties.encryption.status
Soft delete = properties.policies.softDeletePolicy.status
Content trust = properties.policies.trustPolicy.status
Private endpoints = properties.privateEndpointConnections.properties.privateEndpoint.id|leaf
Created = properties.creationDate|date
# Databases
## SQL servers | microsoft.sql/servers
Host name = properties.fullyQualifiedDomainName
State = properties.state
Version = properties.version
Min TLS = properties.minimalTlsVersion
Public network access = properties.publicNetworkAccess
Entra ID only = properties.administrators.azureADOnlyAuthentication
Admin = properties.administratorLogin
Private endpoints = properties.privateEndpointConnections.properties.privateEndpoint.id|leaf
## SQL databases | microsoft.sql/servers/databases
Server = id|parent
Status = properties.status
SKU = sku.name
SKU tier = sku.tier
Capacity = sku.capacity
Max size (bytes) = properties.maxSizeBytes
Elastic pool = properties.elasticPoolId|leaf
Zone redundant = properties.zoneRedundant
Backup redundancy = properties.currentBackupStorageRedundancy
Read replicas = properties.readScale
Hybrid benefit = properties.licenseType
Secondary region = properties.defaultSecondaryLocation
Collation = properties.collation
Created = properties.creationDate|date
## SQL elastic pools | microsoft.sql/servers/elasticpools
Server = id|parent
State = properties.state
SKU = sku.name
SKU tier = sku.tier
Capacity = sku.capacity
Max size (bytes) = properties.maxSizeBytes
Zone redundant = properties.zoneRedundant
Hybrid benefit = properties.licenseType
## SQL managed instances | microsoft.sql/managedinstances
State = properties.state
SKU = sku.name
vCores = properties.vCores
Storage (GB) = properties.storageSizeInGB
Hybrid benefit = properties.licenseType
Host name = properties.fullyQualifiedDomainName
Subnet = properties.subnetId|leaf
Public endpoint = properties.publicDataEndpointEnabled
Min TLS = properties.minimalTlsVersion
Zone redundant = properties.zoneRedundant
Entra ID only = properties.administrators.azureADOnlyAuthentication
Admin = properties.administratorLogin
## SQL managed databases | microsoft.sql/managedinstances/databases
Managed instance = id|parent
Status = properties.status
Collation = properties.collation
Secondary region = properties.defaultSecondaryLocation
Created = properties.creationDate|date
## SQL on virtual machines | microsoft.sqlvirtualmachine/sqlvirtualmachines
Virtual machine = properties.virtualMachineResourceId|leaf
Image = properties.sqlImageOffer
SQL edition = properties.sqlImageSku
License = properties.sqlServerLicenseType
Management = properties.sqlManagement
## PostgreSQL flexible servers | microsoft.dbforpostgresql/flexibleservers
State = properties.state
Version = properties.version
SKU = sku.name
SKU tier = sku.tier
Storage (GB) = properties.storage.storageSizeGB
Host name = properties.fullyQualifiedDomainName
High availability = properties.highAvailability.mode
Backup retention (days) = properties.backup.backupRetentionDays
Geo-redundant backup = properties.backup.geoRedundantBackup
Public network access = properties.network.publicNetworkAccess
Subnet = properties.network.delegatedSubnetResourceId|leaf
Private DNS zone = properties.network.privateDnsZoneArmResourceId|leaf
Entra ID authentication = properties.authConfig.activeDirectoryAuth
Password authentication = properties.authConfig.passwordAuth
Replication role = properties.replicationRole
Zone = properties.availabilityZone
Admin = properties.administratorLogin
## PostgreSQL servers (single) | microsoft.dbforpostgresql/servers
State = properties.userVisibleState
Version = properties.version
SKU = sku.name
SKU tier = sku.tier
Storage (MB) = properties.storageProfile.storageMB
Min TLS = properties.minimalTlsVersion
SSL enforcement = properties.sslEnforcement
Public network access = properties.publicNetworkAccess
Backup retention (days) = properties.storageProfile.backupRetentionDays
Geo-redundant backup = properties.storageProfile.geoRedundantBackup
Admin = properties.administratorLogin
## MySQL flexible servers | microsoft.dbformysql/flexibleservers
State = properties.state
Version = properties.version
SKU = sku.name
SKU tier = sku.tier
Storage (GB) = properties.storage.storageSizeGB
Storage auto-grow = properties.storage.autoGrow
Host name = properties.fullyQualifiedDomainName
High availability = properties.highAvailability.mode
Backup retention (days) = properties.backup.backupRetentionDays
Geo-redundant backup = properties.backup.geoRedundantBackup
Public network access = properties.network.publicNetworkAccess
Subnet = properties.network.delegatedSubnetResourceId|leaf
Replication role = properties.replicationRole
Zone = properties.availabilityZone
Admin = properties.administratorLogin
## MySQL servers (single) | microsoft.dbformysql/servers
State = properties.userVisibleState
Version = properties.version
SKU = sku.name
SKU tier = sku.tier
Storage (MB) = properties.storageProfile.storageMB
Min TLS = properties.minimalTlsVersion
SSL enforcement = properties.sslEnforcement
Public network access = properties.publicNetworkAccess
Backup retention (days) = properties.storageProfile.backupRetentionDays
Geo-redundant backup = properties.storageProfile.geoRedundantBackup
Admin = properties.administratorLogin
## MariaDB servers | microsoft.dbformariadb/servers
State = properties.userVisibleState
Version = properties.version
SKU = sku.name
SKU tier = sku.tier
Storage (MB) = properties.storageProfile.storageMB
Min TLS = properties.minimalTlsVersion
SSL enforcement = properties.sslEnforcement
Public network access = properties.publicNetworkAccess
Admin = properties.administratorLogin
## Cosmos DB accounts | microsoft.documentdb/databaseaccounts
API = properties.EnabledApiTypes
Default consistency = properties.consistencyPolicy.defaultConsistencyLevel
Endpoint = properties.documentEndpoint
Write regions = properties.writeLocations.locationName
Read regions = properties.readLocations.locationName
Automatic failover = properties.enableAutomaticFailover
Multi-region writes = properties.enableMultipleWriteLocations
Backup = properties.backupPolicy.type
Free tier = properties.enableFreeTier
Capabilities = properties.capabilities.name
Public network access = properties.publicNetworkAccess
Local keys disabled = properties.disableLocalAuth
Min TLS = properties.minimalTlsVersion
Subnets allowed = properties.virtualNetworkRules.id|leaf
Private endpoints = properties.privateEndpointConnections.properties.privateEndpoint.id|leaf
## Azure Cache for Redis | microsoft.cache/redis
SKU = properties.sku.name
Family = properties.sku.family
Capacity = properties.sku.capacity
Redis version = properties.redisVersion
Host name = properties.hostName
Port = properties.sslPort
Non-SSL port = properties.enableNonSslPort
Min TLS = properties.minimumTlsVersion
Shards = properties.shardCount
Public network access = properties.publicNetworkAccess
Max clients = properties.redisConfiguration.maxclients
Subnet = properties.subnetId|leaf
Zone = zones
Private endpoints = properties.privateEndpointConnections.properties.privateEndpoint.id|leaf
## Azure Managed Redis | microsoft.cache/redisenterprise
SKU = sku.name
Capacity = sku.capacity
State = properties.resourceState
Redis version = properties.redisVersion
Host name = properties.hostName
Min TLS = properties.minimumTlsVersion
Zone = zones
# Storage
## Storage accounts | microsoft.storage/storageaccounts
SKU = sku.name
Kind = kind
Access tier = properties.accessTier
HTTPS only = properties.supportsHttpsTrafficOnly
Min TLS = properties.minimumTlsVersion
Anonymous blob access = properties.allowBlobPublicAccess
Shared key access = properties.allowSharedKeyAccess
Cross-tenant replication = properties.allowCrossTenantReplication
Public network access = properties.publicNetworkAccess
Firewall default action = properties.networkAcls.defaultAction
Firewall exceptions = properties.networkAcls.bypass
IP rules = properties.networkAcls.ipRules.value
Subnets allowed = properties.networkAcls.virtualNetworkRules.id|leaf
Private endpoints = properties.privateEndpointConnections.properties.privateEndpoint.id|leaf
Hierarchical namespace = properties.isHnsEnabled
SFTP = properties.isSftpEnabled
NFS v3 = properties.isNfsV3Enabled
Large file shares = properties.largeFileSharesState
Infrastructure encryption = properties.encryption.requireInfrastructureEncryption
Primary region = properties.primaryLocation
Primary status = properties.statusOfPrimary
Secondary region = properties.secondaryLocation
Secondary status = properties.statusOfSecondary
Created = properties.creationTime|date
## NetApp volumes | microsoft.netapp/netappaccounts/capacitypools/volumes
Capacity pool = id|parent
Service level = properties.serviceLevel
Quota (bytes) = properties.usageThreshold
Protocol = properties.protocolTypes
Network features = properties.networkFeatures
Subnet = properties.subnetId|leaf
Security style = properties.securityStyle
SMB encryption = properties.smbEncryption
LDAP = properties.ldapEnabled
Cool access = properties.coolAccess
Throughput (MiB/s) = properties.actualThroughputMibps
UNIX permissions = properties.unixPermissions
# Network
## Virtual networks | microsoft.network/virtualnetworks
Address space = properties.addressSpace.addressPrefixes
Subnets = properties.subnets|count
Peerings = properties.virtualNetworkPeerings|count
DNS servers = properties.dhcpOptions.dnsServers
DDoS protection = properties.enableDdosProtection
Encryption = properties.encryption.enabled
* Subnets | properties.subnets | Name = name; Prefix = properties.addressPrefix ?? properties.addressPrefixes; Addresses used = properties.ipConfigurations|count; NSG = properties.networkSecurityGroup.id|leaf; Route table = properties.routeTable.id|leaf; NAT gateway = properties.natGateway.id|leaf; Delegation = properties.delegations.properties.serviceName; Service endpoints = properties.serviceEndpoints.service; Default outbound access = properties.defaultOutboundAccess
* Peerings | properties.virtualNetworkPeerings | Name = name; Remote network = properties.remoteVirtualNetwork.id|leaf; State = properties.peeringState; Remote prefixes = properties.remoteAddressSpace.addressPrefixes; Gateway transit = properties.allowGatewayTransit; Remote gateways = properties.useRemoteGateways; Forwarded traffic = properties.allowForwardedTraffic
## Network interfaces | microsoft.network/networkinterfaces
Attached to = properties.virtualMachine.id ?? properties.privateEndpoint.id|leaf
Private IP = properties.ipConfigurations.properties.privateIPAddress
Allocation = properties.ipConfigurations.properties.privateIPAllocationMethod
Public IP = properties.ipConfigurations.properties.publicIPAddress.id|leaf
Subnet = properties.ipConfigurations.properties.subnet.id|leaf
Network security group = properties.networkSecurityGroup.id|leaf
Accelerated networking = properties.enableAcceleratedNetworking
IP forwarding = properties.enableIPForwarding
DNS servers = properties.dnsSettings.dnsServers
MAC address = properties.macAddress
## Network security groups | microsoft.network/networksecuritygroups
Rules = properties.securityRules|count
Subnets = properties.subnets.id|leaf
Network interfaces = properties.networkInterfaces.id|leaf
Flow logs = properties.flowLogs.id|leaf
* Security rules | properties.securityRules | Priority = properties.priority; Name = name; Direction = properties.direction; Access = properties.access; Protocol = properties.protocol; Source = properties.sourceAddressPrefix ?? properties.sourceAddressPrefixes; Source port = properties.sourcePortRange ?? properties.sourcePortRanges; Destination = properties.destinationAddressPrefix ?? properties.destinationAddressPrefixes; Destination port = properties.destinationPortRange ?? properties.destinationPortRanges
## Flow logs | microsoft.network/networkwatchers/flowlogs
Enabled = properties.enabled
Target = properties.targetResourceId|leaf
Storage account = properties.storageId|leaf
Retention (days) = properties.retentionPolicy.days
Traffic analytics = properties.flowAnalyticsConfiguration.networkWatcherFlowAnalyticsConfiguration.enabled
Version = properties.format.version
## Route tables | microsoft.network/routetables
Routes = properties.routes|count
BGP propagation disabled = properties.disableBgpRoutePropagation
Subnets = properties.subnets.id|leaf
* Routes | properties.routes | Name = name; Prefix = properties.addressPrefix; NextHop = properties.nextHopType; Next hop address = properties.nextHopIpAddress
## Public IP addresses | microsoft.network/publicipaddresses
IP address = properties.ipAddress
SKU = sku.name
SKU tier = sku.tier
Allocation = properties.publicIPAllocationMethod
Version = properties.publicIPAddressVersion
Used by = properties.ipConfiguration.id ?? properties.natGateway.id|leaf
Host name = properties.dnsSettings.fqdn
DDoS protection = properties.ddosSettings.protectionMode
Zone = zones
## Public IP prefixes | microsoft.network/publicipprefixes
Prefix = properties.ipPrefix
SKU = sku.name
Addresses = properties.publicIPAddresses|count
Zone = zones
## Load balancers | microsoft.network/loadbalancers
SKU = sku.name
SKU tier = sku.tier
Frontends = properties.frontendIPConfigurations|count
Backend pools = properties.backendAddressPools|count
Rules = properties.loadBalancingRules|count
Probes = properties.probes|count
Public IP = properties.frontendIPConfigurations.properties.publicIPAddress.id|leaf
Subnet = properties.frontendIPConfigurations.properties.subnet.id|leaf
* Rules | properties.loadBalancingRules | Name = name; Protocol = properties.protocol; Frontend port = properties.frontendPort; Backend port = properties.backendPort; Session affinity = properties.loadDistribution; Backend pool = properties.backendAddressPool.id|leaf; Probe = properties.probe.id|leaf
## Application gateways | microsoft.network/applicationgateways
State = properties.operationalState
SKU = properties.sku.name
SKU tier = properties.sku.tier
Instances = properties.sku.capacity
Autoscale minimum = properties.autoscaleConfiguration.minCapacity
Autoscale maximum = properties.autoscaleConfiguration.maxCapacity
WAF = properties.webApplicationFirewallConfiguration.enabled
WAF policy = properties.firewallPolicy.id|leaf
Min TLS = properties.sslPolicy.minProtocolVersion
TLS policy = properties.sslPolicy.policyName
HTTP/2 = properties.enableHttp2
Public IP = properties.frontendIPConfigurations.properties.publicIPAddress.id|leaf
Subnet = properties.gatewayIPConfigurations.properties.subnet.id|leaf
Zone = zones
* Listeners | properties.httpListeners | Name = name; Protocol = properties.protocol; Host name = properties.hostName ?? properties.hostNames; Frontend port = properties.frontendPort.id|leaf; Certificate = properties.sslCertificate.id|leaf
* Backend settings | properties.backendHttpSettingsCollection | Name = name; Protocol = properties.protocol; Backend port = properties.port; Timeout (s) = properties.requestTimeout; Session affinity = properties.cookieBasedAffinity
## WAF policies | microsoft.network/applicationgatewaywebapplicationfirewallpolicies
State = properties.policySettings.state
Mode = properties.policySettings.mode
Rule sets = properties.managedRules.managedRuleSets.ruleSetType
Custom rules = properties.customRules|count
Application gateways = properties.applicationGateways.id|leaf
## WAF policies (Front Door) | microsoft.network/frontdoorwebapplicationfirewallpolicies
State = properties.policySettings.enabledState
Mode = properties.policySettings.mode
SKU = sku.name
Rule sets = properties.managedRules.managedRuleSets.ruleSetType
Custom rules = properties.customRules.rules|count
## Front Door and CDN profiles | microsoft.cdn/profiles
SKU = sku.name
State = properties.resourceState
Origin timeout (s) = properties.originResponseTimeoutSeconds
Front Door ID = properties.frontDoorId
## Front Door (classic) | microsoft.network/frontdoors
State = properties.enabledState
Friendly name = properties.friendlyName
Host name = properties.cName
Backend pools = properties.backendPools.name
Frontends = properties.frontendEndpoints.name
Routing rules = properties.routingRules.name
WAF policy = properties.frontendEndpoints.properties.webApplicationFirewallPolicyLink.id|leaf
## Traffic Manager profiles | microsoft.network/trafficmanagerprofiles
Status = properties.profileStatus
Routing method = properties.trafficRoutingMethod
Monitor status = properties.monitorConfig.profileMonitorStatus
Host name = properties.dnsConfig.fqdn
Endpoints = properties.endpoints|count
* Endpoints | properties.endpoints | Name = name; Target = properties.target; Status = properties.endpointStatus; Health = properties.endpointMonitorStatus; Priority = properties.priority; Weight = properties.weight
## Azure Firewall | microsoft.network/azurefirewalls
SKU = properties.sku.name
SKU tier = properties.sku.tier
Threat intelligence = properties.threatIntelMode
Private IP = properties.ipConfigurations.properties.privateIPAddress ?? properties.hubIPAddresses.privateIPAddress
Public IP = properties.ipConfigurations.properties.publicIPAddress.id|leaf
Subnet = properties.ipConfigurations.properties.subnet.id|leaf
Policy = properties.firewallPolicy.id|leaf
Virtual hub = properties.virtualHub.id|leaf
Zone = zones
* Classic network rules | properties.networkRuleCollections.properties.rules | Name = name; Protocol = protocols; Source = sourceAddresses ?? sourceIpGroups|leaf; Destination = destinationAddresses ?? destinationFqdns; Destination port = destinationPorts
* Classic application rules | properties.applicationRuleCollections.properties.rules | Name = name; Source = sourceAddresses ?? sourceIpGroups|leaf; Destination = targetFqdns ?? fqdnTags
## Firewall policies | microsoft.network/firewallpolicies
SKU tier = properties.sku.tier
Threat intelligence = properties.threatIntelMode
Intrusion detection = properties.intrusionDetection.mode
DNS proxy = properties.dnsSettings.enableProxy
DNS servers = properties.dnsSettings.servers
TLS inspection = properties.transportSecurity.certificateAuthority.name
Parent policy = properties.basePolicy.id|leaf
Firewalls = properties.firewalls.id|leaf
Rule collection groups = properties.ruleCollectionGroups.id|leaf
## Firewall rule collection groups | microsoft.network/firewallpolicies/rulecollectiongroups
Policy = id|parent
Priority = properties.priority
Collections = properties.ruleCollections.name
* Collections | properties.ruleCollections | Name = name; Priority = priority; Access = action.type; Rules = rules|count
* Firewall rules | properties.ruleCollections.rules | Name = name; Kind = ruleType; Protocol = ipProtocols ?? protocols.protocolType; Source = sourceAddresses ?? sourceIpGroups|leaf; Destination = destinationAddresses ?? destinationFqdns ?? targetFqdns ?? fqdnTags ?? destinationIpGroups|leaf; Destination port = destinationPorts ?? protocols.port; Translated address = translatedAddress ?? translatedFqdn; Translated port = translatedPort
## IP groups | microsoft.network/ipgroups
Addresses = properties.ipAddresses
Firewall policies = properties.firewallPolicies.id|leaf
## Bastion hosts | microsoft.network/bastionhosts
SKU = sku.name
Scale units = properties.scaleUnits
Host name = properties.dnsName
Public IP = properties.ipConfigurations.properties.publicIPAddress.id|leaf
Subnet = properties.ipConfigurations.properties.subnet.id|leaf
Tunneling = properties.enableTunneling
Copy and paste disabled = properties.disableCopyPaste
## NAT gateways | microsoft.network/natgateways
SKU = sku.name
Idle timeout (min) = properties.idleTimeoutInMinutes
Public IP = properties.publicIpAddresses.id|leaf
Public prefixes = properties.publicIpPrefixes.id|leaf
Subnets = properties.subnets.id|leaf
Zone = zones
## Virtual network gateways | microsoft.network/virtualnetworkgateways
Gateway type = properties.gatewayType
VPN type = properties.vpnType
SKU = properties.sku.name
Generation = properties.vpnGatewayGeneration
Active-active = properties.activeActive
BGP = properties.enableBgp
BGP ASN = properties.bgpSettings.asn
BGP address = properties.bgpSettings.bgpPeeringAddress
Public IP = properties.ipConfigurations.properties.publicIPAddress.id|leaf
Subnet = properties.ipConfigurations.properties.subnet.id|leaf
## Local network gateways | microsoft.network/localnetworkgateways
Gateway address = properties.gatewayIpAddress ?? properties.fqdn
Address space = properties.localNetworkAddressSpace.addressPrefixes
BGP ASN = properties.bgpSettings.asn
## Gateway connections | microsoft.network/connections
Connection type = properties.connectionType
Status = properties.connectionStatus
Protocol = properties.connectionProtocol
Mode = properties.connectionMode
Gateway = properties.virtualNetworkGateway1.id|leaf
Remote gateway = properties.localNetworkGateway2.id ?? properties.virtualNetworkGateway2.id ?? properties.peer.id|leaf
Routing weight = properties.routingWeight
BGP = properties.enableBgp
## ExpressRoute circuits | microsoft.network/expressroutecircuits
Circuit status = properties.circuitProvisioningState
Provider status = properties.serviceProviderProvisioningState
Provider = properties.serviceProviderProperties.serviceProviderName
Peering location = properties.serviceProviderProperties.peeringLocation
Bandwidth (Mbps) = properties.serviceProviderProperties.bandwidthInMbps
SKU tier = sku.tier
Billing = sku.family
Global Reach = properties.globalReachEnabled
* Peerings | properties.peerings | Name = name; State = properties.state; Azure ASN = properties.azureASN; Peer ASN = properties.peerASN; VLAN = properties.vlanId; Primary prefix = properties.primaryPeerAddressPrefix; Secondary prefix = properties.secondaryPeerAddressPrefix
## Virtual WANs | microsoft.network/virtualwans
WAN type = properties.type
Hubs = properties.virtualHubs.id|leaf
VPN sites = properties.vpnSites.id|leaf
Branch to branch = properties.allowBranchToBranchTraffic
VPN encryption disabled = properties.disableVpnEncryption
## Virtual hubs | microsoft.network/virtualhubs
Address space = properties.addressPrefix
SKU = properties.sku
Virtual WAN = properties.virtualWan.id|leaf
Routing state = properties.routingState
Routing preference = properties.hubRoutingPreference
Router ASN = properties.virtualRouterAsn
Router addresses = properties.virtualRouterIps
Firewall = properties.azureFirewall.id|leaf
VPN gateway = properties.vpnGateway.id|leaf
ExpressRoute gateway = properties.expressRouteGateway.id|leaf
## VPN sites | microsoft.network/vpnsites
Address space = properties.addressSpace.addressPrefixes
Device vendor = properties.deviceProperties.deviceVendor
Virtual WAN = properties.virtualWan.id|leaf
* Links | properties.vpnSiteLinks | Name = name; IP address = properties.ipAddress; Provider = properties.linkProperties.linkProviderName; Speed (Mbps) = properties.linkProperties.linkSpeedInMbps
## VPN gateways (Virtual WAN) | microsoft.network/vpngateways
Virtual hub = properties.virtualHub.id|leaf
Scale units = properties.vpnGatewayScaleUnit
BGP ASN = properties.bgpSettings.asn
VPN sites = properties.connections.properties.remoteVpnSite.id|leaf
## ExpressRoute gateways (Virtual WAN) | microsoft.network/expressroutegateways
Virtual hub = properties.virtualHub.id|leaf
Minimum scale units = properties.autoScaleConfiguration.bounds.min
Maximum scale units = properties.autoScaleConfiguration.bounds.max
## Private endpoints | microsoft.network/privateendpoints
Target = properties.privateLinkServiceConnections.properties.privateLinkServiceId ?? properties.manualPrivateLinkServiceConnections.properties.privateLinkServiceId|leaf
Target type = properties.privateLinkServiceConnections.properties.groupIds ?? properties.manualPrivateLinkServiceConnections.properties.groupIds
Status = properties.privateLinkServiceConnections.properties.privateLinkServiceConnectionState.status ?? properties.manualPrivateLinkServiceConnections.properties.privateLinkServiceConnectionState.status
Host names = properties.customDnsConfigs.fqdn
Private IP = properties.customDnsConfigs.ipAddresses
Subnet = properties.subnet.id|leaf
Network interfaces = properties.networkInterfaces.id|leaf
## Private Link services | microsoft.network/privatelinkservices
Alias = properties.alias
Load balancer = properties.loadBalancerFrontendIpConfigurations.id|leaf
Connections = properties.privateEndpointConnections|count
## Public DNS zones | microsoft.network/dnszones
Record sets = properties.numberOfRecordSets
Maximum record sets = properties.maxNumberOfRecordSets
Name servers = properties.nameServers
## Private DNS zones | microsoft.network/privatednszones
Record sets = properties.numberOfRecordSets
Network links = properties.numberOfVirtualNetworkLinks
Links with registration = properties.numberOfVirtualNetworkLinksWithRegistration
## Private DNS links | microsoft.network/privatednszones/virtualnetworklinks
Zone name = id|parent
Virtual network = properties.virtualNetwork.id|leaf
Automatic registration = properties.registrationEnabled
State = properties.virtualNetworkLinkState
## DNS private resolvers | microsoft.network/dnsresolvers
Virtual network = properties.virtualNetwork.id|leaf
State = properties.dnsResolverState
## DDoS protection plans | microsoft.network/ddosprotectionplans
Virtual networks = properties.virtualNetworks.id|leaf
Public IP addresses = properties.publicIPAddresses.id|leaf
# Security
## Key vaults | microsoft.keyvault/vaults
SKU = properties.sku.name
Vault URI = properties.vaultUri
RBAC = properties.enableRbacAuthorization
Soft delete = properties.enableSoftDelete
Soft delete retention (days) = properties.softDeleteRetentionInDays
Purge protection = properties.enablePurgeProtection
Public network access = properties.publicNetworkAccess
Firewall default action = properties.networkAcls.defaultAction
Access policies = properties.accessPolicies|count
Disk encryption = properties.enabledForDiskEncryption
Private endpoints = properties.privateEndpointConnections.properties.privateEndpoint.id|leaf
* Access policies | properties.accessPolicies | Object ID = objectId; Keys = permissions.keys; Secrets = permissions.secrets; Certificates = permissions.certificates
## Managed identities | microsoft.managedidentity/userassignedidentities
Client ID = properties.clientId
Principal ID = properties.principalId
## Managed HSM | microsoft.keyvault/managedhsms
SKU = sku.name
Host name = properties.hsmUri
Status = properties.statusMessage
Purge protection = properties.enablePurgeProtection
# Web
## App Service plans | microsoft.web/serverfarms
SKU = sku.name
SKU tier = sku.tier
Instances = sku.capacity
OS = kind
Apps = properties.numberOfSites
Maximum workers = properties.maximumNumberOfWorkers
Per-app scaling = properties.perSiteScaling
Zone redundant = properties.zoneRedundant
Status = properties.status
## App Services and Functions | microsoft.web/sites
Kind = kind
State = properties.state
Host name = properties.defaultHostName
App Service plan = properties.serverFarmId|leaf
HTTPS only = properties.httpsOnly
Client certificate = properties.clientCertEnabled
Public network access = properties.publicNetworkAccess
Subnet = properties.virtualNetworkSubnetId|leaf
Runtime = properties.siteProperties.properties.value
Availability = properties.availabilityState
Host names = properties.hostNames
Outbound addresses = properties.outboundIpAddresses
Private endpoints = properties.privateEndpointConnections.properties.privateEndpoint.id|leaf
## Deployment slots | microsoft.web/sites/slots
App = id|parent
State = properties.state
Host name = properties.defaultHostName
HTTPS only = properties.httpsOnly
## Static web apps | microsoft.web/staticsites
SKU = sku.name
Host name = properties.defaultHostname
Repository = properties.repositoryUrl
Branch = properties.branch
Custom domains = properties.customDomains
## App Service environments | microsoft.web/hostingenvironments
Status = properties.status
Version = kind
Load balancing = properties.internalLoadBalancingMode
Zone redundant = properties.zoneRedundant
Subnet = properties.virtualNetwork.id|leaf
## App Configuration | microsoft.appconfiguration/configurationstores
SKU = sku.name
Endpoint = properties.endpoint
Local keys disabled = properties.disableLocalAuth
Public network access = properties.publicNetworkAccess
Purge protection = properties.enablePurgeProtection
# Integration
## API Management | microsoft.apimanagement/service
SKU = sku.name
Capacity = sku.capacity
Gateway URL = properties.gatewayUrl
Public IP = properties.publicIPAddresses
Private IP = properties.privateIPAddresses
VNet type = properties.virtualNetworkType
Subnet = properties.virtualNetworkConfiguration.subnetResourceId|leaf
Public network access = properties.publicNetworkAccess
Platform version = properties.platformVersion
Zone = zones
Created = properties.createdAtUtc|date
## Service Bus namespaces | microsoft.servicebus/namespaces
SKU = sku.name
Capacity = sku.capacity
Status = properties.status
Endpoint = properties.serviceBusEndpoint
Min TLS = properties.minimumTlsVersion
Local keys disabled = properties.disableLocalAuth
Public network access = properties.publicNetworkAccess
Zone redundant = properties.zoneRedundant
Created = properties.createdAt|date
## Logic Apps | microsoft.logic/workflows
State = properties.state
Endpoint = properties.accessEndpoint
Integration account = properties.integrationAccount.id|leaf
Created = properties.createdTime|date
Changed = properties.changedTime|date
## Event Grid topics | microsoft.eventgrid/topics
SKU = sku.name
Endpoint = properties.endpoint
Input schema = properties.inputSchema
Local keys disabled = properties.disableLocalAuth
Public network access = properties.publicNetworkAccess
## Data factories | microsoft.datafactory/factories
Version = properties.version
Public network access = properties.publicNetworkAccess
Repository = properties.repoConfiguration.repositoryName
Purview account = properties.purviewConfiguration.purviewResourceId|leaf
Created = properties.createTime|date
# Analytics
## Event Hubs namespaces | microsoft.eventhub/namespaces
SKU = sku.name
Throughput units = sku.capacity
Status = properties.status
Endpoint = properties.serviceBusEndpoint
Auto-inflate = properties.isAutoInflateEnabled
Maximum throughput units = properties.maximumThroughputUnits
Kafka = properties.kafkaEnabled
Min TLS = properties.minimumTlsVersion
Local keys disabled = properties.disableLocalAuth
Zone redundant = properties.zoneRedundant
Created = properties.createdAt|date
## Databricks workspaces | microsoft.databricks/workspaces
SKU = sku.name
Workspace URL = properties.workspaceUrl
Managed resource group = properties.managedResourceGroupId|leaf
No public IP = properties.parameters.enableNoPublicIp.value
Virtual network = properties.parameters.customVirtualNetworkId.value|leaf
Public subnet = properties.parameters.customPublicSubnetName.value
Private subnet = properties.parameters.customPrivateSubnetName.value
Storage account = properties.parameters.storageAccountName.value
Infrastructure encryption = properties.parameters.requireInfrastructureEncryption.value
Public network access = properties.publicNetworkAccess
Created = properties.createdDateTime|date
## Data Explorer clusters | microsoft.kusto/clusters
SKU = sku.name
Instances = sku.capacity
State = properties.state
Endpoint = properties.uri
Ingestion endpoint = properties.dataIngestionUri
Disk encryption = properties.enableDiskEncryption
Streaming ingestion = properties.enableStreamingIngest
Autoscale = properties.optimizedAutoscale.isEnabled
Subnet = properties.virtualNetworkConfiguration.subnetId|leaf
Public network access = properties.publicNetworkAccess
## Synapse workspaces | microsoft.synapse/workspaces
Workspace type = properties.workspaceType
Managed resource group = properties.managedResourceGroupName
Managed virtual network = properties.managedVirtualNetwork
Data exfiltration protection = properties.managedVirtualNetworkSettings.preventDataExfiltration
Public network access = properties.publicNetworkAccess
Admin = properties.sqlAdministratorLogin
Private endpoints = properties.privateEndpointConnections.properties.privateEndpoint.id|leaf
## Purview accounts | microsoft.purview/accounts
SKU = sku.name
Capacity = sku.capacity
Friendly name = properties.friendlyName
Managed resource group = properties.managedResourceGroupName
Public network access = properties.publicNetworkAccess
Created = properties.createdAt|date
## Stream Analytics jobs | microsoft.streamanalytics/streamingjobs
State = properties.jobState
SKU = properties.sku.name
Job type = properties.jobType
Compatibility level = properties.compatibilityLevel
Late arrival limit (s) = properties.eventsLateArrivalMaxDelayInSeconds
Out of order limit (s) = properties.eventsOutOfOrderMaxDelayInSeconds
Output error policy = properties.outputErrorPolicy
Cluster = properties.cluster.id|leaf
Last output = properties.lastOutputEventTime|date
Created = properties.createdDate|date
## Stream Analytics clusters | microsoft.streamanalytics/clusters
SKU = sku.name
Capacity = sku.capacity
Capacity assigned = properties.capacityAssigned
Created = properties.createdDate|date
## Microsoft Fabric capacities | microsoft.fabric/capacities
SKU = sku.name
State = properties.state
## HDInsight clusters | microsoft.hdinsight/clusters
Version = properties.clusterVersion
Cluster type = properties.clusterDefinition.kind
State = properties.clusterState
Tier = properties.tier
OS = properties.osType
Created = properties.createdDate|date
# AI
## Azure AI services | microsoft.cognitiveservices/accounts
Kind = kind
SKU = sku.name
Endpoint = properties.endpoint
Custom domain = properties.customSubDomainName
Public network access = properties.publicNetworkAccess
Firewall default action = properties.networkAcls.defaultAction
IP rules = properties.networkAcls.ipRules.value
Subnets allowed = properties.networkAcls.virtualNetworkRules.id|leaf
Local keys disabled = properties.disableLocalAuth
Private endpoints = properties.privateEndpointConnections.properties.privateEndpoint.id|leaf
Created = properties.dateCreated|date
## Azure AI Search | microsoft.search/searchservices
SKU = sku.name
Status = properties.status
Replicas = properties.replicaCount
Partitions = properties.partitionCount
Hosting mode = properties.hostingMode
Semantic search = properties.semanticSearch
Local keys disabled = properties.disableLocalAuth
Public network access = properties.publicNetworkAccess
Encryption enforcement = properties.encryptionWithCmk.enforcement
Private endpoints = properties.privateEndpointConnections.properties.privateEndpoint.id|leaf
## Machine Learning workspaces | microsoft.machinelearningservices/workspaces
Kind = kind
SKU = sku.name
Friendly name = properties.friendlyName
Storage account = properties.storageAccount|leaf
Key vault = properties.keyVault|leaf
Application Insights = properties.applicationInsights|leaf
Container registry = properties.containerRegistry|leaf
Public network access = properties.publicNetworkAccess
High business impact = properties.hbiWorkspace
Created = properties.creationTime|date
# IoT
## IoT hubs | microsoft.devices/iothubs
SKU = sku.name
SKU tier = sku.tier
Capacity = sku.capacity
State = properties.state
Host name = properties.hostName
Min TLS = properties.minTlsVersion
Public network access = properties.publicNetworkAccess
IP rules = properties.ipFilterRules|count
Regions = properties.locations.location
Event partitions = properties.eventHubEndpoints.events.partitionCount
Event retention (days) = properties.eventHubEndpoints.events.retentionTimeInDays
# Monitoring
## Log Analytics workspaces | microsoft.operationalinsights/workspaces
SKU = properties.sku.name
Retention (days) = properties.retentionInDays
Daily cap (GB) = properties.workspaceCapping.dailyQuotaGb
Public ingestion = properties.publicNetworkAccessForIngestion
Public query = properties.publicNetworkAccessForQuery
Created = properties.createdDate|date
## Application Insights | microsoft.insights/components
Application type = properties.Application_Type
Workspace = properties.WorkspaceResourceId|leaf
Ingestion mode = properties.IngestionMode
Retention (days) = properties.RetentionInDays
Sampling (%) = properties.SamplingPercentage
Public ingestion = properties.publicNetworkAccessForIngestion
Public query = properties.publicNetworkAccessForQuery
Local keys disabled = properties.DisableLocalAuth
Created = properties.CreationDate|date
## Metric alerts | microsoft.insights/metricalerts
Severity = properties.severity
Enabled = properties.enabled
Frequency = properties.evaluationFrequency
Window = properties.windowSize
Targets = properties.scopes|leaf
Action groups = properties.actions.actionGroupId|leaf
## Autoscale settings | microsoft.insights/autoscalesettings
Enabled = properties.enabled
Target = properties.targetResourceUri|leaf
Profiles = properties.profiles.name
Minimum = properties.profiles.capacity.minimum
Maximum = properties.profiles.capacity.maximum
# Management
## Recovery Services vaults | microsoft.recoveryservices/vaults
SKU = sku.name
SKU tier = sku.tier
Storage redundancy = properties.redundancySettings.standardTierStorageRedundancy
Cross-region restore = properties.redundancySettings.crossRegionRestore
Soft delete = properties.securitySettings.softDeleteSettings.softDeleteState
Immutability = properties.securitySettings.immutabilitySettings.state
Public network access = properties.publicNetworkAccess
Private endpoints for backup = properties.privateEndpointStateForBackup
Private endpoints for recovery = properties.privateEndpointStateForSiteRecovery
## Backup vaults | microsoft.dataprotection/backupvaults
Storage redundancy = properties.storageSettings.type
Soft delete = properties.securitySettings.softDeleteSettings.state
Immutability = properties.securitySettings.immutabilitySettings.state
## Automation accounts | microsoft.automation/automationaccounts
SKU = properties.sku.name
State = properties.state
Public network access = properties.publicNetworkAccess
Local keys disabled = properties.disableLocalAuth
Created = properties.creationTime|date
## Runbooks | microsoft.automation/automationaccounts/runbooks
Automation account = id|parent
Runbook type = properties.runbookType
State = properties.state
Created = properties.creationTime|date
Changed = properties.lastModifiedTime|date
## Maintenance configurations | microsoft.maintenance/maintenanceconfigurations
Maintenance scope = properties.maintenanceScope
Starts = properties.maintenanceWindow.startDateTime
Duration = properties.maintenanceWindow.duration
Repeats = properties.maintenanceWindow.recurEvery
Time zone = properties.maintenanceWindow.timeZone
# Hybrid
## Azure Arc servers | microsoft.hybridcompute/machines
Status = properties.status
OS = properties.osType
OS name = properties.osSku ?? properties.osName
OS version = properties.osVersion
Agent version = properties.agentVersion
Host name = properties.dnsFqdn ?? properties.machineFqdn
Domain = properties.domainName
Cloud provider = properties.cloudMetadata.provider
Manufacturer = properties.detectedProperties.manufacturer
Model = properties.detectedProperties.model
Processor = properties.detectedProperties.processorNames
Logical cores = properties.detectedProperties.logicalCoreCount
Memory (GB) = properties.detectedProperties.totalPhysicalMemoryInGigabytes
Serial number = properties.detectedProperties.serialNumber
SQL Server found = properties.mssqlDiscovered
License status = properties.licenseProfile.licenseStatus
Last change = properties.lastStatusChange|date
## Azure Arc Kubernetes | microsoft.kubernetes/connectedclusters
Status = properties.connectivityStatus
Distribution = properties.distribution
Kubernetes version = properties.kubernetesVersion
Total nodes = properties.totalNodeCount
Agent version = properties.agentVersion
Last change = properties.lastConnectivityTime|date
'@

function ConvertFrom-AerFieldText {
    param([string] $Text)
    $label, $path = $Text -split '\s+=\s+', 2
    $op = ''
    if ($path -match '^(.*)\|(\w+)$') { $path = $Matches[1]; $op = $Matches[2] }
    [pscustomobject]@{ Label = $label.Trim(); Paths = @($path -split '\s*\?\?\s*' | ForEach-Object { , @($_.Trim() -split '\.') }); Op = $op }
}

# The services of the list above, in its order.
function Get-AerServiceCatalog {
    if ($script:AerServiceCatalog) { return $script:AerServiceCatalog }
    $category = ''; $entry = $null
    $list = [System.Collections.Generic.List[object]]::new()
    foreach ($line in ($script:AerServiceCatalogText -split '\r?\n')) {
        if (-not $line.Trim()) { continue }
        if ($line -match '^# (.+)$') { $category = $Matches[1].Trim(); continue }
        if ($line -match '^## (.+)$') {
            $name, $type, $kind = $Matches[1] -split '\s*\|\s*', 3
            $entry = [pscustomobject]@{
                Category = $category; Service = $name.Trim(); Type = $type.Trim(); KindPattern = "$kind"
                Fields = [System.Collections.Generic.List[object]]::new(); Tables = [System.Collections.Generic.List[object]]::new()
            }
            $list.Add($entry); continue
        }
        if ($line -match '^\* ([^|]+)\|([^|]+)\|(.+)$') {
            $title, $path, $columns = $Matches[1].Trim(), $Matches[2].Trim(), $Matches[3]
            $entry.Tables.Add([pscustomobject]@{ Label = $title; Path = @($path -split '\.'); Columns = @($columns -split ';' | ForEach-Object { ConvertFrom-AerFieldText $_.Trim() }) })
            continue
        }
        $entry.Fields.Add((ConvertFrom-AerFieldText $line))
    }
    $script:AerServiceCatalog = @($list)
    return $script:AerServiceCatalog
}

# The values at the end of a path. A list on the way is followed item by item.
function Get-AerPathNodes {
    param($Object, [string[]] $Path)
    $nodes = [System.Collections.Generic.List[object]]::new()
    if ($null -ne $Object) { $nodes.Add($Object) }
    foreach ($segment in $Path) {
        $next = [System.Collections.Generic.List[object]]::new()
        foreach ($node in $nodes) {
            $value = $null
            if ($node -is [System.Collections.IDictionary]) { $value = $node[$segment] }
            elseif ($node -isnot [string] -and $node -isnot [ValueType]) {
                $property = $node.PSObject.Properties[$segment]
                if ($property) { $value = $property.Value }
            }
            if ($null -eq $value) { continue }
            if ($value -is [System.Collections.IEnumerable] -and $value -isnot [string] -and $value -isnot [System.Collections.IDictionary]) {
                foreach ($item in $value) { if ($null -ne $item) { $next.Add($item) } }
            } else { $next.Add($value) }
        }
        $nodes = $next
    }
    return , $nodes.ToArray()
}

# The resource that an ID belongs to: a subnet belongs to its network, and a frontend to its load balancer.
function Get-AerParentId {
    param([string] $Id)
    $parts = $Id -split '/'
    if ($parts.Count -gt 10) { ($parts[0..($parts.Count - 3)]) -join '/' } else { $Id }
}

function Get-AerFieldValue {
    param($Row, $Field, [int] $Limit = 25)
    foreach ($path in $Field.Paths) {
        $nodes = Get-AerPathNodes $Row $path
        if ($Field.Op -eq 'count') { return [pscustomobject]@{ Value = "$($nodes.Count)"; Ids = @() } }
        $ids = [System.Collections.Generic.List[string]]::new()
        $values = foreach ($node in $nodes) {
            if ($node -is [bool]) { if ($node) { 'Yes' } else { 'No' } }
            elseif ($Field.Op -eq 'date') {
                $date = [datetime]::MinValue
                if ($node -is [datetime]) { $node.ToString('yyyy-MM-dd') }
                elseif ([datetime]::TryParse("$node", [cultureinfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::AdjustToUniversal, [ref] $date)) { $date.ToString('yyyy-MM-dd') }
            }
            elseif ($Field.Op -in 'leaf', 'parent') {
                $id = "$node".TrimEnd('/')
                if ($Field.Op -eq 'parent') { $id = Get-AerParentId $id }
                if (-not $id) { continue }
                if ($id -match '^/subscriptions/') { $ids.Add($id) }
                # "/loadBalancers/lb1/frontendIPConfigurations/web": the name of the resource says more than the name of its part
                if ($id -match '/([^/]+)/(?:frontendIPConfigurations|ipConfigurations|virtualMachines/[^/]+/networkInterfaces)/') { $Matches[1] }
                else { ($id -split '/')[-1] }
            }
            elseif ($node -is [datetime]) { $node.ToString('yyyy-MM-dd HH:mm') }
            elseif ($node -is [string]) { if ($node.Trim()) { $node.Trim() } }
            elseif ($node -is [ValueType]) { [string]::Format([cultureinfo]::InvariantCulture, '{0}', $node) }
        }
        $values = @($values | Where-Object { $_ -and $_ -notin 'null', 'NotSpecified' } | Select-Object -Unique)
        if (-not $values.Count) { continue }
        $text = @($values | Select-Object -First $Limit) -join ', '
        if ($values.Count -gt $Limit) { $text += " (+$($values.Count - $Limit))" }
        return [pscustomobject]@{ Value = $text; Ids = @($ids | Select-Object -Unique -First 50) }
    }
    return [pscustomobject]@{ Value = ''; Ids = @() }
}

# Turns the rows of Resource Graph into the services of the report.
function ConvertTo-AerServices {
    param($Rows, [hashtable] $SubscriptionMap = @{}, [int] $TableLimit = 500)

    $byType = @{}
    foreach ($row in @($Rows)) {
        if (-not $row) { continue }
        $type = "$($row.type)".ToLowerInvariant()
        if (-not $byType.ContainsKey($type)) { $byType[$type] = [System.Collections.Generic.List[object]]::new() }
        $byType[$type].Add($row)
    }

    foreach ($entry in (Get-AerServiceCatalog)) {
        $found = $byType[$entry.Type]
        if (-not $found) { continue }
        $items = foreach ($row in $found) {
            if ($entry.KindPattern -and "$($row.kind)" -notmatch $entry.KindPattern) { continue }
            # The master database of a SQL server is not of the person.
            if ($entry.Type -eq 'microsoft.sql/servers/databases' -and $row.name -eq 'master') { continue }
            $details = foreach ($field in $entry.Fields) {
                $value = Get-AerFieldValue $row $field
                if ($value.Value -eq '') { continue }
                if (@($value.Ids).Count) { [pscustomobject]@{ label = $field.Label; value = $value.Value; ids = @($value.Ids) } }
                else { [pscustomobject]@{ label = $field.Label; value = $value.Value } }
            }
            $tables = foreach ($table in $entry.Tables) {
                $nodes = Get-AerPathNodes $row $table.Path
                if (-not $nodes.Count) { continue }
                $lines = foreach ($node in @($nodes | Select-Object -First $TableLimit)) {
                    $line = [ordered]@{}
                    foreach ($column in $table.Columns) { $line[$column.Label] = (Get-AerFieldValue $node $column 12).Value }
                    [pscustomobject]$line
                }
                if ($table.Columns[0].Label -eq 'Priority') { $lines = @($lines | Sort-Object { $_.Direction }, { [int]("$($_.Priority)" -replace '\D', '0') }) }
                [pscustomobject]@{ Label = $table.Label; Total = $nodes.Count; Rows = @($lines) }
            }
            $subId = "$($row.subscriptionId)"
            [pscustomobject]@{
                Name             = "$($row.name)"
                Id               = "$($row.id)"
                SubscriptionName = "$(if ($subId) { $SubscriptionMap[$subId.ToLowerInvariant()] ?? $subId })"
                ResourceGroup    = "$($row.resourceGroup)"
                Location         = "$($row.location)"
                Tags             = $row.tags
                Details          = @($details)
                Tables           = @($tables | Where-Object { $_ })
            }
        }
        $items = @($items | Where-Object { $_ })
        if (-not $items.Count) { continue }
        # Only the labels that some resource has
        $used = [System.Collections.Generic.HashSet[string]]::new([string[]]@($items.Details.label))
        [pscustomobject]@{
            Category = $entry.Category
            Service  = $entry.Service
            Type     = $entry.Type
            Count    = $items.Count
            Fields   = @($entry.Fields.Label | Where-Object { $used.Contains($_) } | Select-Object -Unique)
            Items    = @($items | Sort-Object SubscriptionName, ResourceGroup, Name)
        }
    }
}
