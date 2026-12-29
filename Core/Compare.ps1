# Reads the data of a report generated earlier. $Path is the folder of the report, or its data.js file.
function Import-AerReportData {
    param([Parameter(Mandatory)] [string] $Path)

    $file = if (Test-Path -LiteralPath $Path -PathType Container) { Join-Path (Join-Path $Path 'assets') 'data.js' } else { $Path }
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "No report found in '$Path'. Use the folder that has index.html." }

    $text = (Get-Content -LiteralPath $file -Raw).Trim()
    if ($text -notmatch '^window\.AerData\s*=') { throw "'$file' is not the data of an Azure Estate Report." }
    $data = ($text -replace '^window\.AerData\s*=\s*', '').TrimEnd(';') | ConvertFrom-Json -Depth 100
    if ($data.metadata.PSObject.Properties['Anonymized']) {
        throw "The report in '$Path' has no real names, so it cannot be compared. Use the original report."
    }
    return $data
}

function Get-AerPathValue {
    param($Object, [string] $Path)
    foreach ($name in $Path -split '\.') {
        if ($null -eq $Object -or -not $Object.PSObject.Properties[$name]) { return $null }
        $Object = $Object.$name
    }
    return $Object
}

function Get-AerTagText {
    param($Tags)
    if ($null -eq $Tags) { return '' }
    $pairs = if ($Tags -is [System.Collections.IDictionary]) { @($Tags.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) }
             else { @($Tags.PSObject.Properties | ForEach-Object { "$($_.Name)=$($_.Value)" }) }
    return ($pairs | Sort-Object) -join ';'
}

