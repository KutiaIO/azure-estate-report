function Get-AerLoadBalancers {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string[]] $SubscriptionIds,
        [Parameter(Mandatory)]            $SubscriptionMap
    )

    $subLookup = @{}
    if ($SubscriptionMap -is [hashtable]) { $subLookup = $SubscriptionMap }
    elseif ($SubscriptionMap) { $SubscriptionMap.PSObject.Properties | ForEach-Object { $subLookup[$_.Name] = $_.Value } }

    function Resolve-SubName($sid) { if ($sid) { $subLookup[$sid.ToLowerInvariant()] ?? $sid } else { '' } }
    function Leaf($id) { if ($id) { ($id -split '/')[-1] } else { '' } }
    function ById($arr) { $m = @{}; foreach ($x in @($arr)) { if ($x.id) { $m[$x.id.ToLowerInvariant()] = $x } }; $m }
    function Get-ByRef($map, $ref) { if ($ref -and $ref.id) { $map[$ref.id.ToLowerInvariant()] } else { $null } }
    $arg = { param($q) try { Invoke-AerArgQuery -SubscriptionIds $SubscriptionIds -Query $q } catch { Write-Warning "[LoadBalancers] $($_.Exception.Message)"; @() } }
    function RestGet($path) {
        $out = [System.Collections.Generic.List[object]]::new()
        try {
            while (-not [string]::IsNullOrWhiteSpace($path)) {
                $resp = Invoke-AzRestMethod -Method GET -Path $path -ErrorAction Stop
                if ($resp.StatusCode -ne 200) { Write-Warning "[LoadBalancers.rest] Azure answered with status $($resp.StatusCode)."; break }
                $b = $resp.Content | ConvertFrom-Json
                foreach ($v in @($b.value)) { $out.Add($v) }
                $path = if ($b.nextLink) { ([uri]$b.nextLink).PathAndQuery } else { $null }
            }
        } catch { Write-Warning "[LoadBalancers.rest] $($_.Exception.Message)" }
        @($out)
    }

    $balancers = [System.Collections.Generic.List[object]]::new()
    function Add-Lb($type, $r, $sku, $endpoints, $frontends) {
        $balancers.Add([pscustomobject]@{
            Type = $type; Name = $r.name; Id = $r.id
            SubscriptionId = $r.subscriptionId; SubscriptionName = (Resolve-SubName $r.subscriptionId)
            ResourceGroup = $r.resourceGroup; Location = $r.location; Sku = $sku; Tags = $r.tags
            Endpoints = @($endpoints); Frontends = @($frontends | Where-Object { $_ })
        })
    }

    # Names and addresses for the frontends and the machines of the backend pools
    $publicIps = @{}; $machines = @{}; $nicIps = @{}
    foreach ($p in (& $arg "resources | where type =~ 'microsoft.network/publicipaddresses' | project id, address = tostring(properties.ipAddress)")) { if ($p.id) { $publicIps[$p.id.ToLowerInvariant()] = "$($p.address)" } }
    foreach ($n in (& $arg "resources | where type =~ 'microsoft.network/networkinterfaces' | mv-expand ip = properties.ipConfigurations | where isnotnull(ip.properties.loadBalancerBackendAddressPools) or isnotnull(ip.properties.applicationGatewayBackendAddressPools) | project id = tostring(ip.id), vm = tostring(properties.virtualMachine.id), address = tostring(ip.properties.privateIPAddress)")) {
        if ($n.id) { $machines[$n.id.ToLowerInvariant()] = "$($n.vm)"; $nicIps[$n.id.ToLowerInvariant()] = "$($n.address)" }
    }
    function New-Frontend($config) {
        $publicId = "$($config.properties.publicIPAddress.id)"
        $address = if ($publicId) { $publicIps[$publicId.ToLowerInvariant()] } else { "$($config.properties.privateIPAddress)" }
        [pscustomobject]@{ Name = "$($config.name)"; Address = "$address"; Public = [bool]$publicId; PublicIpId = $publicId; SubnetId = "$($config.properties.subnet.id)" }
    }
    # The machines of a pool. A scale set shows once, and not one time for each instance.
    function Get-Targets($pool) {
        $seen = @{}
        foreach ($c in @($pool.properties.backendIPConfigurations | Where-Object { $_.id })) {
            $id = if ($c.id -match '^(.*/virtualMachineScaleSets/[^/]+)/') { $Matches[1] } else { $machines[$c.id.ToLowerInvariant()] }
            if (-not $id) { $id = $c.id -replace '/ipConfigurations/.*$', '' }
            if ($seen[$id]) { continue }
            $seen[$id] = $true
            [pscustomobject]@{ Name = (Leaf $id); Id = $id; Address = "$($nicIps[$c.id.ToLowerInvariant()])" }
        }
    }

    # ── Azure Load Balancer (ALB) ────────────────────────────────────────────
    foreach ($r in (& $arg "resources | where type =~ 'microsoft.network/loadbalancers' | project id, name, subscriptionId, resourceGroup, location, sku = tostring(sku.name), rules = properties.loadBalancingRules, pools = properties.backendAddressPools, probes = properties.probes, frontends = properties.frontendIPConfigurations, tags")) {
        $poolMap = ById $r.pools; $probeMap = ById $r.probes
        $eps = foreach ($rule in @($r.rules)) {
            if (-not $rule) { continue }
            $pool = Get-ByRef $poolMap $rule.properties.backendAddressPool
            $servers = @(); $targets = @()
            if ($pool) {
                $targets = @(Get-Targets $pool)
                if ($targets.Count) { $servers = @($targets.Name) }
                else { foreach ($a in @($pool.properties.loadBalancerBackendAddresses)) { if ($a.properties.ipAddress) { $servers += $a.properties.ipAddress } } }
            }
            $probe = Get-ByRef $probeMap $rule.properties.probe
            [pscustomobject]@{
                Name = $rule.name; Group = (Leaf $rule.properties.backendAddressPool.id)
                Protocol = "$($rule.properties.protocol)"
                FrontendPort = "$($rule.properties.frontendPort)"; BackendPort = "$($rule.properties.backendPort)"
                Health = if ($probe) { "$($probe.properties.protocol):$($probe.properties.port) probe" } else { '' }
                Servers = @(@($servers) | Select-Object -First 12)
                ServerCount = @($servers).Count; Targets = @($targets | Select-Object -First 12); Frontend = (Leaf $rule.properties.frontendIPConfiguration.id)
            }
        }
        Add-Lb 'Azure Load Balancer' $r $r.sku @($eps) @($r.frontends | Where-Object { $_ } | ForEach-Object { New-Frontend $_ })
    }

    # ── Application Gateway (AGW) ─────────────────────────────────────────────
    foreach ($r in (& $arg "resources | where type =~ 'microsoft.network/applicationgateways' | project id, name, subscriptionId, resourceGroup, location, sku = tostring(sku.name), listeners = properties.httpListeners, fports = properties.frontendPorts, pools = properties.backendAddressPools, settings = properties.backendHttpSettingsCollection, rules = properties.requestRoutingRules, probes = properties.probes, frontends = properties.frontendIPConfigurations, pathMaps = properties.urlPathMaps, tags")) {
        $lMap = ById $r.listeners; $fpMap = ById $r.fports; $poolMap = ById $r.pools; $setMap = ById $r.settings; $pathMap = ById $r.pathMaps
        # A rule based on the path has one pool for each path.
        $routes = foreach ($rule in @($r.rules)) {
            if (-not $rule) { continue }
            $map = Get-ByRef $pathMap $rule.properties.urlPathMap
            if (-not $map) { $rule; continue }
            [pscustomobject]@{ name = $rule.name; properties = [pscustomobject]@{ httpListener = $rule.properties.httpListener; backendAddressPool = $map.properties.defaultBackendAddressPool; backendHttpSettings = $map.properties.defaultBackendHttpSettings } }
            foreach ($path in @($map.properties.pathRules | Where-Object { $_ })) {
                [pscustomobject]@{ name = "$($rule.name) $(@($path.properties.paths) -join ' ')"; properties = [pscustomobject]@{ httpListener = $rule.properties.httpListener; backendAddressPool = $path.properties.backendAddressPool; backendHttpSettings = $path.properties.backendHttpSettings } }
            }
        }
        $eps = foreach ($rule in @($routes)) {
            if (-not $rule) { continue }
            $listener = Get-ByRef $lMap $rule.properties.httpListener
            $fport = if ($listener) { Get-ByRef $fpMap $listener.properties.frontendPort } else { $null }
            $pool = Get-ByRef $poolMap $rule.properties.backendAddressPool
            $set = Get-ByRef $setMap $rule.properties.backendHttpSettings
            $servers = @(); $targets = @()
            if ($pool) {
                foreach ($a in @($pool.properties.backendAddresses)) { $servers += ($a.fqdn ?? $a.ipAddress) }
                $targets = @(Get-Targets $pool); if ($targets.Count) { $servers += @($targets.Name) }
            }
            $proto = if ($listener) { "$($listener.properties.protocol)" } else { '' }
            $lhost = if ($listener -and $listener.properties.hostName) { $listener.properties.hostName } else { '' }
            [pscustomobject]@{
                Name = $rule.name; Group = (Leaf $rule.properties.backendAddressPool.id) + $(if ($lhost) { " · $lhost" } else { '' })
                Protocol = $proto
                FrontendPort = if ($fport) { "$($fport.properties.port)" } else { '' }
                BackendPort = if ($set) { "$($set.properties.port)" } else { '' }
                Health = if ($set -and $set.properties.probe) { 'custom probe' } else { 'default probe' }
                Servers = @(@($servers | Where-Object { $_ }) | Select-Object -First 12)
                ServerCount = @($servers | Where-Object { $_ }).Count; Targets = @($targets | Select-Object -First 12); Frontend = (Leaf $listener.properties.frontendIPConfiguration.id)
            }
        }
        Add-Lb 'Application Gateway' $r $r.sku @($eps) @($r.frontends | Where-Object { $_ } | ForEach-Object { New-Frontend $_ })
    }

    # ── Azure Front Door (classic) ───────────────────────────────────────────
    foreach ($r in (& $arg "resources | where type =~ 'microsoft.network/frontdoors' | project id, name, subscriptionId, resourceGroup, location, backendPools = properties.backendPools, frontends = properties.frontendEndpoints, tags")) {
        $eps = foreach ($pool in @($r.backendPools)) {
            if (-not $pool) { continue }
            $servers = foreach ($b in @($pool.properties.backends | Where-Object { $_ })) { "$($b.address):$($b.httpsPort)" }
            [pscustomobject]@{
                Name = $pool.name; Group = $pool.name; Protocol = 'HTTP/HTTPS'
                FrontendPort = '80/443'; BackendPort = ''
                Health = ''
                Servers = @(@($servers) | Select-Object -First 12)
            }
        }
        Add-Lb 'Azure Front Door (classic)' $r 'Classic' @($eps) @($r.frontends | Where-Object { $_ } | ForEach-Object { [pscustomobject]@{ Name = "$($_.name)"; Address = "$($_.properties.hostName)"; Public = $true } })
    }

    # ── Azure Front Door (Standard/Premium) — origins via REST ───────────────
    foreach ($p in (& $arg "resources | where type =~ 'microsoft.cdn/profiles' and sku.name in~ ('Standard_AzureFrontDoor','Premium_AzureFrontDoor') | project id, name, subscriptionId, resourceGroup, location, sku = tostring(sku.name), tags")) {
        $base = "/subscriptions/$($p.subscriptionId)/resourceGroups/$($p.resourceGroup)/providers/Microsoft.Cdn/profiles/$($p.name)"
        $eps = foreach ($og in (RestGet "$base/originGroups?api-version=2023-05-01")) {
            $servers = foreach ($o in (RestGet "$base/originGroups/$($og.name)/origins?api-version=2023-05-01")) { "$($o.properties.hostName):$($o.properties.httpsPort)" }
            $hp = $og.properties.healthProbeSettings
            [pscustomobject]@{
                Name = $og.name; Group = $og.name; Protocol = 'HTTP/HTTPS'
                FrontendPort = '80/443'; BackendPort = ''
                Health = if ($hp) { "$($hp.probeProtocol) $($hp.probePath)" } else { '' }
                Servers = @(@($servers) | Select-Object -First 12)
            }
        }
        $entries = foreach ($e in (RestGet "$base/afdEndpoints?api-version=2023-05-01")) { [pscustomobject]@{ Name = "$($e.name)"; Address = "$($e.properties.hostName)"; Public = $true } }
        Add-Lb 'Azure Front Door (Std/Premium)' $p $p.sku @($eps) @($entries)
    }

    # ── Traffic Manager (ATM) ────────────────────────────────────────────────
    foreach ($r in (& $arg "resources | where type =~ 'microsoft.network/trafficmanagerprofiles' | project id, name, subscriptionId, resourceGroup, location, method = tostring(properties.trafficRoutingMethod), fqdn = tostring(properties.dnsConfig.fqdn), monitor = properties.monitorConfig, endpoints = properties.endpoints, tags")) {
        $mport = "$($r.monitor.port)"; $mproto = "$($r.monitor.protocol)"
        $eps = foreach ($ep in @($r.endpoints)) {
            [pscustomobject]@{
                Name = $ep.name; Group = "$($r.method) routing"; Protocol = $mproto
                FrontendPort = ''; BackendPort = $mport
                Health = "$($ep.properties.endpointMonitorStatus)"
                Servers = @("$($ep.properties.target)")
                Targets = @(if ($ep.properties.targetResourceId) { [pscustomobject]@{ Name = (Leaf $ep.properties.targetResourceId); Id = "$($ep.properties.targetResourceId)"; Address = "$($ep.properties.target)" } })
            }
        }
        Add-Lb 'Traffic Manager' $r "$($r.method)" @($eps) @([pscustomobject]@{ Name = $r.name; Address = "$($r.fqdn)"; Public = $true })
    }

    $all = @($balancers)
    $cnt = { param($t) @($all | Where-Object { $_.Type -eq $t }).Count }
    return [pscustomobject]@{
        Total  = $all.Count
        Counts = [pscustomobject]@{
            LoadBalancer   = (& $cnt 'Azure Load Balancer')
            AppGateway     = (& $cnt 'Application Gateway')
            FrontDoor      = (& $cnt 'Azure Front Door (classic)') + (& $cnt 'Azure Front Door (Std/Premium)')
            TrafficManager = (& $cnt 'Traffic Manager')
        }
        Balancers = $all
    }
}
