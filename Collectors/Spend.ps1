# The number of seconds that Cost Management asks the caller to wait, from the headers of a 429 answer.
function Get-AerRetryAfter {
    param($Response, [int] $Default = 15)
    $wait = 0
    foreach ($header in @($Response.Headers)) {
        if ($null -eq $header) { continue }
        foreach ($pair in $header) {
            if ("$($pair.Key)" -notmatch 'retry-after$') { continue }
            $seconds = 0
            if ([int]::TryParse("$(@($pair.Value)[0])", [ref]$seconds) -and $seconds -gt $wait) { $wait = $seconds }
        }
    }
    if ($wait -le 0) { $wait = $Default }
    return [math]::Min($wait, 60)
}

# Asks Cost Management for the cost of one subscription, by resource and service.
function Get-AerSubscriptionCost {
    param(
        [Parameter(Mandatory)] [string]   $SubscriptionId,
        [Parameter(Mandatory)] [datetime] $From,
        [Parameter(Mandatory)] [datetime] $To,
        # No more waiting for Cost Management after this time
        [datetime] $WaitUntil = [datetime]::MaxValue
    )

    # CostUSD is not available for every type of agreement, so the second try asks for the billed cost only.
    $attempts = @(
        @{ cost = @{ name = 'Cost'; function = 'Sum' }; usd = @{ name = 'CostUSD'; function = 'Sum' } },
        @{ cost = @{ name = 'Cost'; function = 'Sum' } },
        @{ cost = @{ name = 'PreTaxCost'; function = 'Sum' } }
    )
    foreach ($aggregation in $attempts) {
        $body = @{
            type       = 'ActualCost'
            timeframe  = 'Custom'
            timePeriod = @{ from = $From.ToString('yyyy-MM-ddT00:00:00Z'); to = $To.ToString('yyyy-MM-ddT23:59:59Z') }
            dataset    = @{
                granularity = 'None'
                aggregation = $aggregation
                grouping    = @(@{ type = 'Dimension'; name = 'ResourceId' }, @{ type = 'Dimension'; name = 'ServiceName' })
            }
        } | ConvertTo-Json -Depth 6

        $path = "/subscriptions/$SubscriptionId/providers/Microsoft.CostManagement/query?api-version=2023-11-01"
        $rows = [System.Collections.Generic.List[object]]::new()
        $tries = 0
        $status = 0
        $message = ''
        while ($path) {
            $response = Invoke-AzRestMethod -Method POST -Path $path -Payload $body -ErrorAction Stop
            $status = [int]$response.StatusCode
            if ($status -eq 429 -and $tries -lt 5 -and [datetime]::UtcNow -lt $WaitUntil) {
                $tries++
                Start-Sleep -Seconds (Get-AerRetryAfter $response)
                continue
            }
            if ($status -eq 204) { break }
            if ($status -ne 200) {
                $message = try { "$(($response.Content | ConvertFrom-Json).error.message)" } catch { '' }
                break
            }
            $answer = ($response.Content | ConvertFrom-Json).properties
            $names  = @($answer.columns | ForEach-Object { "$($_.name)" })
            $index  = @{}
            for ($i = 0; $i -lt $names.Count; $i++) { $index[$names[$i]] = $i }
            # The column has the name of the aggregation or of the cost, depending on the agreement.
            $costAt = @('cost', 'PreTaxCost' | Where-Object { $index.ContainsKey($_) })[0]
            $usdAt  = @('usd', 'CostUSD' | Where-Object { $index.ContainsKey($_) })[0]
            if ($null -eq $costAt) { throw "Cost Management answered without a cost column ($($names -join ', '))." }
            foreach ($row in @($answer.rows)) {
                if ($null -eq $row) { continue }
                $rows.Add([pscustomobject]@{
                    ResourceId = "$($row[$index['ResourceId']])"
                    Service    = "$($row[$index['ServiceName']])"
                    Cost       = [double]($row[$index[$costAt]] ?? 0)
                    Usd        = if ($usdAt) { [double]($row[$index[$usdAt]] ?? 0) } else { $null }
                    Currency   = if ($index.ContainsKey('Currency')) { "$($row[$index['Currency']])" } else { '' }
                })
            }
            $path = if ($answer.nextLink) { ([uri]$answer.nextLink).PathAndQuery } else { $null }
        }
        if ($status -in 200, 204) { return [pscustomobject]@{ Rows = @($rows); Error = '' } }
        if ($status -ne 400) { break }
    }
    $reason = switch ($status) {
        { $_ -in 401, 403 } { 'No permission to read the cost (Cost Management Reader)'; break }
        429                 { 'Too many requests to Cost Management'; break }
        default             { "Cost Management answered with status $status" }
    }
    if ($message) { Write-Warning "[Spend:$SubscriptionId] $message" }
    return [pscustomobject]@{ Rows = @(); Error = $reason }
}

