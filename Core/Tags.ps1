# Reads and checks the tag rules. $Path is a JSON file such as examples/tag-rules.json.
function Import-AerTagRules {
    param([Parameter(Mandatory)] [string] $Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "The file with the tag rules was not found: '$Path'." }
    $json = try { Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -Depth 20 } catch { throw "'$Path' is not valid JSON. $($_.Exception.Message)" }

    $seen = @{}
    $rules = foreach ($rule in @($json.required)) {
        if ($null -eq $rule) { continue }
        # A rule can be only the name of the tag.
        $name    = if ($rule -is [string]) { $rule } else { "$($rule.name)" }
        $pattern = if ($rule -is [string]) { '' } else { "$($rule.pattern)" }
        $allowed = if ($rule -is [string]) { @() } else { @($rule.allowed | Where-Object { $null -ne $_ } | ForEach-Object { "$_" }) }
        if ([string]::IsNullOrWhiteSpace($name)) { throw "A tag rule in '$Path' has no name." }
        if ($seen.ContainsKey($name.ToLowerInvariant())) { throw "The tag '$name' is in '$Path' more than once." }
        $seen[$name.ToLowerInvariant()] = $true
        if ($pattern) { try { $null = [regex]::new($pattern) } catch { throw "The pattern of the tag '$name' is not a valid regular expression. $($_.Exception.Message)" } }
        [pscustomobject]@{ TagName = $name; Allowed = $allowed; Pattern = $pattern }
    }
    if (-not @($rules).Count) { throw "'$Path' has no rules. Add at least one tag to 'required'." }
    return [pscustomobject]@{
        Required     = @($rules)
        ExcludeTypes = @($json.excludeTypes | Where-Object { $_ } | ForEach-Object { "$_".ToLowerInvariant() })
    }
}

function Get-AerTagPairs {
    param($Tags)
    $pairs = @{}      # PowerShell ignores the case of the keys, as Azure does with the names of tags
    if ($Tags -is [System.Collections.IDictionary]) { foreach ($k in $Tags.Keys) { $pairs["$k"] = "$($Tags[$k])" } }
    elseif ($Tags) { foreach ($p in $Tags.PSObject.Properties) { $pairs[$p.Name] = "$($p.Value)" } }
    return $pairs
}

# Checks the tags of every resource. Without rules it only counts the tags in use.
function Get-AerTagCompliance {
    [CmdletBinding()]
    param($Resources, $Rules, $SubscriptionMap, [int] $MaxResources = 5000)

    $names = @{}
    if ($SubscriptionMap -is [System.Collections.IDictionary]) { foreach ($k in $SubscriptionMap.Keys) { $names["$k".ToLowerInvariant()] = "$($SubscriptionMap[$k])" } }
    elseif ($SubscriptionMap) { foreach ($p in $SubscriptionMap.PSObject.Properties) { $names[$p.Name.ToLowerInvariant()] = "$($p.Value)" } }

    $required = @($Rules.Required | Where-Object { $_ })
    $checks = @(foreach ($r in $required) {
        [pscustomobject]@{
            TagName = $r.TagName; Allowed = @($r.Allowed)
            Regex = if ($r.Pattern) { [regex]::new($r.Pattern, 'None', [timespan]::FromSeconds(1)) } else { $null }
            Compliant = 0; Missing = 0; Invalid = 0
        }
    })
    $exclude = @($Rules.ExcludeTypes | Where-Object { $_ })

    $total = 0; $tagged = 0; $compliant = 0; $excluded = 0
    $tagCounts = @{}; $subs = @{}
    $list = [System.Collections.Generic.List[object]]::new()
    foreach ($res in @($Resources)) {
        if (-not $res) { continue }
        $type = "$($res.type)".ToLowerInvariant()
        if (@($exclude | Where-Object { $type -like $_ }).Count) { $excluded++; continue }
        $total++
        $pairs = Get-AerTagPairs $res.tags
        if ($pairs.Count) { $tagged++ }
        foreach ($k in $pairs.Keys) { $tagCounts[$k] = [int]($tagCounts[$k] ?? 0) + 1 }

        $sub = $names["$($res.subscriptionId)".ToLowerInvariant()] ?? "$($res.subscriptionId)"
        if (-not $subs.ContainsKey($sub)) { $subs[$sub] = [pscustomobject]@{ SubscriptionName = $sub; Evaluated = 0; Tagged = 0; Compliant = 0; Percent = 0 } }
        $subs[$sub].Evaluated++
        if ($pairs.Count) { $subs[$sub].Tagged++ }
        if (-not $checks.Count) { continue }

        $missing = @(); $invalid = @()
        foreach ($c in $checks) {
            $value = $pairs[$c.TagName]
            if ([string]::IsNullOrWhiteSpace($value)) { $c.Missing++; $missing += $c.TagName; continue }
            $ok = (-not $c.Allowed.Count -or $c.Allowed -ccontains $value)
            if ($ok -and $c.Regex) { $ok = try { $c.Regex.IsMatch($value) } catch { $false } }
            if ($ok) { $c.Compliant++ } else { $c.Invalid++; $invalid += [pscustomobject]@{ TagName = $c.TagName; TagValue = $value } }
        }
        if (-not $missing.Count -and -not $invalid.Count) { $compliant++; $subs[$sub].Compliant++; continue }
        if ($list.Count -lt $MaxResources) {
            $list.Add([pscustomobject]@{
                Name = "$($res.name)"; Type = "$($res.type)"; ResourceGroup = "$($res.resourceGroup)"; SubscriptionName = $sub
                MissingTags = @($missing); InvalidTags = @($invalid); Id = "$($res.id)"
            })
        }
    }
    $percent = { param($part, $whole) if ($whole) { [int][math]::Floor($part / $whole * 100) } else { $null } }
    foreach ($s in $subs.Values) { $s.Percent = & $percent $(if ($checks.Count) { $s.Compliant } else { $s.Tagged }) $s.Evaluated }

    return [pscustomobject]@{
        HasRules       = [bool]$checks.Count
        Evaluated      = $total
        Excluded       = $excluded
        Tagged         = $tagged
        TaggedPercent  = & $percent $tagged $total
        Compliant      = $compliant
        NonCompliant   = if ($checks.Count) { $total - $compliant } else { 0 }
        Percent        = if ($checks.Count) { & $percent $compliant $total } else { $null }
        Rules          = @(foreach ($c in $checks) {
            $rule = $required | Where-Object TagName -eq $c.TagName | Select-Object -First 1
            [pscustomobject]@{ TagName = $c.TagName; Allowed = @($c.Allowed); Pattern = "$($rule.Pattern)"; Compliant = $c.Compliant; Missing = $c.Missing; Invalid = $c.Invalid; Percent = & $percent $c.Compliant $total }
        })
        BySubscription = @($subs.Values | Sort-Object Percent, SubscriptionName)
        TopTags        = @($tagCounts.GetEnumerator() | Sort-Object @{ E = 'Value'; Descending = $true }, Key | Select-Object -First 15 | ForEach-Object {
            [pscustomobject]@{ TagName = $_.Key; Count = $_.Value; Percent = & $percent $_.Value $total } })
        Resources      = @($list)
    }
}
