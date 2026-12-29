# The message of Search-AzGraph has only the status, such as BadRequest. The answer of Azure says what is wrong.
function Get-AerArgError {
    param($ErrorRecord)
    $exception = $ErrorRecord.Exception
    $details = @($exception.Body.Error.Details.Message | Where-Object { $_ })
    if (-not $details.Count -and $exception.Response.Content) {
        $details = try { @(($exception.Response.Content | ConvertFrom-Json).error.details.message | Where-Object { $_ }) } catch { @() }
    }
    $details = @($details | Where-Object { $exception.Message -notlike "*$_*" } | Select-Object -Unique -First 2)
    (@($exception.Message) + $details) -join ' '
}

function Invoke-AerArgQuery {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]   $Query,
        [Parameter(Mandatory)] [string[]] $SubscriptionIds,
        [int] $PageSize = 1000
    )

    $allResults = [System.Collections.Generic.List[object]]::new()
    $skip = 0
    $skipToken = ''

    do {
        $params = @{
            Query        = $Query
            Subscription = $SubscriptionIds
            First        = $PageSize
            ErrorAction  = 'Stop'
        }
        if ($skipToken)       { $params['SkipToken'] = $skipToken }
        elseif ($skip -gt 0)  { $params['Skip'] = $skip }

        # Search-AzGraph returns one response object that holds the rows of the page, so @(...).Count
        # is 1 and not the number of rows. Read the rows out of it before counting them.
        try { $response = Search-AzGraph @params }
        catch {
            $message = Get-AerArgError $_
            if ($message -eq $_.Exception.Message) { throw }
            throw [System.Exception]::new($message, $_.Exception)
        }
        $rowsInPage = 0
        foreach ($row in $response) {
            if ($null -eq $row) { continue }
            $allResults.Add($row)
            $rowsInPage++
        }
        $skip += $rowsInPage
        $token = if ($null -ne $response) { $response.PSObject.Properties['SkipToken'] } else { $null }
        $skipToken = if ($token) { "$($token.Value)" } else { '' }
    } while ($rowsInPage -gt 0 -and ($skipToken -or $rowsInPage -eq $PageSize))

    return @($allResults)
}

# Search-AzGraph intermittently returns a single *columnar* object (each
# projected column as a parallel array) instead of one object per row. For
# scalar-only projections, any array-valued property is the columnar tell →
# transpose back into per-row objects. NOTE: only safe for scalar projections;
# do NOT use on queries that legitimately return array-valued columns (e.g. a
# single VNet row with an addressPrefixes/subnets array) — it would explode them.
function Expand-AerRows {
    param($Result)
    $rows = @($Result)
    if ($rows.Count -ne 1 -or -not $rows[0] -or -not $rows[0].PSObject) { return $rows }
    $c = $rows[0]
    $arrProps = @($c.PSObject.Properties | Where-Object { $_.Value -is [System.Array] })
    if ($arrProps.Count -eq 0) { return $rows }
    $n = @($arrProps[0].Value).Count
    $names = $c.PSObject.Properties.Name
    $expanded = for ($i = 0; $i -lt $n; $i++) {
        $o = [ordered]@{}
        foreach ($nm in $names) { $v = $c.$nm; $o[$nm] = if ($v -is [System.Array]) { $v[$i] } else { $v } }
        [pscustomobject]$o
    }
    return @($expanded)
}

# Runs the checks of the General and Cost pages. The count is exact and the list of resources stops at 200,
# or at the Limit of the check. DetailQuery adds one text column, and DetailPattern reads the values from it.
# A check that fails is reported as failed and not as zero, because zero would read as "all clear".
function Invoke-AerCheck {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [hashtable[]] $Checks,
        [Parameter(Mandatory)] [string[]]    $SubscriptionIds,
        [hashtable] $SubscriptionNames = @{}
    )

    $results = [System.Collections.Generic.List[object]]::new()
    $failed  = [System.Collections.Generic.List[string]]::new()
    $lastError = ''
    foreach ($check in $Checks) {
        try {
            $c = @(Expand-AerRows (Invoke-AerArgQuery -SubscriptionIds $SubscriptionIds -Query "$($check.Base) | summarize Count=count()"))
            $limit  = $check.Limit ?? 200
            $detail = if ($check.DetailQuery) { ", detail=$($check.DetailQuery)" } else { '' }
            $count = if ($c.Count -and $null -ne $c[0].Count) { [int]$c[0].Count } else { 0 }
            $resources = @(Expand-AerRows (Invoke-AerArgQuery -SubscriptionIds $SubscriptionIds -Query "$($check.Base) | project id, name, type=tolower(type), resourceGroup, subscriptionId$detail | limit $limit") |
                Where-Object { $_ } | ForEach-Object {
                    $sub = "$($_.subscriptionId)"
                    $row = [pscustomobject]@{
                        Name = "$($_.name)"; Type = ("$($_.type)" -replace '^microsoft\.', ''); ResourceGroup = "$($_.resourceGroup)"
                        SubscriptionName = $(if ($sub) { $SubscriptionNames[$sub.ToLowerInvariant()] ?? $sub } else { '' }); Id = "$($_.id)"
                    }
                    if ($detail) {
                        $values = @([regex]::Matches("$($_.detail)", $check.DetailPattern) | ForEach-Object { $_.Groups[1].Value })
                        $row | Add-Member -NotePropertyName $check.DetailProperty -NotePropertyValue $values
                    }
                    $row
                })
            $results.Add([pscustomobject]@{ Check = $check; Count = $count; Resources = $resources })
        } catch {
            $lastError = $_.Exception.Message
            $failed.Add($check.Title)
            Write-Warning "[Aer.check:$($check.Title)] $lastError"
        }
    }
    if ($Checks.Count -and $results.Count -eq 0) { throw "All checks failed. Last error: $lastError" }
    return [pscustomobject]@{ Results = @($results); Failed = @($failed) }
}

