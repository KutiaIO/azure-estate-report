# The score of the estate, by pillar of the Well-Architected Framework. Each pillar is the average of the
# signals that this report could read, from 0 to 100. A signal that could not be read is left out.
function Get-AerScore {
    [CmdletBinding()]
    param([Parameter(Mandatory)] $ReportData, $PreviousData)

    $signals = [System.Collections.Generic.List[object]]::new()
    $add = { param($pillar, $label, $value, $part, $whole)
        if ($null -eq $value) { return }
        $v = [math]::Max(0, [math]::Min(100, [double]$value))
        $signals.Add([pscustomobject]@{ Pillar = $pillar; Label = $label; Value = [int][math]::Floor($v); Part = $part; Whole = $whole })
    }
    $ratio = { param($pillar, $label, $part, $whole) if ([double]($whole ?? 0) -gt 0) { & $add $pillar $label ([double]$part / [double]$whole * 100) $part $whole } }

    foreach ($s in @(Get-AerPathValue $ReportData 'advisor.Scores')) {
        if ($s) { & $add $s.Category 'Azure Advisor score' $s.Score $null $null }
    }

    $defender = Get-AerPathValue $ReportData 'defender.Summary'
    if ($defender) { & $ratio 'Security' 'Healthy assessments in Defender for Cloud' ([int]$defender.Healthy) ([int]$defender.Healthy + [int]$defender.Unhealthy) }

    # Of the types of resource that the General page checks, how many have no gap.
    $security = $ReportData.security
    $resources = @(Get-AerPathValue $ReportData 'inventory.ResourceList')
    if ($security -and $resources.Count -and -not @($security.FailedChecks | Where-Object { $_ }).Count) {
        $types = @{}
        foreach ($r in $resources) { if ($r) { $t = "$($r.type)".ToLowerInvariant(); $types[$t] = [int]($types[$t] ?? 0) + 1 } }
        $whole = 0; $gaps = 0
        foreach ($i in @($security.Items)) {
            if (-not $i) { continue }
            $n = [int]($types["$($i.ResourceType)".ToLowerInvariant()] ?? 0)
            $whole += $n; $gaps += [math]::Min([int]$i.Count, $n)
        }
        & $ratio 'Security' 'Checks of the General page without a gap' ($whole - $gaps) $whole
    }

    $spend = [double](Get-AerPathValue $ReportData 'spend.Total')
    $waste = Get-AerPathValue $ReportData 'cost.MonthlySavings'
    if ($spend -gt 0 -and $null -ne $waste -and -not @($ReportData.cost.FailedChecks | Where-Object { $_ }).Count) {
        & $ratio 'Cost' 'Cost without waste' ([math]::Round([math]::Max(0, $spend - [double]$waste), 2)) $spend
    }

    $diag = Get-AerPathValue $ReportData 'diagnosticSettings.Summary'
    if ($diag) { & $ratio 'OperationalExcellence' 'Resources with diagnostic settings' ([int]$diag.Enabled) ([int]$diag.Evaluated) }
    $ama = Get-AerPathValue $ReportData 'observability.AmaCoverage'
    if ($ama) { & $ratio 'OperationalExcellence' 'Machines with Azure Monitor Agent' ([int]$ama.WithAma) ([int]$ama.Machines) }
    $policy = Get-AerPathValue $ReportData 'policy.Compliance'
    if ($policy) { & $ratio 'OperationalExcellence' 'Compliant policy states' ([int]$policy.Compliant) ([int]$policy.Evaluated) }
    $tags = $ReportData.tagCompliance
    if ($tags -and $tags.HasRules) { & $ratio 'OperationalExcellence' 'Resources that follow the tag rules' ([int]$tags.Compliant) ([int]$tags.Evaluated) }

    $previous = Get-AerPathValue $PreviousData 'score'
    $pillars = foreach ($name in 'Security', 'Reliability', 'Cost', 'Performance', 'OperationalExcellence') {
        $own = @($signals | Where-Object Pillar -eq $name)
        $score = if ($own.Count) { [int][math]::Round(($own | Measure-Object Value -Average).Average) } else { $null }
        $change = $null
        $before = @($previous.Pillars | Where-Object { $_.Pillar -eq $name })[0]
        if ($null -ne $score -and $before -and $null -ne $before.Score) {
            # With other signals the difference would come from the method and not from the estate.
            $then = (@($previous.Signals | Where-Object Pillar -eq $name | ForEach-Object Label) | Sort-Object) -join '|'
            if ($then -eq ((@($own.Label) | Sort-Object) -join '|')) { $change = $score - [int]$before.Score }
        }
        [pscustomobject]@{ Pillar = $name; Score = $score; Change = $change }
    }
    $evaluated = @($pillars | Where-Object { $null -ne $_.Score })
    $overall = if ($evaluated.Count) { [int][math]::Round(($evaluated | Measure-Object Score -Average).Average) } else { $null }
    $comparable = $previous -and $evaluated.Count -and @($evaluated | Where-Object { $null -eq $_.Change }).Count -eq 0 -and
        $evaluated.Count -eq @($previous.Pillars | Where-Object { $null -ne $_.Score }).Count

    $point = [ordered]@{ GeneratedAt = "$($ReportData.metadata.GeneratedAt)"; Overall = $overall }
    foreach ($p in $pillars) { $point[$p.Pillar] = $p.Score }
    $history = @(@($previous.History | Where-Object { $_ -and "$($_.GeneratedAt)" -ne $point.GeneratedAt }) + [pscustomobject]$point | Sort-Object { "$($_.GeneratedAt)" } | Select-Object -Last 24)

    return [pscustomobject]@{
        Overall = $overall
        Change  = if ($comparable) { $overall - [int]$previous.Overall } else { $null }
        Pillars = @($pillars)
        Signals = @($signals)
        History = @($history)
    }
}