# Compares two sets of report data. A section that failed in one of the runs is left out, because its zeros
# are not real. Only the subscriptions that are in both reports are compared resource by resource.
function Get-AerReportChanges {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $Previous,
        [Parameter(Mandatory)] $Current
    )

    $previousSubs = @{}; $currentSubs = @{}
    foreach ($s in @($Previous.inventory.SubscriptionMap)) { if ($s) { foreach ($p in $s.PSObject.Properties) { $previousSubs[$p.Name.ToLowerInvariant()] = "$($p.Value)" } } }
    $map = $Current.inventory.SubscriptionMap
    if ($map -is [System.Collections.IDictionary]) { foreach ($k in $map.Keys) { $currentSubs["$k".ToLowerInvariant()] = "$($map[$k])" } }
    elseif ($map) { foreach ($p in $map.PSObject.Properties) { $currentSubs[$p.Name.ToLowerInvariant()] = "$($p.Value)" } }

    $metrics = foreach ($m in @(
            @('Resources', 'inventory.TotalResources'),
            @('Resource groups', 'inventory.TotalResourceGroups'),
            @('Virtual machines', 'virtualMachines.TotalVMs'),
            @('Databases', 'databases.TotalServices'),
            @('General findings', 'security.TotalGaps'),
            @('Cost findings', 'cost.TotalWastedResources'),
            @('Advisor recommendations', 'advisor.TotalRecommendations'),
            @('Defender unhealthy', 'defender.Summary.Unhealthy'))) {
        # A total without all of its checks is lower for no real reason.
        $section = ($m[1] -split '\.')[0]
        if (@(@(Get-AerPathValue $Previous "$section.FailedChecks") + @(Get-AerPathValue $Current "$section.FailedChecks") | Where-Object { $_ }).Count) { continue }
        $old = Get-AerPathValue $Previous $m[1]; $new = Get-AerPathValue $Current $m[1]
        if ($null -eq $old -or $null -eq $new) { continue }
        [pscustomobject]@{ Metric = $m[0]; Previous = [int]$old; Current = [int]$new; Change = [int]$new - [int]$old }
    }
    # Two costs in different currencies cannot be compared, nor can a total without some of the subscriptions.
    $oldSpend = Get-AerPathValue $Previous 'spend'; $newSpend = Get-AerPathValue $Current 'spend'
    if ($oldSpend -and $newSpend -and $oldSpend.Currency -eq $newSpend.Currency -and -not @(@($oldSpend.FailedSubscriptions) + @($newSpend.FailedSubscriptions) | Where-Object { $_ }).Count) {
        $metrics = @($metrics) + [pscustomobject]@{
            Metric = "Cost in 30 days ($($newSpend.Currency))"; Previous = [int64]$oldSpend.Total; Current = [int64]$newSpend.Total; Change = [int64]$newSpend.Total - [int64]$oldSpend.Total
        }
    }

    $findings = foreach ($area in @(@('General', 'security'), @('Cost', 'cost'))) {
        $oldItems = Get-AerPathValue $Previous "$($area[1]).Items"; $newItems = Get-AerPathValue $Current "$($area[1]).Items"
        if ($null -eq $oldItems -or $null -eq $newItems) { continue }
        $failed = @(@(Get-AerPathValue $Previous "$($area[1]).FailedChecks") + @(Get-AerPathValue $Current "$($area[1]).FailedChecks") | Where-Object { $_ })
        $counts = [ordered]@{}
        foreach ($i in @($oldItems)) { if ($i) { $counts["$($i.Title)"] = @([int]$i.Count, 0) } }
        foreach ($i in @($newItems)) {
            if (-not $i) { continue }
            $before = if ($counts.Contains("$($i.Title)")) { $counts["$($i.Title)"][0] } else { 0 }
            $counts["$($i.Title)"] = @($before, [int]$i.Count)
        }
        foreach ($title in $counts.Keys) {
            if ($failed -contains $title) { continue }
            $old, $new = $counts[$title]
            if ($old -ne $new) { [pscustomobject]@{ Area = $area[0]; Title = $title; Previous = $old; Current = $new; Change = $new - $old } }
        }
    }

    $resources = [System.Collections.Generic.List[object]]::new()
    $oldList = Get-AerPathValue $Previous 'inventory.ResourceList'; $newList = Get-AerPathValue $Current 'inventory.ResourceList'
    if ($oldList -and $newList) {
        $sizes = @{}
        foreach ($side in 'Previous', 'Current') {
            $report = if ($side -eq 'Previous') { $Previous } else { $Current }
            foreach ($v in @(Get-AerPathValue $report 'virtualMachines.VirtualMachines')) {
                if ($v -and $v.Id) { $sizes["$side|$("$($v.Id)".ToLowerInvariant())"] = "$($v.Sku)" }
            }
        }
        $shared = { param($r) $id = "$($r.subscriptionId)".ToLowerInvariant(); $previousSubs.ContainsKey($id) -and $currentSubs.ContainsKey($id) }
        $row = { param($change, $r, $difference)
            $resources.Add([pscustomobject]@{
                Change = $change; Name = "$($r.name)"; Type = "$($r.type)"; ResourceGroup = "$($r.resourceGroup)"
                SubscriptionName = $currentSubs["$($r.subscriptionId)".ToLowerInvariant()]; Location = "$($r.location)"
                Difference = $difference; Id = "$($r.id)"
            }) }
        $old = @{}; $seen = @{}
        foreach ($r in @($oldList)) { if ($r.id -and (& $shared $r)) { $old["$($r.id)".ToLowerInvariant()] = $r } }
        foreach ($r in @($newList)) {
            if (-not $r.id -or -not (& $shared $r)) { continue }
            $id = "$($r.id)".ToLowerInvariant()
            $seen[$id] = $true
            if (-not $old.ContainsKey($id)) { & $row 'Added' $r ''; continue }
            $differences = @()
            $before = $sizes["Previous|$id"]; $after = $sizes["Current|$id"]
            if ($before -and $after -and $before -ne $after) { $differences += "Size: $before to $after" }
            if ((Get-AerTagText $old[$id].tags) -cne (Get-AerTagText $r.tags)) { $differences += 'Tags' }
            if ($differences) { & $row 'Changed' $r ($differences -join '. ') }
        }
        foreach ($id in $old.Keys) { if (-not $seen.ContainsKey($id)) { & $row 'Removed' $old[$id] '' } }
    }

    [pscustomobject]@{
        PreviousGeneratedAt  = "$($Previous.metadata.GeneratedAt)"
        AddedSubscriptions   = @($currentSubs.Keys | Where-Object { -not $previousSubs.ContainsKey($_) } | ForEach-Object { $currentSubs[$_] } | Sort-Object)
        RemovedSubscriptions = @($previousSubs.Keys | Where-Object { -not $currentSubs.ContainsKey($_) } | ForEach-Object { $previousSubs[$_] } | Sort-Object)
        Metrics              = @($metrics)
        Findings             = @($findings)
        Added                = @($resources | Where-Object Change -eq 'Added').Count
        Removed              = @($resources | Where-Object Change -eq 'Removed').Count
        Changed              = @($resources | Where-Object Change -eq 'Changed').Count
        Resources            = @($resources | Sort-Object Change, Type, Name)
    }
}