# ARM batch REST runner — chunks requests (≤20 per call) and returns a
# name → response map. Each request is [ordered]@{ httpMethod; name; url }.
function Invoke-AerArmBatch {
    param([System.Collections.Generic.List[object]] $Requests)
    $out = @{}
    for ($i = 0; $i -lt $Requests.Count; $i += 20) {
        $end   = [math]::Min($i + 19, $Requests.Count - 1)
        $chunk = $Requests[$i..$end]
        $payload = @{ requests = @($chunk) } | ConvertTo-Json -Depth 5
        try {
            $resp = Invoke-AzRestMethod -Method POST -Path "/batch?api-version=2020-06-01" -Payload $payload
            if ($resp.PSObject.Properties['StatusCode'] -and $resp.StatusCode -ge 300) { throw "Azure answered with status $($resp.StatusCode)." }
            foreach ($rr in @(($resp.Content | ConvertFrom-Json).responses)) { if ($rr) { $out[[string]$rr.name] = $rr } }
        } catch { Write-Warning "[Aer.armBatch] $($_.Exception.Message)" }
    }
    return $out
}

# Format a subnet resource id as "vnet / subnet" (case-insensitive). Returns ''
# when no subnet id is present — used to surface VNet integration on resources.
function Get-AerSubnetLabel {
    param([string] $SubnetId)
    if (-not $SubnetId) { return '' }
    $vnet = if ($SubnetId -match '/virtualNetworks/([^/]+)') { $matches[1] } else { '' }
    $sub  = if ($SubnetId -match '/subnets/([^/]+)')         { $matches[1] } else { '' }
    if ($vnet -and $sub) { "$vnet / $sub" } elseif ($vnet) { $vnet } else { '' }
}

# Aggregate ARG rows (each with .type lowercased + optional .location) into the
# standard category-overview shape used by the section Overview pages.
function Get-AerTypeAggregate {
    [CmdletBinding()]
    param(
        $Rows,
        [hashtable] $TypeMap,
        [string[]]  $CategoryOrder
    )
    $byType = @{}; $labelCat = @{}; $byCat = @{}; $byLoc = @{}; $total = 0
    foreach ($r in @($Rows)) {
        $meta = $TypeMap[$r.type]
        if (-not $meta) { continue }
        $total++
        $label = $meta.Label; $cat = $meta.Category
        $byType[$label]   = ([int]($byType[$label] ?? 0)) + 1
        $labelCat[$label] = $cat
        $byCat[$cat]      = ([int]($byCat[$cat] ?? 0)) + 1
        $loc = if ($r.location) { $r.location } else { '—' }
        $byLoc[$loc]      = ([int]($byLoc[$loc] ?? 0)) + 1
    }
    $cats = if ($CategoryOrder) { $CategoryOrder } else { @($byCat.Keys | Sort-Object) }
    $categories = foreach ($c in $cats) { [pscustomobject]@{ Category = $c; Count = [int]($byCat[$c] ?? 0) } }
    $byTypeList = $byType.GetEnumerator() | Sort-Object Value -Descending |
        ForEach-Object { [pscustomobject]@{ Label = $_.Key; Category = $labelCat[$_.Key]; Count = [int]$_.Value } }
    $byLocation = $byLoc.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 |
        ForEach-Object { [pscustomobject]@{ Region = $_.Key; Count = [int]$_.Value } }

    [pscustomobject]@{
        Total         = $total
        DistinctTypes = @($byTypeList).Count
        Categories    = @($categories)
        ByType        = @($byTypeList)
        ByLocation    = @($byLocation)
    }
}
