# Adds the monthly cost of each resource to the cost findings. Cost Management gives the cost of the last
# 30 days, so the saving is what the resource cost in that period.
function Add-AerSavings {
    param([Parameter(Mandatory)] $ReportData, [int] $KeepResources = 500)

    $spend = $ReportData.spend
    $cost  = $ReportData.cost
    if ($cost) {
        $costs = @{}
        if ($spend) { foreach ($r in @($spend.Resources)) { if ($r) { $costs["$($r.Id)".ToLowerInvariant()] = [double]$r.Cost } } }
        $unread = @($spend.FailedSubscriptions | Where-Object { $_ } | ForEach-Object { "$($_.SubscriptionName)" })
        $total = 0.0
        foreach ($item in @($cost.Items)) {
            if (-not $item) { continue }
            $sum = 0.0
            $missing = [int]$item.Count - @($item.Resources).Count
            foreach ($r in @($item.Resources)) {
                if (-not $r) { continue }
                # A stopped VM is not billed, but its disks are.
                $ids = if ($r.PSObject.Properties['RelatedIds']) { @($r.RelatedIds) } else { @($r.Id) }
                $value = $null
                if ($spend -and $unread -notcontains "$($r.SubscriptionName)") {
                    $value = 0.0
                    foreach ($id in $ids) { if ($id) { $value += [double]($costs["$id".ToLowerInvariant()] ?? 0) } }
                    $value = [math]::Round($value, 2)
                    $sum += $value
                } else { $missing++ }
                $r | Add-Member -NotePropertyName MonthlyCost -NotePropertyValue $value -Force
                $r.PSObject.Properties.Remove('RelatedIds')
            }
            $item | Add-Member -NotePropertyName MonthlySavings -NotePropertyValue $(if ($spend) { [math]::Round($sum, 2) } else { $null }) -Force
            $item | Add-Member -NotePropertyName SavingsPartial -NotePropertyValue ([bool]($spend -and $missing -gt 0)) -Force
            $total += $sum
        }
        $cost | Add-Member -NotePropertyName MonthlySavings -NotePropertyValue $(if ($spend) { [math]::Round($total, 2) } else { $null }) -Force
        $cost | Add-Member -NotePropertyName SavingsPartial -NotePropertyValue (@($cost.Items | Where-Object { $_.SavingsPartial }).Count -gt 0) -Force
        $cost | Add-Member -NotePropertyName Currency -NotePropertyValue "$($spend.Currency)" -Force
    }
    if ($spend) {
        $all = @($spend.Resources)
        $spend | Add-Member -NotePropertyName ResourceCount -NotePropertyValue $all.Count -Force
        $spend.Resources = @($all | Select-Object -First $KeepResources)
    }
}