# The used capacity comes from the metrics, so the Services collector does not have it.
function Add-AerStorageCapacity {
    param([Parameter(Mandatory)] $ReportData)

    $label = 'Used capacity (GB)'
    $used = @{}
    foreach ($account in @(Get-AerPathValue $ReportData 'capacity.Storage')) { if ($account.Id) { $used["$($account.Id)".ToLowerInvariant()] = $account.UsedGB } }
    if (-not $used.Count) { return }
    foreach ($service in @(Get-AerPathValue $ReportData 'services.Services' | Where-Object Type -eq 'microsoft.storage/storageaccounts')) {
        if ($service.Fields -notcontains $label) { $service.Fields = @($service.Fields) + $label }
        foreach ($item in @($service.Items)) {
            $value = $used["$($item.Id)".ToLowerInvariant()]
            if ($null -ne $value -and @($item.Details).label -notcontains $label) { $item.Details = @($item.Details) + [pscustomobject]@{ label = $label; value = "$value" } }
        }
    }
}

# Last step before the pages are written: the comparison needs the real names, so it runs first.
function Complete-AerReportData {
    param([Parameter(Mandatory)] $ReportData, $PreviousData, $TagRules, [switch] $Anonymize)

    foreach ($name in 'spend', 'cost', 'inventory') { if (-not $ReportData.PSObject.Properties[$name]) { $ReportData | Add-Member -NotePropertyName $name -NotePropertyValue $null } }
    Add-AerSavings -ReportData $ReportData
    Add-AerStorageCapacity -ReportData $ReportData
    $tags = if ($ReportData.inventory) { Get-AerTagCompliance -Resources $ReportData.inventory.ResourceList -Rules $TagRules -SubscriptionMap $ReportData.inventory.SubscriptionMap } else { $null }
    $ReportData | Add-Member -NotePropertyName tagCompliance -NotePropertyValue $tags -Force
    $ReportData | Add-Member -NotePropertyName score -NotePropertyValue (Get-AerScore -ReportData $ReportData -PreviousData $PreviousData) -Force
    $ReportData | Add-Member -NotePropertyName remediation -NotePropertyValue @(Get-AerRemediationList) -Force

    $changes = if ($PreviousData) { Get-AerReportChanges -Previous $PreviousData -Current $ReportData } else { $null }
    $ReportData | Add-Member -NotePropertyName changes -NotePropertyValue $changes -Force
    if ($Anonymize) { $ReportData = ConvertTo-AerAnonymousReport -ReportData $ReportData }
    foreach ($item in @(Get-AerPathValue $ReportData 'policy.Remediation.Items')) {
        if ($item) { $item | Add-Member -NotePropertyName Command -NotePropertyValue (Get-AerPolicyFixCommand $item) -Force }
    }
    return $ReportData
}