# What Azure billed in the last 30 full days, by subscription, service and resource.
function Get-AerSpend {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string[]] $SubscriptionIds,
        $SubscriptionMap,
        [ValidateSet('Billing', 'USD')] [string] $Currency = 'Billing',
        [datetime] $Today = [datetime]::UtcNow,
        [int] $MaxWaitMinutes = 10
    )

    $names = @{}
    if ($SubscriptionMap -is [System.Collections.IDictionary]) { foreach ($k in $SubscriptionMap.Keys) { $names["$k".ToLowerInvariant()] = "$($SubscriptionMap[$k])" } }
    elseif ($SubscriptionMap) { foreach ($p in $SubscriptionMap.PSObject.Properties) { $names[$p.Name.ToLowerInvariant()] = "$($p.Value)" } }

    $to   = $Today.Date.AddDays(-1)
    $from = $to.AddDays(-29)
    $bySub  = [ordered]@{}
    $failed = [System.Collections.Generic.List[object]]::new()
    # Cost Management limits the calls. With many subscriptions the waits add up, so they have a limit for all of them.
    $waitUntil = [datetime]::UtcNow.AddMinutes($MaxWaitMinutes)
    foreach ($sub in $SubscriptionIds) {
        $name = $names[$sub.ToLowerInvariant()] ?? $sub
        try {
            $result = Get-AerSubscriptionCost -SubscriptionId $sub -From $from -To $to -WaitUntil $waitUntil
            if ($result.Error) { $failed.Add([pscustomobject]@{ SubscriptionName = $name; Message = $result.Error }) }
            else { $bySub[$sub] = $result.Rows }
        } catch {
            $failed.Add([pscustomobject]@{ SubscriptionName = $name; Message = $_.Exception.Message })
        }
    }
    if ($bySub.Count -eq 0) { throw "The cost could not be read. $(@($failed)[0].Message)" }

    # One currency for the whole report: the billing one, or dollars when the subscriptions are billed in more than one.
    $currencies = @($bySub.Values | ForEach-Object { $_ } | Where-Object Currency | ForEach-Object Currency | Sort-Object -Unique)
    $useUsd = $Currency -eq 'USD' -or $currencies.Count -gt 1
    $code   = if ($useUsd) { 'USD' } elseif ($currencies.Count) { $currencies[0] } else { 'USD' }

    $subscriptions = [System.Collections.Generic.List[object]]::new()
    $services = @{}; $resources = @{}
    foreach ($sub in $bySub.Keys) {
        $name = $names[$sub.ToLowerInvariant()] ?? $sub
        $rows = @($bySub[$sub])
        if ($useUsd -and @($rows | Where-Object { $_.Currency -ne 'USD' -and $null -eq $_.Usd }).Count) {
            $failed.Add([pscustomobject]@{ SubscriptionName = $name; Message = 'The cost is not available in US dollars' })
            continue
        }
        $total = 0.0
        foreach ($row in $rows) {
            $value = if ($useUsd -and $null -ne $row.Usd) { $row.Usd } else { $row.Cost }
            $total += $value
            $service = if ($row.Service) { $row.Service } else { 'Other' }
            $services[$service] = [double]($services[$service] ?? 0) + $value
            $id = $row.ResourceId.ToLowerInvariant()
            if (-not $id) { continue }
            if (-not $resources.ContainsKey($id)) {
                $parts = $id -split '/providers/'
                $type  = ''
                if ($parts.Count -gt 1) {
                    $p = $parts[-1] -split '/'
                    $type = $p[0] + '/' + (@(for ($i = 1; $i -lt $p.Count; $i += 2) { $p[$i] }) -join '/')
                }
                $resources[$id] = [pscustomobject]@{
                    Name = ($id -split '/')[-1]; Type = $type
                    ResourceGroup = if ($id -match '/resourcegroups/([^/]+)') { $Matches[1] } else { '' }
                    SubscriptionName = $name; Service = $service; Cost = 0.0; Id = $id; Top = 0.0
                }
            }
            $entry = $resources[$id]
            $entry.Cost += $value
            if ($value -gt $entry.Top) { $entry.Top = $value; $entry.Service = $service }
        }
        $subscriptions.Add([pscustomobject]@{ SubscriptionName = $name; SubscriptionId = $sub; Cost = [math]::Round($total, 2); Percent = 0 })
    }
    if ($subscriptions.Count -eq 0) { throw 'The subscriptions are billed in different currencies, and the cost is not available in US dollars.' }

    $grand = ($subscriptions | Measure-Object Cost -Sum).Sum
    foreach ($s in $subscriptions) { $s.Percent = if ($grand -gt 0) { [math]::Round($s.Cost / $grand * 100, 1) } else { 0 } }

    return [pscustomobject]@{
        Currency            = $code
        Converted           = [bool]($useUsd -and $currencies.Count -gt 1)
        PeriodStart         = $from.ToString('yyyy-MM-dd')
        PeriodEnd           = $to.ToString('yyyy-MM-dd')
        Total               = [math]::Round($grand, 2)
        Subscriptions       = @($subscriptions | Sort-Object Cost -Descending)
        Services            = @($services.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { [pscustomobject]@{ Service = $_.Key; Cost = [math]::Round($_.Value, 2) } })
        Resources           = @($resources.Values | Sort-Object Cost -Descending | ForEach-Object {
            [pscustomobject]@{ Name = $_.Name; Type = $_.Type; ResourceGroup = $_.ResourceGroup; SubscriptionName = $_.SubscriptionName; Service = $_.Service; Cost = [math]::Round($_.Cost, 2); Id = $_.Id } })
        FailedSubscriptions = @($failed)
    }
}
