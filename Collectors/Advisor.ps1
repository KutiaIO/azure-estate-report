function Get-AerAdvisorSummary {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string[]] $SubscriptionIds
    )

    $allRecs    = [System.Collections.Generic.List[object]]::new()
    $categories = @('Security', 'Reliability', 'Cost', 'Performance', 'OperationalExcellence')

    foreach ($subId in $SubscriptionIds) {
        $path = "/subscriptions/$subId/providers/Microsoft.Advisor/recommendations?api-version=2023-01-01&`$top=1000"
        while (-not [string]::IsNullOrWhiteSpace($path)) {
            try {
                $resp = Invoke-AzRestMethod -Method GET -Path $path -ErrorAction Stop
                if ($resp.StatusCode -ne 200) { Write-Warning "[Advisor:$subId] Azure answered with status $($resp.StatusCode)."; break }
                $parsed = $resp.Content | ConvertFrom-Json
                $path   = if ($parsed.nextLink) { ([uri]$parsed.nextLink).PathAndQuery } else { $null }
                foreach ($rec in $parsed.value) {
                    # The API calls it HighAvailability, and the portal and this report call it Reliability.
                    if ($rec.properties.category -eq 'HighAvailability') { $rec.properties.category = 'Reliability' }
                    $allRecs.Add($rec)
                }
            } catch { Write-Warning "[Advisor:$subId] $($_.Exception.Message)"; break }
        }
    }

    # The score of each category. The recommendations stay useful without it, so a failure is only a warning.
    $scoreRows = [System.Collections.Generic.List[object]]::new()
    foreach ($subId in $SubscriptionIds) {
        try {
            $resp = Invoke-AzRestMethod -Method GET -Path "/subscriptions/$subId/providers/Microsoft.Advisor/advisorScore?api-version=2023-01-01" -ErrorAction Stop
            if ($resp.StatusCode -ne 200) { Write-Warning "[Advisor.score:$subId] Azure answered with status $($resp.StatusCode)."; continue }
            $answer = $resp.Content | ConvertFrom-Json
            $list = if ($answer -is [array]) { $answer } elseif ($answer.PSObject.Properties['value']) { $answer.value } else { $answer }
            foreach ($s in @($list)) {
                $last = $s.properties.lastRefreshedScore
                if ($null -eq $last -or $null -eq $last.score) { continue }
                $scoreRows.Add([pscustomobject]@{ Name = "$($s.name)"; Score = [double]$last.score; Weight = [double]($last.consumptionUnits ?? 0) })
            }
        } catch { Write-Warning "[Advisor.score:$subId] $($_.Exception.Message)" }
    }
    # Azure gives the score as a fraction in some versions and as a percentage in others.
    $scale = if ($scoreRows.Count -and ($scoreRows | Measure-Object Score -Maximum).Maximum -le 1) { 100 } else { 1 }
    $scores = foreach ($group in ($scoreRows | Group-Object Name)) {
        $category = switch ($group.Name) { 'HighAvailability' { 'Reliability' } default { $group.Name } }
        if ($category -notin $categories) { continue }
        # A subscription with more consumption counts more, as in the portal.
        $weight = ($group.Group | Measure-Object Weight -Sum).Sum
        $value = if ($weight -gt 0) { ($group.Group | ForEach-Object { $_.Score * $_.Weight } | Measure-Object -Sum).Sum / $weight }
                 else { ($group.Group | Measure-Object Score -Average).Average }
        [pscustomobject]@{ Category = $category; Score = [math]::Round($value * $scale, 1) }
    }

    $highImpact = @($allRecs | Where-Object { $_.properties.impact -eq 'High' })

    $byCategory = $categories | ForEach-Object {
        $cat   = $_
        $count = @($allRecs | Where-Object { $_.properties.category -eq $cat }).Count
        [pscustomobject]@{ Category = $cat; Count = $count }
    }

    $recommendations = foreach ($r in $allRecs) {
        $p   = $r.properties
        $rid = $p.resourceMetadata.resourceId
        $sid = if ($rid -match '/subscriptions/([^/]+)') { $matches[1] } else { '' }
        # Azure gives the saving by year, by month or not at all.
        $extra = $p.extendedProperties
        $annual = 0.0; $monthly = 0.0
        $culture = [cultureinfo]::InvariantCulture
        $null = [double]::TryParse("$($extra.annualSavingsAmount)", 'Float', $culture, [ref]$annual)
        $null = [double]::TryParse("$($extra.savingsAmount)", 'Float', $culture, [ref]$monthly)
        $saving = if ($annual -gt 0) { $annual / 12 } elseif ($monthly -gt 0) { $monthly } else { $null }
        [pscustomobject]@{
            Category       = $p.category
            Impact         = $p.impact
            Problem        = $p.shortDescription.problem
            Solution       = $p.shortDescription.solution
            Resource       = $p.impactedValue
            ResourceType   = $p.impactedField
            ResourceId     = $rid
            SubscriptionId = $sid
            MonthlySavings = if ($null -ne $saving) { [math]::Round($saving, 2) } else { $null }
            Currency       = if ($null -ne $saving) { "$($extra.savingsCurrency)" } else { '' }
        }
    }

    return [pscustomobject]@{
        TotalRecommendations = $allRecs.Count
        HighImpactCount      = $highImpact.Count
        ByCategory           = @($byCategory)
        Scores               = @($scores)
        Recommendations      = @($recommendations)
    }
}
