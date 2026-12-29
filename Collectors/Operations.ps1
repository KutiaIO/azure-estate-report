# Service Health, support, backup, quotas, reservations and the size of the storage accounts.
# Each part can fail on its own: the others stay, and the page names the one that is not there.
function Get-AerOperations {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string[]] $SubscriptionIds,
        [Parameter(Mandatory)]            $SubscriptionMap
    )

    $failed = @{ health = [System.Collections.Generic.List[string]]::new(); backup = [System.Collections.Generic.List[string]]::new(); capacity = [System.Collections.Generic.List[string]]::new() }
    function Get-SubName([string] $Id) { if ($Id) { $SubscriptionMap[$Id.ToLowerInvariant()] ?? $Id } else { '' } }
    function Get-Leaf([string] $Id) { if ($Id) { ($Id.TrimEnd('/') -split '/')[-1] } else { '' } }
    function Format-Day($Value) {
        if ($Value -is [datetime]) { return $Value.ToUniversalTime().ToString('yyyy-MM-dd HH:mm') }
        $date = [datetime]::MinValue
        if ([datetime]::TryParse("$Value", [cultureinfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::AdjustToUniversal, [ref] $date)) { $date.ToString('yyyy-MM-dd HH:mm') } else { '' }
    }
    function Get-Part([string] $Group, [string] $Name, [string] $Query) {
        try {
            $rows = @(Invoke-AerArgQuery -SubscriptionIds $SubscriptionIds -Query $Query | Where-Object { $_ })
            # A subscription that is a list means one object with the columns, in place of one object per row.
            if ($rows.Count -eq 1 -and $rows[0].subscriptionId -is [array]) { $rows = @(Expand-AerRows $rows) }
            return , $rows
        }
        catch { Write-Warning "[Operations:$Name] $($_.Exception.Message)"; $failed[$Group].Add($Name); return $null }
    }
    # Runs one request for each key of the map, and gives the answers that have content.
    function Get-Batch([string] $Name, $Urls, [string] $Group = 'capacity') {
        $requests = [System.Collections.Generic.List[object]]::new()
        foreach ($key in $Urls.Keys) { $requests.Add([ordered]@{ httpMethod = 'GET'; name = "$key"; url = $Urls[$key] }) }
        if (-not $requests.Count) { return @{} }
        $answers = Invoke-AerArmBatch -Requests $requests
        $good = @{}; $bad = 0
        foreach ($request in $requests) {
            $answer = $answers[$request.name]
            $status = [int]($answer.httpStatusCode ?? 0)
            if ($status -eq 200) { $good[$request.name] = $answer.content }
            elseif ($status -notin 204, 404) { $bad++ }
        }
        if ($bad -and $Name) { $failed[$Group].Add($Name); Write-Warning "[Operations:$Name] $bad of $($requests.Count) requests failed." }
        return $good
    }

    # ── Service Health ───────────────────────────────────────────────────────
    $events = Get-Part 'health' 'Service Health' @'
servicehealthresources
| where type =~ 'microsoft.resourcehealth/events'
| extend start = coalesce(todatetime(tolong(properties.ImpactStartTime)), todatetime(properties.ImpactStartTime)), finish = coalesce(todatetime(tolong(properties.ImpactMitigationTime)), todatetime(properties.ImpactMitigationTime))
| extend status = tostring(properties.Status)
| where status =~ 'Active' or start > ago(90d)
| project id, subscriptionId, trackingId = tostring(properties.TrackingId), eventType = tostring(properties.EventType), subType = tostring(properties.EventSubType), status, title = tostring(properties.Title), summary = tostring(properties.Summary), start, finish, impact = properties.Impact
'@
    $eventList = foreach ($group in @($events | Group-Object trackingId)) {
        if (-not $group.Name) { continue }
        $e = $group.Group[0]
        $impact = @($group.Group | ForEach-Object { $_.impact } | Where-Object { $_ })
        [pscustomobject]@{
            Type = $(if ($e.subType -eq 'Retirement') { 'Retirement' } else { $e.eventType }); Status = $e.status; Title = $e.title; TrackingId = $group.Name; Summary = $e.summary
            Started = Format-Day $e.start; Ended = Format-Day $e.finish
            AzureServices = @($impact.ImpactedService | Where-Object { $_ } | Select-Object -Unique)
            Regions = @($impact | ForEach-Object { $_.ImpactedRegions } | ForEach-Object { $_.ImpactedRegion ?? $_.RegionName } | Where-Object { $_ } | Select-Object -Unique)
            Subscriptions = @($group.Group | ForEach-Object { Get-SubName $_.subscriptionId } | Select-Object -Unique)
        }
    }

    $retirements = Get-Part 'health' 'Retirements' @'
advisorresources
| where type =~ 'microsoft.advisor/recommendations'
| where properties.extendedProperties.recommendationSubCategory == 'ServiceUpgradeAndRetirement'
| where isempty(properties.tracked) or properties.tracked == false
| project id, subscriptionId, resourceGroup, resourceId = tostring(properties.resourceMetadata.resourceId), resource = tostring(properties.impactedValue), resourceType = tolower(tostring(properties.impactedField)), impact = tostring(properties.impact), problem = tostring(properties.shortDescription.problem), solution = tostring(properties.shortDescription.solution), feature = tostring(properties.extendedProperties.retirementFeatureName), retirementDate = tostring(properties.extendedProperties.retirementDate), link = tostring(properties.learnMoreLink)
'@
    $retirementList = foreach ($r in @($retirements | Where-Object { $_ })) {
        [pscustomobject]@{
            Problem = $r.problem; Solution = $r.solution; Service = $r.feature; Impact = $r.impact; RetiresOn = (Format-Day $r.retirementDate) -replace ' .*$', ''
            Resource = $r.resource; ResourceType = $r.resourceType; ResourceId = $r.resourceId; ResourceGroup = $r.resourceGroup; SubscriptionName = Get-SubName $r.subscriptionId; HelpUrl = $r.link
        }
    }

    # The support service itself answers better than Resource Graph, which can refuse the table with a bad request.
    # It keeps the requests for 18 months, and fails when asked for older ones.
    $since = [datetime]::UtcNow.AddMonths(-12).ToString('yyyy-MM-ddTHH:mm:ssZ')
    $urls = [ordered]@{}
    foreach ($sub in $SubscriptionIds) { $urls[$sub] = "/subscriptions/$sub/providers/Microsoft.Support/supportTickets?api-version=2024-04-01&`$top=100&`$filter=createdDate%20ge%20$since" }
    $ticketList = for ($page = 0; $page -lt 10 -and $urls.Count; $page++) {
        $answers = Get-Batch 'Support requests' $urls 'health'
        $urls = [ordered]@{}
        foreach ($sub in $answers.Keys) {
            foreach ($t in @($answers[$sub].value)) {
                if (-not $t) { continue }
                $p = $t.properties
                [pscustomobject]@{ Ticket = "$($p.supportTicketId)"; Title = "$($p.title)"; Service = "$($p.serviceDisplayName)"; Severity = "$($p.severity)"; Status = "$($p.status)"; SupportPlan = "$($p.supportPlanType)"; CreatedOn = Format-Day $p.createdDate; LastChange = Format-Day $p.modifiedDate; SubscriptionName = Get-SubName $sub }
            }
            if ($answers[$sub].nextLink) { $urls[$sub] = ([uri]$answers[$sub].nextLink).PathAndQuery }
        }
    }

    # ── Backup ───────────────────────────────────────────────────────────────
    $protected = Get-Part 'backup' 'Backup items' @'
recoveryservicesresources
| where type in~ ('microsoft.recoveryservices/vaults/backupfabrics/protectioncontainers/protecteditems', 'microsoft.dataprotection/backupvaults/backupinstances')
| project id, name, type = tolower(type), subscriptionId, friendly = tostring(coalesce(properties.friendlyName, properties.dataSourceInfo.resourceName)), source = tostring(coalesce(properties.sourceResourceId, properties.virtualMachineId, properties.dataSourceInfo.resourceID)), workload = tostring(coalesce(properties.workloadType, properties.dataSourceInfo.datasourceType)), policy = tostring(coalesce(properties.policyId, properties.policyInfo.policyId)), health = tostring(properties.healthStatus), state = tostring(coalesce(properties.protectionState, properties.currentProtectionState)), lastStatus = tostring(properties.lastBackupStatus), lastBackup = tostring(properties.lastBackupTime), lastPoint = tostring(properties.lastRecoveryPoint)
'@
    $machines = Get-Part 'backup' 'Virtual machines' "resources | where type =~ 'microsoft.compute/virtualmachines' | project id, name, subscriptionId, resourceGroup, location"
    $items = foreach ($b in @($protected | Where-Object { $_ })) {
        [pscustomobject]@{
            Name = $(if ($b.friendly) { $b.friendly } else { $b.name }); Id = $b.id; SourceId = $b.source; Workload = $b.workload
            Vault = $(if ($b.id -match '/(?:vaults|backupVaults)/([^/]+)/') { $Matches[1] } else { '' }); BackupPolicy = Get-Leaf $b.policy
            Health = $b.health; State = $b.state; LastStatus = $b.lastStatus; LastBackup = Format-Day $b.lastBackup; LastPoint = Format-Day $b.lastPoint
            ResourceGroup = $(if ($b.id -match '/resourceGroups/([^/]+)/') { $Matches[1] } else { '' }); SubscriptionName = Get-SubName $b.subscriptionId
        }
    }
    $unprotected = $null
    if ($null -ne $protected -and $null -ne $machines) {
        $covered = [System.Collections.Generic.HashSet[string]]::new([string[]]@($protected | ForEach-Object { "$($_.source)" }), [StringComparer]::OrdinalIgnoreCase)
        $unprotected = @($machines | Where-Object { -not $covered.Contains("$($_.id)") } | ForEach-Object {
            [pscustomobject]@{ Name = $_.name; Id = $_.id; ResourceGroup = $_.resourceGroup; Location = $_.location; SubscriptionName = Get-SubName $_.subscriptionId }
        } | Sort-Object SubscriptionName, Name)
    }

    # ── Quotas, in the regions that have virtual machines ────────────────────
    $regions = Get-Part 'capacity' 'Quotas' "resources | where type in~ ('microsoft.compute/virtualmachines', 'microsoft.compute/virtualmachinescalesets') | summarize total = count() by subscriptionId, location"
    $urls = [ordered]@{}
    foreach ($r in @($regions | Where-Object { $_ })) { $urls["$($r.subscriptionId)|$($r.location)"] = "/subscriptions/$($r.subscriptionId)/providers/Microsoft.Compute/locations/$($r.location)/usages?api-version=2024-07-01" }
    $answers = Get-Batch 'Quotas' $urls
    $quotas = foreach ($key in $answers.Keys) {
        $sub, $location = $key -split '\|'
        foreach ($q in @($answers[$key].value)) {
            if (-not $q -or [double]$q.currentValue -le 0 -or [double]$q.limit -le 0) { continue }
            [pscustomobject]@{ Quota = "$($q.name.localizedValue)"; Used = [long]$q.currentValue; Limit = [long]$q.limit; Percent = [math]::Round(100 * [double]$q.currentValue / [double]$q.limit, 1); Location = $location; SubscriptionName = Get-SubName $sub }
        }
    }

    # ── Reservations ─────────────────────────────────────────────────────────
    $urls = [ordered]@{}
    foreach ($sub in $SubscriptionIds) { $urls[$sub] = "/subscriptions/$sub/providers/Microsoft.Consumption/reservationRecommendations?api-version=2023-05-01" }
    $answers = Get-Batch 'Reservations' $urls
    $reservations = foreach ($sub in $answers.Keys) {
        foreach ($r in @($answers[$sub].value)) {
            if (-not $r) { continue }
            $p = $r.properties
            # The amounts are plain numbers in one kind of agreement, and have a currency in the other.
            $amount = { param($v) if ($null -ne $v.value) { [double]$v.value } elseif ($null -ne $v) { [double]$v } else { $null } }
            [pscustomobject]@{
                Sku = "$($r.sku)"; ResourceType = "$($p.resourceType)"; Location = "$($r.location)"; Term = "$($p.term)"; Quantity = [double]($p.recommendedQuantity ?? 0); LookBack = "$($p.lookBackPeriod)"
                CostNow = & $amount $p.costWithNoReservedInstances; CostReserved = & $amount $p.totalCostWithReservedInstances; Savings = & $amount $p.netSavings
                Currency = "$($p.netSavings.currency)"; SubscriptionName = Get-SubName $sub
            }
        }
    }

    # ── Size of the storage accounts ─────────────────────────────────────────
    $accounts = Get-Part 'capacity' 'Storage capacity' "resources | where type =~ 'microsoft.storage/storageaccounts' | project id, name, subscriptionId, location, resourceGroup"
    $sizes = @{}
    $now = [datetime]::UtcNow
    $span = "$($now.AddHours(-6).ToString('yyyy-MM-ddTHH:mm:ssZ'))/$($now.ToString('yyyy-MM-ddTHH:mm:ssZ'))"
    $last = { param($series) @($series.data | Where-Object { $null -ne $_.average })[-1].average }
    if ($accounts) {
        $urls = [ordered]@{}
        foreach ($group in ($accounts | Group-Object subscriptionId, location)) {
            $a = $group.Group[0]
            $urls["$($a.subscriptionId)|$($a.location)"] = "/subscriptions/$($a.subscriptionId)/providers/Microsoft.Insights/metrics?api-version=2023-10-01&region=$($a.location)&metricnames=UsedCapacity&metricnamespace=microsoft.storage/storageaccounts&aggregation=average&interval=PT1H&top=1000&timespan=$span&`$filter=Microsoft.ResourceId%20eq%20%27*%27"
        }
        $answers = Get-Batch '' $urls
        foreach ($key in $answers.Keys) {
            foreach ($series in @($answers[$key].value.timeseries | Where-Object { $_ })) {
                $id = "$(($series.metadatavalues | Where-Object { $_.name.value -eq 'Microsoft.ResourceId' }).value)"
                $value = & $last $series
                if ($id -and $null -ne $value) { $sizes[$id.ToLowerInvariant()] = [double]$value }
            }
        }
        # One by one, for the accounts that the call for the region did not give
        $urls = [ordered]@{}
        foreach ($a in @($accounts | Where-Object { -not $sizes.ContainsKey("$($_.id)".ToLowerInvariant()) } | Select-Object -First 300)) {
            $urls["$($a.id)".ToLowerInvariant()] = "$($a.id)/providers/Microsoft.Insights/metrics?api-version=2023-10-01&metricnames=UsedCapacity&aggregation=average&interval=PT1H&timespan=$span"
        }
        $answers = Get-Batch 'Storage capacity' $urls
        foreach ($key in $answers.Keys) {
            $value = & $last (@($answers[$key].value.timeseries | Where-Object { $_ })[0])
            if ($null -ne $value) { $sizes[$key] = [double]$value }
        }
    }
    $storage = foreach ($a in @($accounts | Where-Object { $_ })) {
        $size = $sizes["$($a.id)".ToLowerInvariant()]
        if ($null -eq $size) { continue }
        [pscustomobject]@{ Name = $a.name; Id = $a.id; UsedGB = [math]::Round($size / 1GB, 2); Location = $a.location; ResourceGroup = $a.resourceGroup; SubscriptionName = Get-SubName $a.subscriptionId }
    }

    [pscustomobject]@{
        ServiceHealth = [pscustomobject]@{
            FailedChecks = @($failed.health | Select-Object -Unique)
            Events       = @($eventList | Where-Object { $_ } | Sort-Object @{ e = { $_.Status -ne 'Active' } }, @{ e = 'Started'; Descending = $true })
            Retirements  = @($retirementList | Where-Object { $_ } | Sort-Object @{ e = { if ($_.RetiresOn) { $_.RetiresOn } else { '9999' } } }, Problem)
            Tickets      = @($ticketList | Where-Object { $_ } | Sort-Object CreatedOn -Descending)
        }
        Backup = [pscustomobject]@{
            FailedChecks = @($failed.backup | Select-Object -Unique)
            Items = @($items | Where-Object { $_ } | Sort-Object SubscriptionName, Name); Unprotected = $unprotected; TotalVMs = @($machines | Where-Object { $_ }).Count
        }
        Capacity = [pscustomobject]@{
            FailedChecks = @($failed.capacity | Select-Object -Unique)
            Quotas = @($quotas | Where-Object { $_ } | Sort-Object Percent -Descending); Storage = @($storage | Where-Object { $_ } | Sort-Object UsedGB -Descending)
            Reservations = @($reservations | Where-Object { $_ } | Sort-Object Savings -Descending)
        }
    }
}
