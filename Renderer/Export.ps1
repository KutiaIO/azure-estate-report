function ConvertTo-AerArray {
    param($Value)

    if ($null -eq $Value) { return @() }
    if ($Value -is [System.Array]) { return @($Value) }
    return @($Value)
}

function Get-AerValue {
    param(
        $Object,
        [string] $Name,
        $Default = $null
    )

    if ($null -eq $Object -or [string]::IsNullOrWhiteSpace($Name)) { return $Default }
    if ($Object -is [hashtable] -and $Object.ContainsKey($Name)) { return $Object[$Name] }

    $prop = $Object.PSObject.Properties[$Name]
    if ($prop) { return $prop.Value }

    return $Default
}

function Get-AerFirstValue {
    param(
        $Object,
        [string[]] $Names,
        $Default = $null
    )

    foreach ($name in $Names) {
        $value = Get-AerValue -Object $Object -Name $name -Default $null
        if ($null -ne $value -and "$value" -ne '') { return $value }
    }

    return $Default
}

function Get-AerSubscriptionName {
    param(
        $ReportData,
        [string] $SubscriptionId
    )

    if ([string]::IsNullOrWhiteSpace($SubscriptionId)) { return '' }

    $inv = Get-AerValue -Object $ReportData -Name 'inventory'
    $map = Get-AerValue -Object $inv -Name 'SubscriptionMap'
    $key = $SubscriptionId.ToLowerInvariant()

    if ($map -is [hashtable] -and $map.ContainsKey($key)) { return $map[$key] }
    if ($map -and $map.PSObject.Properties[$key]) { return $map.PSObject.Properties[$key].Value }

    return $SubscriptionId
}

function Get-AerResourceGroupFromId {
    param([string] $ResourceId)

    if ([string]::IsNullOrWhiteSpace($ResourceId)) { return '' }
    if ($ResourceId -match '/resourceGroups/([^/]+)') { return [Uri]::UnescapeDataString($matches[1]) }
    return ''
}

function Get-AerSubscriptionIdFromResourceId {
    param([string] $ResourceId)

    if ([string]::IsNullOrWhiteSpace($ResourceId)) { return '' }
    if ($ResourceId -match '/subscriptions/([^/]+)') { return $matches[1] }
    return ''
}

function Get-AerFindingAffectedType {
    param($Finding)

    Get-AerFirstValue -Object $Finding -Names @('AffectedType', 'ResourceType', 'Type', 'AffectedResourceType') -Default ''
}

function Get-AerAdvisorRecommendationText {
    param($Recommendation)

    Get-AerFirstValue -Object $Recommendation -Names @('Recommendation', 'Problem', 'DisplayName', 'ShortDescription', 'Description', 'Solution') -Default ''
}

function Get-AerAdvisorResourceName {
    param($Recommendation)

    Get-AerFirstValue -Object $Recommendation -Names @('ResourceName', 'Resource', 'ImpactedValue', 'Name') -Default ''
}

function Get-AerAdvisorResourceGroup {
    param($Recommendation)

    $direct = Get-AerFirstValue -Object $Recommendation -Names @('ResourceGroup', 'ResourceGroupName') -Default ''
    if ($direct) { return $direct }

    return Get-AerResourceGroupFromId -ResourceId (Get-AerFirstValue -Object $Recommendation -Names @('ResourceId', 'Id') -Default '')
}

function Get-AerAdvisorSubscriptionName {
    param(
        $ReportData,
        $Recommendation
    )

    $direct = Get-AerFirstValue -Object $Recommendation -Names @('SubscriptionName', 'Subscription') -Default ''
    if ($direct) { return $direct }

    $subId = Get-AerFirstValue -Object $Recommendation -Names @('SubscriptionId', 'subscriptionId') -Default ''
    if (-not $subId) {
        $subId = Get-AerSubscriptionIdFromResourceId -ResourceId (Get-AerFirstValue -Object $Recommendation -Names @('ResourceId', 'Id') -Default '')
    }

    return Get-AerSubscriptionName -ReportData $ReportData -SubscriptionId $subId
}

function Format-AerExportValue {
    param($Value)

    if ($null -eq $Value) { return '' }
    if ($Value -is [string]) { return $Value }
    if ($Value -is [bool]) { return (Get-AerText $(if ($Value) { 'Yes' } else { 'No' })) }
    if ($Value -is [datetime]) { return $Value.ToString('yyyy-MM-dd HH:mm:ss') }
    if ($Value -is [byte] -or $Value -is [int16] -or $Value -is [int32] -or $Value -is [int64] -or
        $Value -is [decimal] -or $Value -is [double] -or $Value -is [single]) {
        return $Value
    }
    if ($Value -is [hashtable]) {
        return (($Value.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join '; ')
    }
    if ($Value -is [System.Collections.IEnumerable] -and -not ($Value -is [string])) {
        $items = @()
        foreach ($item in $Value) { $items += "$(Format-AerExportValue $item)" }
        return ($items | Where-Object { $_ -ne '' }) -join '; '
    }

    $label = Get-AerValue -Object $Value -Name 'label'
    $val = Get-AerValue -Object $Value -Name 'value'
    if ($label -and $null -ne $val) { return "$(Get-AerText $label): $(Format-AerExportValue $val)" }

    $parts = @()
    foreach ($p in @($Value.PSObject.Properties | Select-Object -First 8)) {
        if ($p.Name -and $null -ne $p.Value -and "$($p.Value)" -ne '') {
            $parts += "$($p.Name)=$(Format-AerExportValue $p.Value)"
        }
    }
    if ($parts.Count -gt 0) { return ($parts -join '; ') }

    return "$Value"
}

function New-AerCell {
    param(
        $Value,
        [string] $Style = 'cell'
    )

    [pscustomobject]@{ Value = $Value; Style = $Style }
}

function New-AerSheetRow {
    param([object[]] $Cells)
    return ,@($Cells)
}

function ConvertTo-AerColumnLetter {
    param([int] $Index)

    # A division gives a double, which does not convert to a letter. From column 27 on this made the export fail.
    [int] $n = $Index
    $letters = ''
    while ($n -gt 0) {
        [int] $m = ($n - 1) % 26
        $letters = [string][char](65 + $m) + $letters
        $n = [math]::Floor(($n - $m) / 26)
    }
    return $letters
}

function ConvertTo-AerXmlText {
    param($Value)

    # Excel refuses a file with a control character, or with more than 32767 characters in a cell.
    $text = "$(Format-AerExportValue $Value)" -replace '[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]', ''
    if ($text.Length -gt 32767) { $text = $text.Substring(0, 32766) + '…' }
    return [System.Security.SecurityElement]::Escape($text)
}

function Limit-AerText {
    param(
        $Value,
        [int] $Max = 80
    )

    $text = "$(Format-AerExportValue $Value)"
    $text = ($text -replace '\s+', ' ').Trim()
    if ($text.Length -le $Max) { return $text }
    return $text.Substring(0, [math]::Max(0, $Max - 1)) + '…'
}

function New-AerSimpleWorkbookSheet {
    param(
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] [string] $Title,
        [string] $Subtitle = '',
        [Parameter(Mandatory)] [object[]] $Columns,
        [object[]] $Items = @()
    )

    $rows = [System.Collections.Generic.List[object]]::new()
    $colCount = [math]::Max(1, @($Columns).Count)

    $rows.Add((New-AerSheetRow -Cells @((New-AerCell (Get-AerText $Title) 'title'))))
    $rows.Add((New-AerSheetRow -Cells @((New-AerCell (Get-AerText $Subtitle) 'subtitle'))))
    $rows.Add((New-AerSheetRow -Cells @((New-AerCell '' 'default'))))
    $rows.Add((New-AerSheetRow -Cells @($Columns | ForEach-Object { New-AerCell (Get-AerText $_.Header) 'header' })))

    $data = ConvertTo-AerArray $Items
    if ($data.Count -eq 0) {
        $rows.Add((New-AerSheetRow -Cells @((New-AerCell (Get-AerText 'No data available') 'muted'))))
    } else {
        # A large environment has more than 100,000 rows here, so this loop calls no function and makes no object for a cell.
        # A row of plain values gets its styles when it is written.
        $keys = @($Columns | ForEach-Object { "$($_.Key)" })
        $expressions = @($Columns | ForEach-Object { if ($_.PSObject.Properties['Expression']) { $_.Expression } else { $null } })
        $words = @($Columns | ForEach-Object { [bool]$_.PSObject.Properties['Tr'] })
        foreach ($item in $data) {
            $cells = [object[]]::new($colCount)
            for ($c = 0; $c -lt $colCount; $c++) {
                $value = if ($expressions[$c]) { & $expressions[$c] $item }
                    elseif ($item -is [System.Collections.IDictionary]) { $item[$keys[$c]] }
                    else { $item.($keys[$c]) }
                # Tr: the values are words of this report, and not names
                if ($words[$c] -and $value -is [string]) { $value = Get-AerText $value }
                $cells[$c] = $value ?? ''
            }
            $rows.Add($cells)
        }
    }

    $mergeLast = ConvertTo-AerColumnLetter $colCount
    [pscustomobject]@{
        Name       = Get-AerText $Name
        Rows       = $rows
        Merges     = @("A1:$mergeLast`1", "A2:$mergeLast`2")
        AutoFilter = "A4:$mergeLast$($rows.Count)"
        FreezeRow  = 4
        ColWidths  = @($Columns | ForEach-Object { if ($_.Width) { [double]$_.Width } else { 18 } })
    }
}

function Get-AerExecutiveMetrics {
    param($ReportData)

    $inv = Get-AerValue $ReportData 'inventory'
    $vm = Get-AerValue $ReportData 'virtualMachines'
    $db = Get-AerValue $ReportData 'databases'
    $adv = Get-AerValue $ReportData 'advisor'
    $pol = Get-AerValue $ReportData 'policy'
    $def = Get-AerValue $ReportData 'defender'
    $cost = Get-AerValue $ReportData 'cost'
    $sec = Get-AerValue $ReportData 'security'
    $spend = Get-AerValue $ReportData 'spend'
    $score = Get-AerValue $ReportData 'score'
    $tags = Get-AerValue $ReportData 'tagCompliance'
    $savings = Get-AerValue $cost 'MonthlySavings'
    $errors = ConvertTo-AerArray (Get-AerValue $ReportData 'collectionErrors')

    # The zero of a section that failed is not a real number.
    $sources = @{
        'Subscriptions' = $inv
        'Resource groups' = $inv
        'Resources' = $inv
        'Virtual machines' = $vm
        'Databases' = $db
        'Advisor recommendations' = $adv
        'Policy assignments' = $pol
        'Defender unhealthy' = $def
        'Cost findings' = $cost
        'General findings' = $sec
        'Well-Architected Score' = Get-AerValue $score 'Overall'
        'Cost in 30 days' = $spend
        'Possible saving per month' = $savings
        'Tag compliance' = Get-AerValue $tags 'Percent'
        'Collection errors' = $true
    }
    @(
        [pscustomobject]@{ Metric = 'Well-Architected Score'; Value = (Get-AerValue $score 'Overall'); Signal = 'from 0 to 100' }
        [pscustomobject]@{ Metric = 'Cost in 30 days'; Value = (Format-AerMoney (Get-AerValue $spend 'Total') "$(Get-AerValue $spend 'Currency')"); Signal = 'what Azure billed' }
        [pscustomobject]@{ Metric = 'Possible saving per month'; Value = (Format-AerMoney $savings "$(Get-AerValue $cost 'Currency')"); Signal = 'from the cost findings' }
        [pscustomobject]@{ Metric = 'Tag compliance'; Value = "$(Get-AerValue $tags 'Percent')%"; Signal = 'resources that follow the rules' }
        [pscustomobject]@{ Metric = 'Subscriptions'; Value = (Get-AerValue $inv 'Subscriptions' 0); Signal = 'Scope' }
        [pscustomobject]@{ Metric = 'Resource groups'; Value = (Get-AerValue $inv 'TotalResourceGroups' 0); Signal = 'Estate size' }
        [pscustomobject]@{ Metric = 'Resources'; Value = (Get-AerValue $inv 'TotalResources' 0); Signal = 'Estate size' }
        [pscustomobject]@{ Metric = 'Virtual machines'; Value = (Get-AerValue $vm 'TotalVMs' 0); Signal = 'Compute' }
        [pscustomobject]@{ Metric = 'Databases'; Value = (Get-AerValue $db 'TotalServices' 0); Signal = 'Data services' }
        [pscustomobject]@{ Metric = 'Advisor recommendations'; Value = (Get-AerValue $adv 'TotalRecommendations' 0); Signal = 'Optimization' }
        [pscustomobject]@{ Metric = 'Policy assignments'; Value = (Get-AerValue (Get-AerValue $pol 'Assignments') 'Total' 0); Signal = 'Governance' }
        [pscustomobject]@{ Metric = 'Defender unhealthy'; Value = (Get-AerValue (Get-AerValue $def 'Summary') 'Unhealthy' 0); Signal = 'Security posture' }
        [pscustomobject]@{ Metric = 'Cost findings'; Value = (Get-AerValue $cost 'TotalWastedResources' 0); Signal = 'Cost optimization' }
        [pscustomobject]@{ Metric = 'General findings'; Value = (Get-AerValue $sec 'TotalGaps' 0); Signal = 'Risk' }
        [pscustomobject]@{ Metric = 'Collection errors'; Value = $errors.Count; Signal = $(if ($errors.Count -eq 0) { 'Healthy' } else { 'Needs review' }) }
    ) | ForEach-Object {
        if ($null -eq $sources[$_.Metric]) { $_.Value = 'n/a'; $_.Signal = if ($_.Metric -eq 'Tag compliance' -and $tags) { 'no rules defined' } else { 'Not collected' } }
        $_
    }
}

function Get-AerExecutiveSignals {
    param($ReportData)

    $sec = Get-AerValue $ReportData 'security'
    $cost = Get-AerValue $ReportData 'cost'
    $adv = Get-AerValue $ReportData 'advisor'
    $diag = Get-AerValue $ReportData 'diagnosticSettings'
    $def = Get-AerValue $ReportData 'defender'
    $errors = ConvertTo-AerArray (Get-AerValue $ReportData 'collectionErrors')

    $diagPct = Get-AerValue (Get-AerValue $diag 'Summary') 'Percent' $null
    $defUnhealthy = Get-AerValue (Get-AerValue $def 'Summary') 'Unhealthy' 0

    $sources = @{ Security = $sec; Cost = $cost; Advisor = $adv; Observability = $diag; Defender = $def; Collection = $true }
    @(
        [pscustomobject]@{ Area = 'Security'; Signal = "$(Get-AerValue $sec 'TotalGaps' 0) $(Get-AerText 'general findings')"; Status = $(if ((Get-AerValue $sec 'TotalGaps' 0) -gt 0) { 'Attention' } else { 'Good' }); Action = 'Review general and Defender recommendations' }
        [pscustomobject]@{ Area = 'Cost'; Signal = "$(Get-AerValue $cost 'TotalWastedResources' 0) $(Get-AerText 'waste opportunities')"; Status = $(if ((Get-AerValue $cost 'TotalWastedResources' 0) -gt 0) { 'Opportunity' } else { 'Good' }); Action = 'Prioritize quick savings and right-sizing' }
        [pscustomobject]@{ Area = 'Advisor'; Signal = "$(Get-AerValue $adv 'TotalRecommendations' 0) $(Get-AerText 'recommendations')"; Status = $(if ((Get-AerValue $adv 'HighImpactCount' 0) -gt 0) { 'High impact' } else { 'Review' }); Action = 'Sort by impact and category' }
        [pscustomobject]@{ Area = 'Observability'; Signal = $(if ($null -ne $diagPct) { "$diagPct% $(Get-AerText 'diagnostic coverage')" } else { 'Coverage unavailable' }); Status = $(if ($null -ne $diagPct -and $diagPct -ge 80) { 'Good' } else { 'Attention' }); Action = 'Close diagnostic settings and AMA gaps' }
        [pscustomobject]@{ Area = 'Defender'; Signal = "$defUnhealthy $(Get-AerText 'unhealthy assessments')"; Status = $(if ($defUnhealthy -gt 0) { 'Attention' } else { 'Good' }); Action = 'Review unhealthy controls by risk' }
        [pscustomobject]@{ Area = 'Collection'; Signal = "$($errors.Count) $(Get-AerText 'errors')"; Status = $(if ($errors.Count -eq 0) { 'Healthy' } else { 'Partial' }); Action = $(if ($errors.Count -eq 0) { 'No action required' } else { 'Inspect Collection Errors tab' }) }
    ) | ForEach-Object {
        if ($null -eq $sources[$_.Area]) { $_.Signal = 'Not collected'; $_.Status = 'Unknown'; $_.Action = 'Fix access and run again' }
        $_
    }
}

function Get-AerServiceRows {
    param(
        $Container,
        [string] $Family
    )

    $rows = [System.Collections.Generic.List[object]]::new()
    if ($null -eq $Container) { return @() }

    foreach ($prop in @($Container.PSObject.Properties)) {
        $services = ConvertTo-AerArray (Get-AerValue -Object $prop.Value -Name 'Services')
        foreach ($svc in $services) {
            $rows.Add([pscustomobject]@{
                Family           = if ($Family) { $Family } else { $prop.Name }
                Type             = Get-AerFirstValue $svc @('Type', 'type')
                Name             = Get-AerFirstValue $svc @('Name', 'name')
                SubscriptionName = Get-AerFirstValue $svc @('SubscriptionName', 'subscriptionName')
                ResourceGroup    = Get-AerFirstValue $svc @('ResourceGroup', 'resourceGroup')
                Location         = Get-AerFirstValue $svc @('Location', 'location')
                Status           = Get-AerFirstValue $svc @('Status', 'status', 'ProvisioningState', 'provisioningState')
                Details          = Format-AerExportValue (Get-AerValue $svc 'Details')
                Id               = Get-AerFirstValue $svc @('Id', 'id')
            })
        }
    }

    return @($rows)
}

function New-AerDashboardWideRow {
    param(
        [hashtable] $CellsByColumn,
        [int] $ColumnCount = 16,
        [string] $DefaultStyle = 'default'
    )

    $cells = for ($i = 1; $i -le $ColumnCount; $i++) {
        if ($CellsByColumn.ContainsKey($i)) { $CellsByColumn[$i] } else { New-AerCell '' $DefaultStyle }
    }
    New-AerSheetRow -Cells $cells
}

function Set-AerDashboardSpan {
    param(
        [hashtable] $Map,
        [int] $Start,
        [int] $End,
        [string] $Style,
        $Value = ''
    )

    for ($col = $Start; $col -le $End; $col++) {
        $Map[$col] = New-AerCell '' $Style
    }
    $Map[$Start] = New-AerCell $Value $Style
}

function Get-AerResourceTypeCount {
    param(
        $ReportData,
        [scriptblock] $Predicate
    )

    $inv = Get-AerValue $ReportData 'inventory'
    $resources = ConvertTo-AerArray (Get-AerValue $inv 'ResourceList')
    return @($resources | Where-Object {
        $type = "$(Get-AerFirstValue $_ @('type', 'Type'))".ToLowerInvariant()
        & $Predicate $type
    }).Count
}

function Get-AerResourceDomainRows {
    param($ReportData)

    $inv = Get-AerValue $ReportData 'inventory'
    $resources = ConvertTo-AerArray (Get-AerValue $inv 'ResourceList')
    $counts = [ordered]@{
        Network            = 0
        Databases          = 0
        Applications       = 0
        'Virtual Machines' = 0
        'Storage Accounts' = 0
        Observability      = 0
        Governance         = 0
        Other              = 0
    }

    foreach ($resource in $resources) {
        $type = "$(Get-AerFirstValue $resource @('type', 'Type'))".ToLowerInvariant()
        $domain = if ($type -match 'microsoft\.network/') {
            'Network'
        } elseif ($type -match 'microsoft\.(sql|documentdb|dbforpostgresql|dbformysql|cache|synapse|kusto|databricks|analysisservices)/') {
            'Databases'
        } elseif ($type -match 'microsoft\.(web|app|containerservice|containerinstance|containerregistry|apimanagement|logic|servicebus|eventhub)/') {
            'Applications'
        } elseif ($type -match 'microsoft\.compute/(virtualmachines|virtualmachinescalesets)') {
            'Virtual Machines'
        } elseif ($type -match 'microsoft\.storage/storageaccounts') {
            'Storage Accounts'
        } elseif ($type -match 'microsoft\.(operationalinsights|insights|monitor|alertsmanagement|dashboard|grafana)/') {
            'Observability'
        } elseif ($type -match 'microsoft\.(authorization|policyinsights|security)/') {
            'Governance'
        } else {
            'Other'
        }
        $counts[$domain]++
    }

    $counts.GetEnumerator() |
        Where-Object { $_.Value -gt 0 } |
        Sort-Object Value -Descending |
        ForEach-Object { [pscustomobject]@{ Item = Get-AerText $_.Key; Count = [int]$_.Value } }
}

function New-AerDashboardBar {
    param(
        [int] $Count,
        [int] $Max,
        [int] $Width = 18
    )

    if ($Max -le 0 -or $Count -le 0) { return '' }
    $blocks = [math]::Max(1, [math]::Round(($Count / $Max) * $Width))
    return ('█' * [int]$blocks)
}

function New-AerDashboardDistributionRows {
    param(
        [object[]] $Rows,
        [int] $Top = 7
    )

    $data = @(ConvertTo-AerArray $Rows | Where-Object { (Get-AerValue $_ 'Count' 0) -gt 0 } | Select-Object -First $Top)
    $total = [double](($data | Measure-Object -Property Count -Sum).Sum ?? 0)
    $max = [int](($data | Measure-Object -Property Count -Maximum).Maximum ?? 0)

    foreach ($row in $data) {
        $count = [int](Get-AerValue $row 'Count' 0)
        $pct = if ($total -gt 0) { '{0:0.0}%' -f (($count / $total) * 100) } else { '0.0%' }
        [pscustomobject]@{
            Item  = Get-AerFirstValue $row @('Item', 'Type', 'Label', 'SubscriptionName', 'SubscriptionId', 'Region') ''
            Count = $count
            Pct   = $pct
            Bar   = New-AerDashboardBar -Count $count -Max $max
        }
    }
}

function Group-AerDashboardCountRows {
    param(
        [object[]] $Items,
        [string] $Key,
        [scriptblock] $Label = $null,
        [int] $Top = 7
    )

    $rows = ConvertTo-AerArray $Items
    $grouped = $rows |
        Group-Object {
            $value = if ($Label) { & $Label $_ } else { Get-AerValue $_ $Key }
            if ([string]::IsNullOrWhiteSpace("$value")) { Get-AerText 'Unknown' } else { "$value" }
        } |
        Sort-Object Count -Descending |
        Select-Object -First $Top |
        ForEach-Object { [pscustomobject]@{ Item = $_.Name; Count = [int]$_.Count } }

    return @($grouped)
}

function Group-AerDashboardSumRows {
    param(
        [object[]] $Items,
        [string] $Key,
        [string] $SumKey,
        [int] $Top = 7
    )

    $rows = ConvertTo-AerArray $Items
    $grouped = $rows |
        Group-Object {
            $value = Get-AerValue $_ $Key
            if ([string]::IsNullOrWhiteSpace("$value")) { Get-AerText 'Unknown' } else { "$value" }
        } |
        ForEach-Object {
            [pscustomobject]@{
                Item  = $_.Name
                Count = [int](($_.Group | Measure-Object -Property $SumKey -Sum).Sum ?? 0)
            }
        } |
        Sort-Object Count -Descending |
        Select-Object -First $Top

    return @($grouped)
}

function New-AerDashboardKvRows {
    param([object[]] $Pairs)

    foreach ($pair in (ConvertTo-AerArray $Pairs)) {
        [pscustomobject]@{
            Item  = Get-AerText (Get-AerValue $pair 'Item' '')
            Count = Get-AerValue $pair 'Count' ''
        }
    }
}

function Add-AerDashboardThreeBlocks {
    param(
        [System.Collections.Generic.List[object]] $Rows,
        [object[]] $Blocks,
        [int] $Height = 8
    )

    $starts = @(1, 6, 11)
    $titleMap = @{}
    for ($b = 0; $b -lt $Blocks.Count; $b++) {
        Set-AerDashboardSpan -Map $titleMap -Start $starts[$b] -End ($starts[$b] + 3) -Style 'dashTableTitle' -Value (Get-AerText $Blocks[$b].Title)
    }
    $Rows.Add((New-AerDashboardWideRow $titleMap))

    $headerMap = @{}
    for ($b = 0; $b -lt $Blocks.Count; $b++) {
        $start = $starts[$b]
        if ($Blocks[$b].Kind -eq 'kv') {
            $headerMap[$start] = New-AerCell (Get-AerText 'Item') 'dashTableHeader'
            $headerMap[$start + 1] = New-AerCell (Get-AerText 'Count') 'dashTableHeader'
            $headerMap[$start + 2] = New-AerCell '' 'dashTableHeader'
            $headerMap[$start + 3] = New-AerCell '' 'dashTableHeader'
        } else {
            $headerMap[$start] = New-AerCell (Get-AerText 'Item') 'dashTableHeader'
            $headerMap[$start + 1] = New-AerCell (Get-AerText 'Count') 'dashTableHeader'
            $headerMap[$start + 2] = New-AerCell '%' 'dashTableHeader'
            $headerMap[$start + 3] = New-AerCell (Get-AerText 'Bar') 'dashTableHeader'
        }
    }
    $Rows.Add((New-AerDashboardWideRow $headerMap))

    for ($i = 0; $i -lt $Height; $i++) {
        $map = @{}
        for ($b = 0; $b -lt $Blocks.Count; $b++) {
            $start = $starts[$b]
            $data = ConvertTo-AerArray $Blocks[$b].Rows
            $row = if ($i -lt $data.Count) { $data[$i] } else { $null }
            if ($Blocks[$b].Kind -eq 'kv') {
                $map[$start] = New-AerCell (Get-AerValue $row 'Item' '') 'dashTableCell'
                $map[$start + 1] = New-AerCell (Get-AerValue $row 'Count' '') 'dashTableNumber'
                $map[$start + 2] = New-AerCell '' 'dashTableCell'
                $map[$start + 3] = New-AerCell '' 'dashTableCell'
            } else {
                $map[$start] = New-AerCell (Get-AerValue $row 'Item' '') 'dashTableCell'
                $map[$start + 1] = New-AerCell (Get-AerValue $row 'Count' '') 'dashTableNumber'
                $map[$start + 2] = New-AerCell (Get-AerValue $row 'Pct' '') 'dashTablePercent'
                $map[$start + 3] = New-AerCell (Get-AerValue $row 'Bar' '') 'dashBar'
            }
        }
        $Rows.Add((New-AerDashboardWideRow $map))
    }
}

function New-AerDashboardWorkbookSheet {
    param($ReportData)

    $meta = Get-AerValue $ReportData 'metadata'
    $metrics = @{}
    foreach ($m in (Get-AerExecutiveMetrics $ReportData)) { $metrics[$m.Metric] = $m }
    $inv = Get-AerValue $ReportData 'inventory'
    $vm = Get-AerValue $ReportData 'virtualMachines'
    $vmss = Get-AerValue $ReportData 'virtualMachineScaleSets'
    $db = Get-AerValue $ReportData 'databases'
    $apps = Get-AerValue $ReportData 'applications'
    $adv = Get-AerValue $ReportData 'advisor'
    $sec = Get-AerValue $ReportData 'security'
    $cost = Get-AerValue $ReportData 'cost'
    $diag = Get-AerValue $ReportData 'diagnosticSettings'
    $def = Get-AerValue $ReportData 'defender'
    $errors = ConvertTo-AerArray (Get-AerValue $ReportData 'collectionErrors')
    $rows = [System.Collections.Generic.List[object]]::new()

    $vms = ConvertTo-AerArray (Get-AerValue $vm 'VirtualMachines')
    $scaleSets = ConvertTo-AerArray (Get-AerValue $vmss 'ScaleSets')
    $regions = ConvertTo-AerArray (Get-AerValue $inv 'ByRegion')
    $subs = ConvertTo-AerArray (Get-AerValue $inv 'BySubscription')
    $domains = Get-AerResourceDomainRows -ReportData $ReportData
    $storageAccounts = Get-AerResourceTypeCount -ReportData $ReportData -Predicate { param($type) $type -match 'microsoft\.storage/storageaccounts' }
    $vmTotal = [int](Get-AerValue $vm 'TotalVMs' 0) + [int](Get-AerValue $vmss 'TotalInstances' 0)
    $findings = [int](Get-AerValue $sec 'TotalGaps' 0) + [int](Get-AerValue $cost 'TotalWastedResources' 0)
    $highFindings = [int]((ConvertTo-AerArray (Get-AerValue $sec 'Items') | Where-Object { "$(Get-AerValue $_ 'Severity')" -match 'Critical|High' } | Measure-Object Count -Sum).Sum ?? 0)
    $highFindings += @(ConvertTo-AerArray (Get-AerValue $def 'Recommendations') | Where-Object { $_.Status -eq 'Unhealthy' -and $_.RiskLevel -in 'Critical', 'High' }).Count
    $diagPct = Get-AerValue (Get-AerValue $diag 'Summary') 'Percent' $null

    $kpis = @(
        foreach ($name in 'Well-Architected Score', 'Cost in 30 days', 'Possible saving per month', 'Tag compliance') { [pscustomobject]@{ Label=$name; Value=$metrics[$name].Value; Hint=$metrics[$name].Signal } }
        [pscustomobject]@{ Label='Subscriptions'; Value=Get-AerValue $inv 'Subscriptions' 0; Hint='Azure subscriptions in scope' },
        [pscustomobject]@{ Label='Resources'; Value=Get-AerValue $inv 'TotalResources' 0; Hint='Total discovered Azure resources' },
        [pscustomobject]@{ Label='Resource Groups'; Value=Get-AerValue $inv 'TotalResourceGroups' 0; Hint='Distinct resource groups' },
        [pscustomobject]@{ Label='Regions'; Value=$regions.Count; Hint='Azure regions in use' },
        [pscustomobject]@{ Label='Virtual Machines'; Value=$vmTotal; Hint='VM, VMSS and Arc resource signal' },
        [pscustomobject]@{ Label='vCPU'; Value=Get-AerValue $vm 'TotalvCores' 0; Hint='Estimated compute cores' },
        [pscustomobject]@{ Label='Memory GB'; Value=Get-AerValue $vm 'TotalMemoryGB' 0; Hint='Estimated VM memory' },
        [pscustomobject]@{ Label='Disk GB'; Value=Get-AerValue $vm 'TotalDiskGB' 0; Hint='OS and data disk signal' },
        [pscustomobject]@{ Label='Storage Accounts'; Value=$storageAccounts; Hint='Storage account resources' },
        [pscustomobject]@{ Label='Databases'; Value=Get-AerValue $db 'TotalServices' 0; Hint='Database-related services' },
        [pscustomobject]@{ Label='Applications'; Value=Get-AerValue $apps 'TotalServices' 0; Hint='PaaS/application resources' },
        [pscustomobject]@{ Label='Advisor'; Value=Get-AerValue $adv 'TotalRecommendations' 0; Hint='Azure Advisor recommendations' },
        [pscustomobject]@{ Label='High Advisor'; Value=Get-AerValue $adv 'HighImpactCount' 0; Hint='High impact Advisor items' },
        [pscustomobject]@{ Label='Findings'; Value=$findings; Hint='Security and cost findings' },
        [pscustomobject]@{ Label='High Findings'; Value=$highFindings; Hint='Critical and high risk signal' },
        [pscustomobject]@{ Label='Diag Coverage'; Value=$(if ($null -ne $diagPct) { "$diagPct%" } else { 'N/A' }); Hint='Diagnostic settings coverage' }
    )
    $sources = @{
        'Subscriptions' = $inv; 'Resources' = $inv; 'Resource Groups' = $inv; 'Regions' = $inv; 'Storage Accounts' = $inv
        'Virtual Machines' = ($vm ?? $vmss); 'vCPU' = $vm; 'Memory GB' = $vm; 'Disk GB' = $vm; 'Databases' = $db; 'Applications' = $apps
        'Advisor' = $adv; 'High Advisor' = $adv; 'Findings' = ($sec ?? $cost); 'High Findings' = ($sec ?? $def); 'Diag Coverage' = $diag
    }
    foreach ($kpi in $kpis) { if ($sources.ContainsKey($kpi.Label) -and $null -eq $sources[$kpi.Label]) { $kpi.Value = 'n/a'; $kpi.Hint = 'Not collected in this run' } }

    $metaLine = "$(Get-AerText 'Generated') $(Get-AerValue $meta 'GeneratedAt') | $(Get-AerText 'Tenant'): $(Get-AerValue $meta 'TenantDomain') | $(Get-AerText 'Account'): $(Get-AerValue $meta 'Account') | $(Get-AerText 'Collection errors'): $($errors.Count)"
    $rows.Add((New-AerDashboardWideRow @{ 1 = New-AerCell (Get-AerText 'Azure Estate Dashboard') 'dashTitle' } -DefaultStyle 'dashTitle'))
    $rows.Add((New-AerDashboardWideRow @{ 1 = New-AerCell '' 'dashTitle' } -DefaultStyle 'dashTitle'))
    $rows.Add((New-AerDashboardWideRow @{ 1 = New-AerCell $metaLine 'dashMeta' } -DefaultStyle 'dashMeta'))
    $rows.Add((New-AerDashboardWideRow @{ 1 = New-AerCell '' 'dashMeta' } -DefaultStyle 'dashMeta'))
    $rows.Add((New-AerDashboardWideRow @{}))

    $cardStarts = @(1, 5, 9, 13)
    for ($rowGroup = 0; $rowGroup -lt 5; $rowGroup++) {
        $titleMap = @{}
        $valueMap = @{}
        $hintMap = @{}
        for ($colGroup = 0; $colGroup -lt 4; $colGroup++) {
            $idx = ($rowGroup * 4) + $colGroup
            $start = $cardStarts[$colGroup]
            $kpi = $kpis[$idx]
            Set-AerDashboardSpan -Map $titleMap -Start $start -End ($start + 3) -Style 'dashCardTitle' -Value (Get-AerText $kpi.Label)
            Set-AerDashboardSpan -Map $valueMap -Start $start -End ($start + 3) -Style 'dashCardValue' -Value $kpi.Value
            Set-AerDashboardSpan -Map $hintMap -Start $start -End ($start + 3) -Style 'dashCardHint' -Value (Get-AerText $kpi.Hint)
        }
        $rows.Add((New-AerDashboardWideRow $titleMap))
        $rows.Add((New-AerDashboardWideRow $valueMap))
        $rows.Add((New-AerDashboardWideRow $hintMap))
        if ($rowGroup -lt 4) { $rows.Add((New-AerDashboardWideRow @{})) }
    }

    $rows.Add((New-AerDashboardWideRow @{ 1 = New-AerCell (Get-AerText 'Azure Estate Distribution') 'dashSection' } -DefaultStyle 'dashSection'))
    $rows.Add((New-AerDashboardWideRow @{}))
    $distributionTitleMap = @{}
    Set-AerDashboardSpan -Map $distributionTitleMap -Start 1 -End 4 -Style 'dashTableTitle' -Value (Get-AerText 'Resources by Domain')
    Set-AerDashboardSpan -Map $distributionTitleMap -Start 6 -End 9 -Style 'dashTableTitle' -Value (Get-AerText 'Resources by Subscription')
    Set-AerDashboardSpan -Map $distributionTitleMap -Start 11 -End 14 -Style 'dashTableTitle' -Value (Get-AerText 'Resources by Region')
    $rows.Add((New-AerDashboardWideRow $distributionTitleMap))
    $rows.Add((New-AerDashboardWideRow @{
        1 = New-AerCell (Get-AerText 'Item') 'dashTableHeader'; 2 = New-AerCell (Get-AerText 'Count') 'dashTableHeader'; 3 = New-AerCell '%' 'dashTableHeader'; 4 = New-AerCell (Get-AerText 'Bar') 'dashTableHeader'
        6 = New-AerCell (Get-AerText 'Item') 'dashTableHeader'; 7 = New-AerCell (Get-AerText 'Count') 'dashTableHeader'; 8 = New-AerCell '%' 'dashTableHeader'; 9 = New-AerCell (Get-AerText 'Bar') 'dashTableHeader'
        11 = New-AerCell (Get-AerText 'Item') 'dashTableHeader'; 12 = New-AerCell (Get-AerText 'Count') 'dashTableHeader'; 13 = New-AerCell '%' 'dashTableHeader'; 14 = New-AerCell (Get-AerText 'Bar') 'dashTableHeader'
    }))

    $domainRows = @(New-AerDashboardDistributionRows -Rows $domains -Top 7)
    $subRows = @(New-AerDashboardDistributionRows -Rows $subs -Top 7)
    $regionRows = @(New-AerDashboardDistributionRows -Rows $regions -Top 7)
    for ($i = 0; $i -lt 7; $i++) {
        $d = if ($i -lt $domainRows.Count) { $domainRows[$i] } else { $null }
        $s = if ($i -lt $subRows.Count) { $subRows[$i] } else { $null }
        $r = if ($i -lt $regionRows.Count) { $regionRows[$i] } else { $null }
        $rows.Add((New-AerDashboardWideRow @{
            1 = New-AerCell (Get-AerValue $d 'Item' '') 'dashTableCell'; 2 = New-AerCell (Get-AerValue $d 'Count' '') 'dashTableNumber'; 3 = New-AerCell (Get-AerValue $d 'Pct' '') 'dashTablePercent'; 4 = New-AerCell (Get-AerValue $d 'Bar' '') 'dashBar'
            6 = New-AerCell (Get-AerValue $s 'Item' '') 'dashTableCell'; 7 = New-AerCell (Get-AerValue $s 'Count' '') 'dashTableNumber'; 8 = New-AerCell (Get-AerValue $s 'Pct' '') 'dashTablePercent'; 9 = New-AerCell (Get-AerValue $s 'Bar' '') 'dashBar'
            11 = New-AerCell (Get-AerValue $r 'Item' '') 'dashTableCell'; 12 = New-AerCell (Get-AerValue $r 'Count' '') 'dashTableNumber'; 13 = New-AerCell (Get-AerValue $r 'Pct' '') 'dashTablePercent'; 14 = New-AerCell (Get-AerValue $r 'Bar' '') 'dashBar'
        }))
    }

    $rows.Add((New-AerDashboardWideRow @{}))
    $rows.Add((New-AerDashboardWideRow @{ 1 = New-AerCell (Get-AerText 'Compute Dashboard') 'dashSection' } -DefaultStyle 'dashSection'))
    $rows.Add((New-AerDashboardWideRow @{}))

    $runningVms = @($vms | Where-Object { "$(Get-AerValue $_ 'Status')" -match 'running' }).Count
    $deallocatedVms = @($vms | Where-Object { "$(Get-AerValue $_ 'Status')" -match 'deallocated|stopped' }).Count
    $bootEnabled = @($vms | Where-Object { [bool](Get-AerValue $_ 'BootDiagnostics' $false) }).Count
    $publicIpVms = @($vms | Where-Object { -not [string]::IsNullOrWhiteSpace("$(Get-AerValue $_ 'PublicIp')") }).Count
    $computeTotals = New-AerDashboardKvRows @(
        [pscustomobject]@{ Item = 'VM resources'; Count = $vmTotal }
        [pscustomobject]@{ Item = 'Azure VMs'; Count = Get-AerValue $vm 'TotalVMs' 0 }
        [pscustomobject]@{ Item = 'VM Scale Sets'; Count = Get-AerValue $vmss 'TotalVMSS' 0 }
        [pscustomobject]@{ Item = 'VMSS instances'; Count = Get-AerValue $vmss 'TotalInstances' 0 }
        [pscustomobject]@{ Item = 'Total vCPU'; Count = Get-AerValue $vm 'TotalvCores' 0 }
        [pscustomobject]@{ Item = 'Total memory GB'; Count = Get-AerValue $vm 'TotalMemoryGB' 0 }
        [pscustomobject]@{ Item = 'Total disk GB'; Count = Get-AerValue $vm 'TotalDiskGB' 0 }
    )
    $operationalSignals = New-AerDashboardKvRows @(
        [pscustomobject]@{ Item = 'Boot diagnostics enabled'; Count = $bootEnabled }
        [pscustomobject]@{ Item = 'No boot diagnostics'; Count = [math]::Max(0, $vms.Count - $bootEnabled) }
        [pscustomobject]@{ Item = 'Public IP attached'; Count = $publicIpVms }
        [pscustomobject]@{ Item = 'Running VMs'; Count = $runningVms }
        [pscustomobject]@{ Item = 'Stopped/deallocated VMs'; Count = $deallocatedVms }
    )
    $vmssModeRows = @(Group-AerDashboardSumRows -Items $scaleSets -Key 'OrchestrationMode' -SumKey 'Capacity' -Top 7)

    Add-AerDashboardThreeBlocks -Rows $rows -Height 7 -Blocks @(
        [pscustomobject]@{ Title = 'Compute Totals'; Kind = 'kv'; Rows = $computeTotals }
        [pscustomobject]@{ Title = 'VMs by OS'; Kind = 'dist'; Rows = @(New-AerDashboardDistributionRows -Rows (Group-AerDashboardCountRows -Items $vms -Key 'Os' -Top 7) -Top 7) }
        [pscustomobject]@{ Title = 'VMs by SKU'; Kind = 'dist'; Rows = @(New-AerDashboardDistributionRows -Rows (Group-AerDashboardCountRows -Items $vms -Key 'Sku' -Top 7) -Top 7) }
    )
    $rows.Add((New-AerDashboardWideRow @{}))
    $rows.Add((New-AerDashboardWideRow @{}))
    Add-AerDashboardThreeBlocks -Rows $rows -Height 7 -Blocks @(
        [pscustomobject]@{ Title = 'VMs by Image'; Kind = 'dist'; Rows = @(New-AerDashboardDistributionRows -Rows (Group-AerDashboardCountRows -Items $vms -Key 'Image' -Top 7) -Top 7) }
        [pscustomobject]@{ Title = 'VMSS Mode'; Kind = 'dist'; Rows = @(New-AerDashboardDistributionRows -Rows $vmssModeRows -Top 7) }
        [pscustomobject]@{ Title = 'Operational Signals'; Kind = 'kv'; Rows = $operationalSignals }
    )

    $rowHeights = @(30, 26, 22, 22, 12, 18, 20, 22, 12, 18, 20, 22, 12, 18, 20, 22, 12, 18, 20, 22, 12, 18, 20, 22, 12, 18, 20, 18, 18, 18, 18, 18, 18, 18)
    while ($rowHeights.Count -lt $rows.Count) { $rowHeights += 18 }

    [pscustomobject]@{
        Name       = Get-AerText 'Dashboard'
        Rows       = $rows
        Merges     = @()
        AutoFilter = $null
        FreezeRow  = 0
        RowHeights = $rowHeights
        ColWidths  = @(24, 12, 10, 26, 3, 28, 12, 10, 26, 3, 28, 12, 10, 26, 3, 2)
    }
}

function Get-AerScoreRows {
    param($ReportData)

    $score = Get-AerValue $ReportData 'score'
    [pscustomobject]@{ Pillar = 'Overall'; Signal = 'Average of the pillars'; Score = $score.Overall; Change = $score.Change; Part = $null; Whole = $null }
    foreach ($pillar in @($score.Pillars)) {
        [pscustomobject]@{ Pillar = $pillar.Pillar; Signal = $(if ($null -eq $pillar.Score) { 'Not evaluated' } else { 'Average of the signals' }); Score = $pillar.Score; Change = $pillar.Change; Part = $null; Whole = $null }
        foreach ($s in @($score.Signals | Where-Object Pillar -eq $pillar.Pillar)) {
            [pscustomobject]@{ Pillar = $s.Pillar; Signal = $s.Label; Score = $s.Value; Change = $null; Part = $s.Part; Whole = $s.Whole }
        }
    }
}

# One row for each resource that has a finding, with the command that fixes it.
function Get-AerFixRows {
    param($ReportData)

    $risks = @{ Deletes = 'Deletes resources'; Irreversible = 'Cannot be undone'; Review = 'Can stop access or add cost'; Low = 'Low risk' }
    $row = { param($title, $resource, $command)
        if (-not $command) { return }
        $fix = $script:AerRemediation[$title]
        [pscustomobject]@{ Title = $title; Resource = "$(Get-AerFirstValue $resource @('Name', 'Policy'))"; SubscriptionName = "$(Get-AerValue $resource 'SubscriptionName')"; Risk = $risks[$fix.Risk]; Command = $command; Note = $fix.Note; HelpUrl = $fix.Url }
    }
    $each = { param($title, $resources) foreach ($r in @($resources | Where-Object { $_ })) { & $row $title $r (Get-AerFixCommand -Title $title -Resource $r) } }

    foreach ($section in 'cost', 'security') {
        foreach ($item in (ConvertTo-AerArray (Get-AerValue (Get-AerValue $ReportData $section) 'Items'))) { & $each $item.Title $item.Resources }
    }
    # The same rules as the page of the observability findings
    & $each 'Resources without diagnostic settings' (Get-AerValue (Get-AerValue $ReportData 'diagnosticSettings') 'Resources' | Where-Object { $_ -and -not $_.Enabled })
    & $each 'VM / Arc machines without Azure Monitor Agent' (Get-AerValue (Get-AerValue $ReportData 'dataCollection') 'Machines' | Where-Object { $_ -and -not $_.AmaInstalled } |
        Select-Object *, @{ N = 'Details'; E = { if ($_.Os) { "AzureMonitor$($_.Os)Agent" } } })
    $workspaces = Get-AerValue (Get-AerValue $ReportData 'obsInventory') 'Workspaces'
    & $each 'Log Analytics workspaces with retention under 30 days' ($workspaces | Where-Object { $_ -and $_.Retention -and $_.Retention -lt 30 })
    & $each 'Log Analytics workspaces without data export to storage' ($workspaces | Where-Object { $_ -and -not $_.ExportToStorage })
    & $each 'Resources that do not follow the tag rules' (Get-AerValue (Get-AerValue $ReportData 'tagCompliance') 'Resources')
    foreach ($item in @(Get-AerValue (Get-AerValue (Get-AerValue $ReportData 'policy') 'Remediation') 'Items' | Where-Object { $_ })) {
        & $row 'Policy remediation' $item "$(Get-AerValue $item 'Command')"
    }
}

# Excel accepts names of up to 31 characters, and does not accept two that differ only in upper and lower case.
function Get-AerSheetName {
    param([string] $Name, [System.Collections.Generic.HashSet[string]] $Used)

    $clean = ($Name -replace '[\[\]:*?/\\]', ' ' -replace '\s+', ' ').Trim(" '".ToCharArray())
    foreach ($end in @('', " - $(Get-AerText 'details')") + (2..99 | ForEach-Object { " $_" })) {
        $sheet = $clean.Substring(0, [math]::Min($clean.Length, 31 - $end.Length)).TrimEnd() + $end
        if ($Used.Add($sheet)) { return $sheet }
    }
}

# One sheet for each service, and one for each list that the network resources have, such as the rules of the NSGs.
function Add-AerServiceSheets {
    param($ReportData, [System.Collections.Generic.List[object]] $Sheets)

    $used = [System.Collections.Generic.HashSet[string]]::new([string[]]@($Sheets.Name), [System.StringComparer]::OrdinalIgnoreCase)
    foreach ($service in (ConvertTo-AerArray (Get-AerValue (Get-AerValue $ReportData 'services') 'Services'))) {
        $fields = @($service.Fields)
        $columns = @([pscustomobject]@{ Header = 'Name'; Width = 34; Key = 'Name' }, [pscustomobject]@{ Header = 'Subscription'; Width = 30; Key = 'SubscriptionName' },
            [pscustomobject]@{ Header = 'Resource Group'; Width = 26; Key = 'ResourceGroup' }, [pscustomobject]@{ Header = 'Region'; Width = 18; Key = 'Location' })
        for ($i = 0; $i -lt $fields.Count; $i++) { $columns += [pscustomobject]@{ Header = $fields[$i]; Width = 24; Key = "f$i"; Tr = $true } }
        $columns += [pscustomobject]@{ Header = 'Tags'; Width = 44; Key = 'Tags' }, [pscustomobject]@{ Header = 'Resource ID'; Width = 80; Key = 'Id' }

        $tables = [ordered]@{}
        $rows = foreach ($item in @($service.Items)) {
            $row = [ordered]@{ Name = $item.Name; SubscriptionName = $item.SubscriptionName; ResourceGroup = $item.ResourceGroup; Location = $item.Location; Tags = Format-AerExportValue $item.Tags; Id = $item.Id }
            foreach ($detail in @($item.Details)) { if ($detail) { $row["f$($fields.IndexOf($detail.label))"] = $detail.value } }
            [pscustomobject]$row
            if ($service.Type -notlike 'microsoft.network/*') { continue }
            foreach ($table in @($item.Tables)) {
                if (-not $table) { continue }
                if (-not $tables.Contains($table.Label)) { $tables[$table.Label] = [System.Collections.Generic.List[object]]::new() }
                foreach ($line in @($table.Rows)) { if ($line) { $tables[$table.Label].Add(($line | Select-Object @{ n = '_Owner'; e = { $item.Name } }, *)) } }
            }
        }
        $title = Get-AerText $service.Service
        $sheet = New-AerSimpleWorkbookSheet -Name $title -Title $service.Service -Subtitle 'Every resource of this service, with its properties.' -Columns $columns -Items @($rows)
        $sheet.Name = Get-AerSheetName $title $used
        $Sheets.Add($sheet)

        foreach ($label in $tables.Keys) {
            if (-not $tables[$label].Count) { continue }
            $columns = foreach ($name in $tables[$label][0].PSObject.Properties.Name) { [pscustomobject]@{ Header = $(if ($name -eq '_Owner') { $service.Service } else { $name }); Width = 26; Key = $name; Tr = $name -ne '_Owner' } }
            $sheet = New-AerSimpleWorkbookSheet -Name $label -Title "$title - $(Get-AerText $label)" -Columns @($columns) -Items @($tables[$label])
            $sheet.Name = Get-AerSheetName "$(Get-AerText $label) - $title" $used
            $Sheets.Add($sheet)
        }
    }
}

# Service Health, backup, quotas and reservations
function Add-AerOperationsSheets {
    param($ReportData, [System.Collections.Generic.List[object]] $Sheets)

    $column = { param($Header, $Key, $Width = 24, [switch] $Tr) $c = [ordered]@{ Header = $Header; Width = $Width; Key = $Key }; if ($Tr) { $c.Tr = $true }; [pscustomobject]$c }
    $name = & $column 'Name' 'Name' 34
    $where = @((& $column 'Resource Group' 'ResourceGroup' 26), (& $column 'Region' 'Location' 18), (& $column 'Subscription' 'SubscriptionName' 30))
    $list = { param($Section, $Key) ConvertTo-AerArray (Get-AerValue (Get-AerValue $ReportData $Section) $Key) }

    if (Get-AerValue $ReportData 'serviceHealth') {
        $events = & $list 'serviceHealth' 'Events' | Select-Object Type, Status, Title, TrackingId, Started, Ended, @{ n = 'Services'; e = { @($_.AzureServices) -join ', ' } }, @{ n = 'Regions'; e = { @($_.Regions) -join ', ' } }, @{ n = 'Subscriptions'; e = { @($_.Subscriptions) -join ', ' } }
        $Sheets.Add((New-AerSimpleWorkbookSheet -Name 'Service Health' -Title 'Service Health' -Subtitle 'Azure Service Health in the last 90 days.' -Items @($events) -Columns @(
            (& $column 'Title' 'Title' 60), (& $column 'Type' 'Type'), (& $column 'Status' 'Status' 14 -Tr), (& $column 'Services' 'Services' 34), (& $column 'Regions' 'Regions' 30)
            (& $column 'Start' 'Started' 18), (& $column 'End' 'Ended' 18), (& $column 'Tracking ID' 'TrackingId' 16), (& $column 'Subscriptions' 'Subscriptions' 50))))
        $Sheets.Add((New-AerSimpleWorkbookSheet -Name 'Retirements' -Title 'Retirements' -Items (& $list 'serviceHealth' 'Retirements') -Columns @(
            (& $column 'Retires on' 'RetiresOn' 14), (& $column 'Service' 'Service' 34), (& $column 'Recommendation' 'Problem' 60), (& $column 'Recommended action' 'Solution' 60), (& $column 'Impact' 'Impact' 12 -Tr)
            (& $column 'Resource' 'Resource' 34), (& $column 'Type' 'ResourceType' 40), (& $column 'Resource Group' 'ResourceGroup' 26), (& $column 'Subscription' 'SubscriptionName' 30), (& $column 'Resource ID' 'ResourceId' 80))))
        $Sheets.Add((New-AerSimpleWorkbookSheet -Name 'Support Requests' -Title 'Support Requests' -Items (& $list 'serviceHealth' 'Tickets') -Columns @(
            (& $column 'Request' 'Ticket' 20), (& $column 'Title' 'Title' 60), (& $column 'Service' 'Service' 34), (& $column 'Severity' 'Severity' 14 -Tr), (& $column 'Status' 'Status' 14 -Tr)
            (& $column 'Support plan' 'SupportPlan' 20), (& $column 'Created on' 'CreatedOn' 18), (& $column 'Last change' 'LastChange' 18), (& $column 'Subscription' 'SubscriptionName' 30))))
    }
    if (Get-AerValue $ReportData 'backup') {
        $Sheets.Add((New-AerSimpleWorkbookSheet -Name 'Backup' -Title 'Protected Items' -Items (& $list 'backup' 'Items') -Columns @(
            $name, (& $column 'Workload' 'Workload'), (& $column 'Vault' 'Vault' 30), (& $column 'Backup policy' 'BackupPolicy' 30), (& $column 'State' 'State' 22 -Tr), (& $column 'Health' 'Health' 18 -Tr)
            (& $column 'Last backup' 'LastStatus' 18 -Tr), (& $column 'Last recovery point' 'LastPoint' 20), (& $column 'Resource Group' 'ResourceGroup' 26), (& $column 'Subscription' 'SubscriptionName' 30))))
        if ($null -ne (Get-AerValue $ReportData.backup 'Unprotected')) {
            $Sheets.Add((New-AerSimpleWorkbookSheet -Name 'Unprotected Machines' -Title 'Virtual Machines without a Backup' -Items (& $list 'backup' 'Unprotected') -Columns (@($name) + $where + (& $column 'Resource ID' 'Id' 80))))
        }
    }
    if (Get-AerValue $ReportData 'capacity') {
        $Sheets.Add((New-AerSimpleWorkbookSheet -Name 'Quotas' -Title 'Compute Quotas in Use' -Items (& $list 'capacity' 'Quotas') -Columns @(
            (& $column 'Quota' 'Quota' 44), (& $column 'Region' 'Location' 18), (& $column 'Used' 'Used' 12), (& $column 'Limit' 'Limit' 12), (& $column '%' 'Percent' 10), (& $column 'Subscription' 'SubscriptionName' 30))))
        $Sheets.Add((New-AerSimpleWorkbookSheet -Name 'Reservations' -Title 'Recommended Reservations' -Items (& $list 'capacity' 'Reservations') -Columns @(
            (& $column 'SKU' 'Sku' 28), (& $column 'Type' 'ResourceType'), (& $column 'Region' 'Location' 18), (& $column 'Term' 'Term' 10), (& $column 'Quantity' 'Quantity' 12), (& $column 'Cost now' 'CostNow' 18)
            (& $column 'Cost reserved' 'CostReserved' 18), (& $column 'Saving' 'Savings' 18), (& $column 'Currency' 'Currency' 12), (& $column 'Period' 'LookBack' 16), (& $column 'Subscription' 'SubscriptionName' 30))))
    }
}

function New-AerWorkbookSheets {
    param($ReportData)

    $inv = Get-AerValue $ReportData 'inventory'
    $sec = Get-AerValue $ReportData 'security'
    $cost = Get-AerValue $ReportData 'cost'
    $adv = Get-AerValue $ReportData 'advisor'
    $vm = Get-AerValue $ReportData 'virtualMachines'
    $db = Get-AerValue $ReportData 'relationalDatabases'
    $dataServices = Get-AerValue $ReportData 'dataServices'
    $appServices = Get-AerValue $ReportData 'applicationServices'
    $pol = Get-AerValue $ReportData 'policy'
    $def = Get-AerValue $ReportData 'defender'
    $errors = ConvertTo-AerArray (Get-AerValue $ReportData 'collectionErrors')

    $spend = Get-AerValue $ReportData 'spend'
    $tags = Get-AerValue $ReportData 'tagCompliance'
    $costUnit = if ($spend) { " ($(Get-AerValue $spend 'Currency'))" } else { '' }

    $sheets = [System.Collections.Generic.List[object]]::new()
    $sheets.Add((New-AerDashboardWorkbookSheet -ReportData $ReportData))

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Executive Summary' -Title 'Executive Summary' -Subtitle 'Business-readable metrics and recommended action areas.' -Columns @(
        [pscustomobject]@{ Header = 'Metric'; Width = 28; Key = 'Metric'; Tr = $true },
        [pscustomobject]@{ Header = 'Value'; Width = 16; Key = 'Value' },
        [pscustomobject]@{ Header = 'Signal'; Width = 28; Key = 'Signal'; Tr = $true }
    ) -Items (Get-AerExecutiveMetrics $ReportData)))

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Executive Signals' -Title 'Executive Signals' -Subtitle 'Prioritized signals for leadership and action owners.' -Columns @(
        [pscustomobject]@{ Header = 'Area'; Width = 20; Key = 'Area'; Tr = $true },
        [pscustomobject]@{ Header = 'Signal'; Width = 30; Key = 'Signal'; Tr = $true },
        [pscustomobject]@{ Header = 'Status'; Width = 18; Key = 'Status'; Tr = $true },
        [pscustomobject]@{ Header = 'Recommended Action'; Width = 54; Key = 'Action'; Tr = $true }
    ) -Items (Get-AerExecutiveSignals $ReportData)))

    if (Get-AerValue $ReportData 'score') {
        $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Well-Architected Score' -Title 'Well-Architected Score' -Subtitle 'Each pillar is the average of its signals, from 0 to 100.' -Columns @(
            [pscustomobject]@{ Header = 'Pillar'; Width = 28; Key = 'Pillar'; Tr = $true },
            [pscustomobject]@{ Header = 'Signal'; Width = 48; Key = 'Signal'; Tr = $true },
            [pscustomobject]@{ Header = 'Score'; Width = 12; Key = 'Score' },
            [pscustomobject]@{ Header = 'Change'; Width = 12; Key = 'Change' },
            [pscustomobject]@{ Header = 'Measured'; Width = 18; Key = 'Part' },
            [pscustomobject]@{ Header = 'Total'; Width = 18; Key = 'Whole' }
        ) -Items (Get-AerScoreRows $ReportData)))
    }

    if ($spend) {
        $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Cost by Subscription' -Title 'Cost by Subscription' -Subtitle "$(Get-AerText 'What Azure billed from') $(Get-AerValue $spend 'PeriodStart') $(Get-AerText 'to') $(Get-AerValue $spend 'PeriodEnd')" -Columns @(
            [pscustomobject]@{ Header = 'Subscription'; Width = 30; Key = 'SubscriptionName' },
            [pscustomobject]@{ Header = "$(Get-AerText 'Cost')$costUnit"; Width = 18; Key = 'Cost' },
            [pscustomobject]@{ Header = '%'; Width = 10; Key = 'Percent' },
            [pscustomobject]@{ Header = 'Subscription ID'; Width = 42; Key = 'SubscriptionId' }
        ) -Items (ConvertTo-AerArray (Get-AerValue $spend 'Subscriptions'))))
        $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Cost by Service' -Title 'Cost by Service' -Subtitle 'Cost of each Azure service in the same period.' -Columns @(
            [pscustomobject]@{ Header = 'Service'; Width = 40; Key = 'Service' },
            [pscustomobject]@{ Header = "$(Get-AerText 'Cost')$costUnit"; Width = 18; Key = 'Cost' }
        ) -Items (ConvertTo-AerArray (Get-AerValue $spend 'Services'))))
        $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Cost by Resource' -Title 'Cost by Resource' -Subtitle 'The resources with the highest cost, up to 500.' -Columns @(
            [pscustomobject]@{ Header = 'Name'; Width = 34; Key = 'Name' },
            [pscustomobject]@{ Header = "$(Get-AerText 'Cost')$costUnit"; Width = 18; Key = 'Cost' },
            [pscustomobject]@{ Header = 'Service'; Width = 30; Key = 'Service' },
            [pscustomobject]@{ Header = 'Type'; Width = 40; Key = 'Type' },
            [pscustomobject]@{ Header = 'Resource Group'; Width = 26; Key = 'ResourceGroup' },
            [pscustomobject]@{ Header = 'Subscription'; Width = 30; Key = 'SubscriptionName' },
            [pscustomobject]@{ Header = 'Resource ID'; Width = 80; Key = 'Id' }
        ) -Items (ConvertTo-AerArray (Get-AerValue $spend 'Resources'))))
    }

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Technical Inventory' -Title 'Technical Inventory' -Subtitle 'Raw Azure Resource Graph inventory with resource identifiers.' -Columns @(
        [pscustomobject]@{ Header = 'Subscription'; Width = 30; Expression = { param($r) Get-AerSubscriptionName -ReportData $ReportData -SubscriptionId (Get-AerFirstValue $r @('subscriptionId', 'SubscriptionId')) } },
        [pscustomobject]@{ Header = 'Resource Group'; Width = 26; Expression = { param($r) Get-AerFirstValue $r @('resourceGroup', 'ResourceGroup') } },
        [pscustomobject]@{ Header = 'Name'; Width = 34; Expression = { param($r) Get-AerFirstValue $r @('name', 'Name') } },
        [pscustomobject]@{ Header = 'Type'; Width = 40; Expression = { param($r) Get-AerFirstValue $r @('type', 'Type') } },
        [pscustomobject]@{ Header = 'Region'; Width = 18; Expression = { param($r) Get-AerFirstValue $r @('location', 'Location') } },
        [pscustomobject]@{ Header = 'State'; Width = 18; Expression = { param($r) Get-AerFirstValue $r @('provisioningState', 'ProvisioningState', 'status', 'Status') } },
        [pscustomobject]@{ Header = 'Tags'; Width = 44; Expression = { param($r) Format-AerExportValue (Get-AerFirstValue $r @('tags', 'Tags')) } },
        [pscustomobject]@{ Header = 'Resource ID'; Width = 80; Expression = { param($r) Get-AerFirstValue $r @('id', 'Id') } }
    ) -Items (ConvertTo-AerArray (Get-AerValue $inv 'ResourceList'))))

    $changes = Get-AerValue $ReportData 'changes'
    if ($changes) {
        $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Changes' -Title 'Changes' -Subtitle "$(Get-AerText 'Resources added, removed or changed since') $(Get-AerValue $changes 'PreviousGeneratedAt')." -Columns @(
            [pscustomobject]@{ Header = 'Change'; Width = 14; Key = 'Change'; Tr = $true },
            [pscustomobject]@{ Header = 'Name'; Width = 34; Key = 'Name' },
            [pscustomobject]@{ Header = 'Type'; Width = 40; Key = 'Type' },
            [pscustomobject]@{ Header = 'What changed'; Width = 44; Key = 'Difference' },
            [pscustomobject]@{ Header = 'Resource Group'; Width = 26; Key = 'ResourceGroup' },
            [pscustomobject]@{ Header = 'Subscription'; Width = 30; Key = 'SubscriptionName' },
            [pscustomobject]@{ Header = 'Region'; Width = 18; Key = 'Location' },
            [pscustomobject]@{ Header = 'Resource ID'; Width = 80; Key = 'Id' }
        ) -Items (ConvertTo-AerArray (Get-AerValue $changes 'Resources'))))
    }

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Security Findings' -Title 'Security Findings' -Subtitle 'General security gaps with affected resource samples.' -Columns @(
        [pscustomobject]@{ Header = 'Severity'; Width = 14; Key = 'Severity'; Tr = $true },
        [pscustomobject]@{ Header = 'Finding'; Width = 48; Key = 'Title'; Tr = $true },
        [pscustomobject]@{ Header = 'Affected Type'; Width = 34; Expression = { param($r) Get-AerFindingAffectedType $r } },
        [pscustomobject]@{ Header = 'Affected Resources'; Width = 18; Key = 'Count' },
        [pscustomobject]@{ Header = 'Resource Samples'; Width = 80; Expression = { param($r) Limit-AerText (Format-AerExportValue (Get-AerValue $r 'Resources')) 220 } }
    ) -Items (ConvertTo-AerArray (Get-AerValue $sec 'Items'))))

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Cost Findings' -Title 'Cost Findings' -Subtitle 'Cost waste opportunities and impacted resources.' -Columns @(
        [pscustomobject]@{ Header = 'Finding'; Width = 48; Key = 'Title'; Tr = $true },
        [pscustomobject]@{ Header = 'Reason'; Width = 44; Key = 'Note'; Tr = $true },
        [pscustomobject]@{ Header = 'Affected Type'; Width = 34; Expression = { param($r) Get-AerFindingAffectedType $r } },
        [pscustomobject]@{ Header = 'Affected Resources'; Width = 18; Key = 'Count' },
        [pscustomobject]@{ Header = "$(Get-AerText 'Saving per Month')$costUnit"; Width = 24; Key = 'MonthlySavings' },
        [pscustomobject]@{ Header = 'Resource Samples'; Width = 80; Expression = { param($r) Limit-AerText (Format-AerExportValue (Get-AerValue $r 'Resources')) 220 } }
    ) -Items (ConvertTo-AerArray (Get-AerValue $cost 'Items'))))

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Fix Commands' -Title 'Fix Commands' -Subtitle 'Azure CLI commands for each finding. AER runs none of them. Review each command before you run it.' -Columns @(
        [pscustomobject]@{ Header = 'Finding'; Width = 48; Key = 'Title'; Tr = $true },
        [pscustomobject]@{ Header = 'Resource'; Width = 34; Key = 'Resource' },
        [pscustomobject]@{ Header = 'Subscription'; Width = 30; Key = 'SubscriptionName' },
        [pscustomobject]@{ Header = 'Risk'; Width = 26; Key = 'Risk'; Tr = $true },
        [pscustomobject]@{ Header = 'Command'; Width = 110; Key = 'Command' },
        [pscustomobject]@{ Header = 'Note'; Width = 80; Key = 'Note'; Tr = $true },
        [pscustomobject]@{ Header = 'Documentation'; Width = 60; Key = 'HelpUrl' }
    ) -Items (Get-AerFixRows $ReportData)))

    if ($tags -and (Get-AerValue $tags 'HasRules')) {
        $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Tag Compliance' -Title 'Tag Compliance' -Subtitle 'Resources that do not follow the tag rules' -Columns @(
            [pscustomobject]@{ Header = 'Name'; Width = 34; Key = 'Name' },
            [pscustomobject]@{ Header = 'Type'; Width = 40; Key = 'Type' },
            [pscustomobject]@{ Header = 'Missing tags'; Width = 36; Key = 'MissingTags' },
            [pscustomobject]@{ Header = 'Values not accepted'; Width = 36; Expression = { param($r) @(Get-AerValue $r 'InvalidTags' | Where-Object { $_ } | ForEach-Object { "$($_.TagName)=$($_.TagValue)" }) -join '; ' } },
            [pscustomobject]@{ Header = 'Resource Group'; Width = 26; Key = 'ResourceGroup' },
            [pscustomobject]@{ Header = 'Subscription'; Width = 30; Key = 'SubscriptionName' },
            [pscustomobject]@{ Header = 'Resource ID'; Width = 80; Key = 'Id' }
        ) -Items (ConvertTo-AerArray (Get-AerValue $tags 'Resources'))))
    }

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Advisor' -Title 'Azure Advisor' -Subtitle 'Advisor recommendations by category, impact and target resource.' -Columns @(
        [pscustomobject]@{ Header = 'Category'; Width = 20; Key = 'Category'; Tr = $true },
        [pscustomobject]@{ Header = 'Impact'; Width = 14; Key = 'Impact'; Tr = $true },
        [pscustomobject]@{ Header = 'Recommendation'; Width = 60; Expression = { param($r) Get-AerAdvisorRecommendationText $r } },
        [pscustomobject]@{ Header = 'Resource'; Width = 34; Expression = { param($r) Get-AerAdvisorResourceName $r } },
        [pscustomobject]@{ Header = 'Resource Type'; Width = 34; Key = 'ResourceType' },
        [pscustomobject]@{ Header = 'Saving per Month'; Width = 22; Expression = { param($r) Format-AerMoney (Get-AerValue $r 'MonthlySavings') "$(Get-AerValue $r 'Currency')" } },
        [pscustomobject]@{ Header = 'Subscription'; Width = 28; Expression = { param($r) Get-AerAdvisorSubscriptionName -ReportData $ReportData -Recommendation $r } },
        [pscustomobject]@{ Header = 'Resource Group'; Width = 26; Expression = { param($r) Get-AerAdvisorResourceGroup $r } },
        [pscustomobject]@{ Header = 'Resource ID'; Width = 78; Key = 'ResourceId' }
    ) -Items (ConvertTo-AerArray (Get-AerValue $adv 'Recommendations'))))

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Compute' -Title 'Compute' -Subtitle 'Virtual machine inventory with sizing and operational state.' -Columns @(
        [pscustomobject]@{ Header = 'Subscription'; Width = 30; Key = 'SubscriptionName' },
        [pscustomobject]@{ Header = 'Resource Group'; Width = 24; Key = 'ResourceGroup' },
        [pscustomobject]@{ Header = 'Name'; Width = 30; Key = 'Name' },
        [pscustomobject]@{ Header = 'OS'; Width = 12; Key = 'Os' },
        [pscustomobject]@{ Header = 'Region'; Width = 16; Key = 'Location' },
        [pscustomobject]@{ Header = 'SKU'; Width = 22; Key = 'Sku' },
        [pscustomobject]@{ Header = 'Status'; Width = 16; Key = 'Status'; Tr = $true },
        [pscustomobject]@{ Header = 'vCores'; Width = 12; Key = 'VCores' },
        [pscustomobject]@{ Header = 'Memory GB'; Width = 14; Key = 'MemoryGB' },
        [pscustomobject]@{ Header = 'Disk GB'; Width = 14; Key = 'DiskGB' },
        [pscustomobject]@{ Header = 'Public IP'; Width = 18; Key = 'PublicIp' },
        [pscustomobject]@{ Header = 'Resource ID'; Width = 80; Key = 'Id' }
    ) -Items (ConvertTo-AerArray (Get-AerValue $vm 'VirtualMachines'))))

    $dataRows = [System.Collections.Generic.List[object]]::new()
    foreach ($r in (ConvertTo-AerArray (Get-AerValue $db 'Services'))) {
        $dataRows.Add([pscustomobject]@{
            Family = 'Relational'; Type = Get-AerFirstValue $r @('Type'); Name = Get-AerFirstValue $r @('Name')
            SubscriptionName = Get-AerFirstValue $r @('SubscriptionName'); ResourceGroup = Get-AerFirstValue $r @('ResourceGroup')
            Location = Get-AerFirstValue $r @('Location'); Status = Get-AerFirstValue $r @('Status'); Details = Format-AerExportValue $r; Id = Get-AerFirstValue $r @('Id')
        })
    }
    foreach ($r in (Get-AerServiceRows -Container $dataServices)) { $dataRows.Add($r) }
    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Data Services' -Title 'Data Services' -Subtitle 'Relational, NoSQL, cache, analytics and storage services.' -Columns @(
        [pscustomobject]@{ Header = 'Family'; Width = 18; Key = 'Family'; Tr = $true },
        [pscustomobject]@{ Header = 'Type'; Width = 32; Key = 'Type' },
        [pscustomobject]@{ Header = 'Name'; Width = 32; Key = 'Name' },
        [pscustomobject]@{ Header = 'Subscription'; Width = 30; Key = 'SubscriptionName' },
        [pscustomobject]@{ Header = 'Resource Group'; Width = 24; Key = 'ResourceGroup' },
        [pscustomobject]@{ Header = 'Region'; Width = 16; Key = 'Location' },
        [pscustomobject]@{ Header = 'Status'; Width = 16; Key = 'Status'; Tr = $true },
        [pscustomobject]@{ Header = 'Details'; Width = 80; Key = 'Details' },
        [pscustomobject]@{ Header = 'Resource ID'; Width = 80; Key = 'Id' }
    ) -Items @($dataRows)))

    $appRows = Get-AerServiceRows -Container $appServices
    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Application Services' -Title 'Application Services' -Subtitle 'Web, function, container, integration and AKS services.' -Columns @(
        [pscustomobject]@{ Header = 'Family'; Width = 18; Key = 'Family'; Tr = $true },
        [pscustomobject]@{ Header = 'Type'; Width = 32; Key = 'Type' },
        [pscustomobject]@{ Header = 'Name'; Width = 32; Key = 'Name' },
        [pscustomobject]@{ Header = 'Subscription'; Width = 30; Key = 'SubscriptionName' },
        [pscustomobject]@{ Header = 'Resource Group'; Width = 24; Key = 'ResourceGroup' },
        [pscustomobject]@{ Header = 'Region'; Width = 16; Key = 'Location' },
        [pscustomobject]@{ Header = 'Status'; Width = 16; Key = 'Status'; Tr = $true },
        [pscustomobject]@{ Header = 'Details'; Width = 80; Key = 'Details' },
        [pscustomobject]@{ Header = 'Resource ID'; Width = 80; Key = 'Id' }
    ) -Items @($appRows)))

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Policy' -Title 'Policy' -Subtitle 'Policy assignments, compliance and remediation context.' -Columns @(
        [pscustomobject]@{ Header = 'Name'; Width = 38; Key = 'Name' },
        [pscustomobject]@{ Header = 'Type'; Width = 16; Key = 'Type' },
        [pscustomobject]@{ Header = 'Compliance %'; Width = 16; Key = 'CompliancePercent' },
        [pscustomobject]@{ Header = 'Compliant'; Width = 14; Key = 'CompliantCount' },
        [pscustomobject]@{ Header = 'Non-compliant'; Width = 16; Key = 'NonCompliantCount' },
        [pscustomobject]@{ Header = 'Definition'; Width = 46; Key = 'Definition' },
        [pscustomobject]@{ Header = 'Scope'; Width = 70; Key = 'Scope' },
        [pscustomobject]@{ Header = 'Enforcement'; Width = 18; Key = 'EnforcementMode' }
    ) -Items (ConvertTo-AerArray (Get-AerValue $pol 'Items'))))

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Defender' -Title 'Defender for Cloud' -Subtitle 'Security posture recommendations and unhealthy assessments.' -Columns @(
        [pscustomobject]@{ Header = 'Risk'; Width = 16; Key = 'RiskLevel'; Tr = $true },
        [pscustomobject]@{ Header = 'Status'; Width = 18; Key = 'Status'; Tr = $true },
        [pscustomobject]@{ Header = 'Recommendation'; Width = 58; Key = 'Title' },
        [pscustomobject]@{ Header = 'Resource'; Width = 32; Key = 'Resource' },
        [pscustomobject]@{ Header = 'Scope'; Width = 40; Key = 'Scope' },
        [pscustomobject]@{ Header = 'Remediation'; Width = 74; Expression = { param($r) if ($r.Remediation) { [System.Net.WebUtility]::HtmlDecode(("$($r.Remediation)" -replace '<[^>]+>', ' ')).Trim() } } },
        [pscustomobject]@{ Header = 'Resource ID'; Width = 80; Key = 'ResourceId' }
    ) -Items (ConvertTo-AerArray (Get-AerValue $def 'Recommendations'))))

    Add-AerOperationsSheets -ReportData $ReportData -Sheets $sheets
    Add-AerServiceSheets -ReportData $ReportData -Sheets $sheets

    $sheets.Add((New-AerSimpleWorkbookSheet -Name 'Collection Errors' -Title 'Collection Errors' -Subtitle 'Collector failures captured during report generation.' -Columns @(
        [pscustomobject]@{ Header = 'Collector'; Width = 24; Key = 'Collector' },
        [pscustomobject]@{ Header = 'Message'; Width = 80; Key = 'Message' },
        [pscustomobject]@{ Header = 'Stack Trace'; Width = 90; Key = 'StackTrace' }
    ) -Items $errors))

    return @($sheets)
}

function Get-AerXlsxStylesXml {
    @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <numFmts count="2">
    <numFmt numFmtId="164" formatCode="#,##0"/>
    <numFmt numFmtId="165" formatCode="0%"/>
  </numFmts>
  <fonts count="17">
    <font><sz val="11"/><color rgb="FF2E3455"/><name val="Calibri"/></font>
    <font><b/><sz val="22"/><color rgb="FFFFFFFF"/><name val="Segoe UI"/></font>
    <font><sz val="10"/><color rgb="FF94A3B8"/><name val="Segoe UI"/></font>
    <font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Segoe UI"/></font>
    <font><b/><sz val="11"/><color rgb="FF0957F5"/><name val="Segoe UI"/></font>
    <font><b/><sz val="11"/><color rgb="FF15803D"/><name val="Segoe UI"/></font>
    <font><b/><sz val="11"/><color rgb="FFB45309"/><name val="Segoe UI"/></font>
    <font><b/><sz val="11"/><color rgb="FFB91C1C"/><name val="Segoe UI"/></font>
    <font><sz val="11"/><color rgb="FF2E3455"/><name val="Segoe UI"/></font>
    <font><b/><sz val="24"/><color rgb="FF4D9DFF"/><name val="Segoe UI"/></font>
    <font><b/><sz val="12"/><color rgb="FF0B1238"/><name val="Aptos"/></font>
    <font><sz val="9"/><color rgb="FF536179"/><name val="Aptos"/></font>
    <font><b/><sz val="10"/><color rgb="FF0B1238"/><name val="Aptos"/></font>
    <font><b/><sz val="10"/><color rgb="FF0B1238"/><name val="Aptos"/></font>
    <font><b/><sz val="11"/><color rgb="FF0957F5"/><name val="Aptos"/></font>
    <font><b/><sz val="10"/><color rgb="FF0957F5"/><name val="Aptos"/></font>
    <font><b/><sz val="10"/><color rgb="FF000000"/><name val="Aptos"/></font>
  </fonts>
  <fills count="15">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF0B1238"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF111A3A"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF2E3455"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF0957F5"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFDCFCE7"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFFEF3C7"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFFEE2E2"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF6B3FD4"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFF8FAFC"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFEAF2FB"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFDCE5F1"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFFFFFFF"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFD9EAFB"/><bgColor indexed="64"/></patternFill></fill>
  </fills>
  <borders count="2">
    <border><left/><right/><top/><bottom/><diagonal/></border>
    <border>
      <left style="thin"><color rgb="FFE2E8F0"/></left>
      <right style="thin"><color rgb="FFE2E8F0"/></right>
      <top style="thin"><color rgb="FFE2E8F0"/></top>
      <bottom style="thin"><color rgb="FFE2E8F0"/></bottom>
      <diagonal/>
    </border>
  </borders>
  <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
  <cellXfs count="28">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
    <xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFill="1" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="2" fillId="2" borderId="0" xfId="0" applyFill="1" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="3" fillId="5" borderId="0" xfId="0" applyFill="1" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="2" fillId="3" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="164" fontId="9" fillId="3" borderId="1" xfId="0" applyNumberFormat="1" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="0" fontId="3" fillId="4" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center" wrapText="1"/></xf>
    <xf numFmtId="0" fontId="8" fillId="10" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment vertical="top" wrapText="1"/></xf>
    <xf numFmtId="164" fontId="8" fillId="10" borderId="1" xfId="0" applyNumberFormat="1" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="top"/></xf>
    <xf numFmtId="0" fontId="5" fillId="6" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="0" fontId="6" fillId="7" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="0" fontId="7" fillId="8" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"/>
    <xf numFmtId="0" fontId="4" fillId="0" borderId="0" xfId="0" applyFont="1"/>
    <xf numFmtId="0" fontId="3" fillId="3" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="165" fontId="8" fillId="10" borderId="1" xfId="0" applyNumberFormat="1" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="top"/></xf>
    <xf numFmtId="0" fontId="10" fillId="11" borderId="0" xfId="0" applyFill="1" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="11" fillId="11" borderId="0" xfId="0" applyFill="1" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="12" fillId="12" borderId="0" xfId="0" applyFill="1" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="13" fillId="13" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="164" fontId="14" fillId="13" borderId="1" xfId="0" applyNumberFormat="1" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="11" fillId="13" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="12" fillId="14" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="16" fillId="13" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="8" fillId="13" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="164" fontId="8" fillId="13" borderId="1" xfId="0" applyNumberFormat="1" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="center"/></xf>
    <xf numFmtId="0" fontId="8" fillId="13" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="center"/></xf>
    <xf numFmtId="0" fontId="15" fillId="13" borderId="1" xfId="0" applyFill="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
  </cellXfs>
  <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
  <dxfs count="0"/>
  <tableStyles count="0" defaultTableStyle="TableStyleMedium2" defaultPivotStyle="PivotStyleMedium9"/>
</styleSheet>
'@
}

function ConvertTo-AerWorksheetXml {
    param($Sheet)

    $styleMap = @{
        default = 0; title = 1; subtitle = 2; section = 3; kpiLabel = 4; kpiValue = 5; header = 6; cell = 7
        number = 8; good = 9; warn = 10; bad = 11; muted = 12; accent = 13; card = 14; percent = 15
        dashTitle = 16; dashMeta = 17; dashSection = 18; dashCardTitle = 19; dashCardValue = 20; dashCardHint = 21
        dashTableTitle = 22; dashTableHeader = 23; dashTableCell = 24; dashTableNumber = 25; dashTablePercent = 26; dashBar = 27
    }
    $rows = @($Sheet.Rows)
    $maxCols = 1
    foreach ($row in $rows) { if (@($row).Count -gt $maxCols) { $maxCols = @($row).Count } }
    $lastCell = (ConvertTo-AerColumnLetter $maxCols) + [math]::Max(1, $rows.Count)

    $letters = @(for ($c = 1; $c -le $maxCols; $c++) { ConvertTo-AerColumnLetter $c })
    # The same words come again and again in a sheet, such as the text of a recommendation
    $known = [System.Collections.Generic.Dictionary[string, string]]::new([System.StringComparer]::Ordinal)

    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    [void]$sb.AppendLine('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">')
    [void]$sb.AppendLine("  <dimension ref=`"A1:$lastCell`"/>")
    if ($Sheet.FreezeRow -and $Sheet.FreezeRow -gt 0) {
        $topLeft = "A$($Sheet.FreezeRow + 1)"
        [void]$sb.AppendLine("  <sheetViews><sheetView workbookViewId=`"0`"><pane ySplit=`"$($Sheet.FreezeRow)`" topLeftCell=`"$topLeft`" activePane=`"bottomLeft`" state=`"frozen`"/></sheetView></sheetViews>")
    } else {
        [void]$sb.AppendLine('  <sheetViews><sheetView workbookViewId="0"/></sheetViews>')
    }
    [void]$sb.AppendLine('  <sheetFormatPr defaultRowHeight="18"/>')

    $widths = @($Sheet.ColWidths)
    if ($widths.Count -gt 0) {
        [void]$sb.AppendLine('  <cols>')
        for ($i = 0; $i -lt $widths.Count; $i++) {
            $w = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.##}', [double]$widths[$i])
            [void]$sb.AppendLine("    <col min=`"$($i + 1)`" max=`"$($i + 1)`" width=`"$w`" customWidth=`"1`"/>")
        }
        [void]$sb.AppendLine('  </cols>')
    }

    [void]$sb.AppendLine('  <sheetData>')
    $rowHeights = @($Sheet.RowHeights)
    for ($r = 0; $r -lt $rows.Count; $r++) {
        $row = $rows[$r]
        if ($row -isnot [object[]]) { $row = @($row) }
        $rowNum = $r + 1
        $height = if ($r -lt $rowHeights.Count -and $rowHeights[$r]) { [double]$rowHeights[$r] } elseif ($rowNum -eq 1) { 32 } elseif ($rowNum -eq 2) { 22 } elseif ($rowNum -eq 6) { 34 } else { 20 }
        [void]$sb.AppendLine("    <row r=`"$rowNum`" ht=`"$height`" customHeight=`"1`">")
        for ($c = 0; $c -lt $row.Count; $c++) {
            $cell = $row[$c]
            if ($null -eq $cell) { continue }
            $styleId = 7
            $value = $cell
            if ($cell -isnot [string] -and $cell -isnot [ValueType] -and $cell.PSObject.Properties['Value'] -and $cell.PSObject.Properties['Style']) {
                $value = $cell.Value
                if ($cell.Style -and $styleMap.ContainsKey($cell.Style)) { $styleId = $styleMap[$cell.Style] }
            } elseif ($cell -is [ValueType]) { $styleId = 8 }
            $column = $letters[$c]
            if ($value -isnot [string]) {
                if ($value -is [int] -or $value -is [long] -or $value -is [double] -or $value -is [decimal] -or $value -is [single] -or $value -is [int16] -or $value -is [byte]) {
                    [void]$sb.Append("      <c r=`"$column$rowNum`" s=`"$styleId`"><v>$([string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0}', $value))</v></c>`n")
                    continue
                }
                if ($styleId -eq 8) { $styleId = 7 }
                $value = "$(Format-AerExportValue $value)"
            }
            if ($value.Length -eq 0) { [void]$sb.Append("      <c r=`"$column$rowNum`" s=`"$styleId`"/>`n"); continue }
            $safe = $null
            if (-not $known.TryGetValue($value, [ref] $safe)) {
                $safe = ConvertTo-AerXmlText $value
                if ($known.Count -lt 50000) { $known[$value] = $safe }
            }
            [void]$sb.Append("      <c r=`"$column$rowNum`" s=`"$styleId`" t=`"inlineStr`"><is><t>$safe</t></is></c>`n")
        }
        [void]$sb.AppendLine('    </row>')
    }
    [void]$sb.AppendLine('  </sheetData>')

    if ($Sheet.AutoFilter) {
        [void]$sb.AppendLine("  <autoFilter ref=`"$($Sheet.AutoFilter)`"/>")
    }
    $merges = ConvertTo-AerArray $Sheet.Merges
    if ($merges.Count -gt 0) {
        [void]$sb.AppendLine("  <mergeCells count=`"$($merges.Count)`">")
        foreach ($merge in $merges) { [void]$sb.AppendLine("    <mergeCell ref=`"$merge`"/>") }
        [void]$sb.AppendLine('  </mergeCells>')
    }

    [void]$sb.AppendLine('</worksheet>')
    return $sb.ToString()
}

function Add-AerZipEntry {
    param(
        [System.IO.Compression.ZipArchive] $Zip,
        [string] $Name,
        [string] $Content
    )

    $entry = $Zip.CreateEntry($Name, [System.IO.Compression.CompressionLevel]::Optimal)
    $stream = $entry.Open()
    $writer = [System.IO.StreamWriter]::new($stream, [System.Text.UTF8Encoding]::new($false))
    try { $writer.Write($Content) }
    finally {
        $writer.Dispose()
        $stream.Dispose()
    }
}

function New-AerExcelReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $ReportData,
        [Parameter(Mandatory)] [string] $Path
    )

    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

    $sheets = @(New-AerWorkbookSheets -ReportData $ReportData)
    $dir = Split-Path -Parent $Path
    if ($dir) { $null = New-Item -ItemType Directory -Force -Path $dir }
    if (Test-Path -LiteralPath $Path) { Remove-Item -LiteralPath $Path -Force }

    $fs = [System.IO.File]::Open($Path, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
    $zip = [System.IO.Compression.ZipArchive]::new($fs, [System.IO.Compression.ZipArchiveMode]::Create, $false)
    try {
        $sheetOverrides = for ($i = 1; $i -le $sheets.Count; $i++) {
            "<Override PartName=`"/xl/worksheets/sheet$i.xml`" ContentType=`"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml`"/>"
        }
        Add-AerZipEntry $zip '[Content_Types].xml' @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>
  <Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
  $($sheetOverrides -join "`n  ")
</Types>
"@
        Add-AerZipEntry $zip '_rels/.rels' @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>
</Relationships>
'@
        $created = [datetime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
        Add-AerZipEntry $zip 'docProps/core.xml' @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <dc:title>Azure Estate Report</dc:title>
  <dc:creator>AER</dc:creator>
  <cp:lastModifiedBy>AER</cp:lastModifiedBy>
  <dcterms:created xsi:type="dcterms:W3CDTF">$created</dcterms:created>
  <dcterms:modified xsi:type="dcterms:W3CDTF">$created</dcterms:modified>
</cp:coreProperties>
"@
        $titlesOfParts = for ($i = 0; $i -lt $sheets.Count; $i++) {
            '<vt:lpstr>' + (ConvertTo-AerXmlText $sheets[$i].Name) + '</vt:lpstr>'
        }
        $titlesOfPartsXml = $titlesOfParts -join ''
        Add-AerZipEntry $zip 'docProps/app.xml' @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties" xmlns:vt="http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes">
  <Application>AER</Application>
  <DocSecurity>0</DocSecurity>
  <ScaleCrop>false</ScaleCrop>
  <HeadingPairs><vt:vector size="2" baseType="variant"><vt:variant><vt:lpstr>Worksheets</vt:lpstr></vt:variant><vt:variant><vt:i4>$($sheets.Count)</vt:i4></vt:variant></vt:vector></HeadingPairs>
  <TitlesOfParts><vt:vector size="$($sheets.Count)" baseType="lpstr">$titlesOfPartsXml</vt:vector></TitlesOfParts>
</Properties>
"@
        $sheetXml = for ($i = 0; $i -lt $sheets.Count; $i++) {
            "<sheet name=`"$(ConvertTo-AerXmlText $sheets[$i].Name)`" sheetId=`"$($i + 1)`" r:id=`"rId$($i + 1)`"/>"
        }
        Add-AerZipEntry $zip 'xl/workbook.xml' @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <bookViews><workbookView activeTab="0"/></bookViews>
  <sheets>
    $($sheetXml -join "`n    ")
  </sheets>
</workbook>
"@
        $rels = for ($i = 1; $i -le $sheets.Count; $i++) {
            "<Relationship Id=`"rId$i`" Type=`"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet`" Target=`"worksheets/sheet$i.xml`"/>"
        }
        Add-AerZipEntry $zip 'xl/_rels/workbook.xml.rels' @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  $($rels -join "`n  ")
  <Relationship Id="rId$($sheets.Count + 1)" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>
"@
        Add-AerZipEntry $zip 'xl/styles.xml' (Get-AerXlsxStylesXml)
        for ($i = 0; $i -lt $sheets.Count; $i++) {
            Write-Progress -Activity 'Generating the report files' -Status "Excel: $($sheets[$i].Name) ($($i + 1) of $($sheets.Count))" -PercentComplete (20 + 50 * $i / $sheets.Count)
            Add-AerZipEntry $zip "xl/worksheets/sheet$($i + 1).xml" (ConvertTo-AerWorksheetXml -Sheet $sheets[$i])
        }
    }
    finally {
        $zip.Dispose()
        $fs.Dispose()
    }

    return $Path
}

function ConvertTo-AerPdfText {
    param($Value)

    # The fonts of the PDF have the characters of Latin-1. Any other letter loses its accent, or becomes "?".
    $sb = [System.Text.StringBuilder]::new()
    foreach ($ch in "$(Format-AerExportValue $Value)".Normalize([System.Text.NormalizationForm]::FormC).ToCharArray()) {
        $code = [int]$ch
        if (($code -ge 32 -and $code -le 126) -or ($code -ge 161 -and $code -le 255)) { [void]$sb.Append($ch) }
        elseif ($code -in 8211, 8212) { [void]$sb.Append('-') }
        elseif ($code -in 8216, 8217) { [void]$sb.Append("'") }
        elseif ($code -in 8220, 8221) { [void]$sb.Append('"') }
        elseif ([char]::IsWhiteSpace($ch)) { [void]$sb.Append(' ') }
        elseif ($code -eq 8230) { [void]$sb.Append('...') }
        else {
            $base = if ([char]::IsSurrogate($ch)) { '?' } else { "$ch".Normalize([System.Text.NormalizationForm]::FormD)[0] }
            [void]$sb.Append($(if ([int][char]$base -le 126) { $base } else { '?' }))
        }
    }
    return $sb.ToString()
}

function Escape-AerPdfString {
    param($Value)

    return (ConvertTo-AerPdfText $Value).Replace('\', '\\').Replace('(', '\(').Replace(')', '\)')
}

function ConvertTo-AerPdfNumber {
    param([double] $Value)
    [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.###}', $Value)
}

function ConvertTo-AerRgbParts {
    param([string] $Hex)

    $h = $Hex.TrimStart('#')
    if ($h.Length -ne 6) { $h = '000000' }
    @(
        [Convert]::ToInt32($h.Substring(0, 2), 16) / 255
        [Convert]::ToInt32($h.Substring(2, 2), 16) / 255
        [Convert]::ToInt32($h.Substring(4, 2), 16) / 255
    )
}

function Add-AerPdfText {
    param(
        [System.Collections.Generic.List[string]] $Ops,
        [double] $X,
        [double] $Y,
        $Text,
        [double] $Size = 10,
        [string] $Font = 'F1',
        [string] $Color = '#2E3455',
        [int] $MaxChars = 120
    )

    $safe = ConvertTo-AerPdfText $Text
    if ($safe.Length -gt $MaxChars) { $safe = $safe.Substring(0, [math]::Max(0, $MaxChars - 3)).TrimEnd() + '...' }
    $escaped = Escape-AerPdfString $safe
    $rgb = ConvertTo-AerRgbParts $Color
    $Ops.Add(("{0} {1} {2} rg BT /{3} {4} Tf {5} {6} Td ({7}) Tj ET" -f
        (ConvertTo-AerPdfNumber $rgb[0]), (ConvertTo-AerPdfNumber $rgb[1]), (ConvertTo-AerPdfNumber $rgb[2]),
        $Font, (ConvertTo-AerPdfNumber $Size), (ConvertTo-AerPdfNumber $X), (ConvertTo-AerPdfNumber $Y), $escaped))
}

function Add-AerPdfRect {
    param(
        [System.Collections.Generic.List[string]] $Ops,
        [double] $X,
        [double] $Y,
        [double] $W,
        [double] $H,
        [string] $Fill = '#FFFFFF'
    )

    $rgb = ConvertTo-AerRgbParts $Fill
    $Ops.Add(("{0} {1} {2} rg {3} {4} {5} {6} re f" -f
        (ConvertTo-AerPdfNumber $rgb[0]), (ConvertTo-AerPdfNumber $rgb[1]), (ConvertTo-AerPdfNumber $rgb[2]),
        (ConvertTo-AerPdfNumber $X), (ConvertTo-AerPdfNumber $Y), (ConvertTo-AerPdfNumber $W), (ConvertTo-AerPdfNumber $H)))
}

function Add-AerPdfLine {
    param(
        [System.Collections.Generic.List[string]] $Ops,
        [double] $X1,
        [double] $Y1,
        [double] $X2,
        [double] $Y2,
        [string] $Color = '#CBD5E1',
        [double] $Width = 0.5
    )

    $rgb = ConvertTo-AerRgbParts $Color
    $Ops.Add(("{0} {1} {2} RG {3} w {4} {5} m {6} {7} l S" -f
        (ConvertTo-AerPdfNumber $rgb[0]), (ConvertTo-AerPdfNumber $rgb[1]), (ConvertTo-AerPdfNumber $rgb[2]),
        (ConvertTo-AerPdfNumber $Width), (ConvertTo-AerPdfNumber $X1), (ConvertTo-AerPdfNumber $Y1),
        (ConvertTo-AerPdfNumber $X2), (ConvertTo-AerPdfNumber $Y2)))
}

function New-AerPdfPage {
    param([scriptblock] $Build)

    $ops = [System.Collections.Generic.List[string]]::new()
    & $Build $ops
    return ($ops -join "`n")
}

function Add-AerPdfPageHeader {
    param(
        [System.Collections.Generic.List[string]] $Ops,
        [string] $Title,
        [string] $Subtitle
    )

    Add-AerPdfRect $Ops 0 548 842 47 '#0B1238'
    Add-AerPdfRect $Ops 0 544 842 4 '#0957F5'
    Add-AerPdfText $Ops 36 570 (Get-AerText $Title) 16 'F2' '#FFFFFF' 90
    Add-AerPdfText $Ops 36 555 $Subtitle 8.5 'F1' '#CBD5E1' 140
}

function Add-AerPdfTable {
    param(
        [System.Collections.Generic.List[string]] $Ops,
        [double] $X,
        [double] $Y,
        [object[]] $Columns,
        [object[]] $Rows,
        [int] $MaxRows = 22
    )

    $rowH = 17
    $headerH = 21
    $xCursor = $X
    Add-AerPdfRect $Ops $X ($Y - $headerH + 4) (@($Columns | Measure-Object Width -Sum).Sum) $headerH '#2E3455'
    foreach ($col in $Columns) {
        Add-AerPdfText $Ops ($xCursor + 5) ($Y - 10) (Get-AerText $col.Header) 8 'F2' '#FFFFFF' ([int]($col.Width / 4))
        $xCursor += [double]$col.Width
    }

    $yCursor = $Y - $headerH + 4
    $shown = @($Rows | Select-Object -First $MaxRows)
    for ($i = 0; $i -lt $shown.Count; $i++) {
        $row = $shown[$i]
        $yCursor -= $rowH
        Add-AerPdfRect $Ops $X $yCursor (@($Columns | Measure-Object Width -Sum).Sum) $rowH $(if ($i % 2 -eq 0) { '#FFFFFF' } else { '#F8FAFC' })
        Add-AerPdfLine $Ops $X $yCursor ($X + (@($Columns | Measure-Object Width -Sum).Sum)) $yCursor '#E2E8F0' 0.35
        $xCursor = $X
        foreach ($col in $Columns) {
            $value = if ($col.PSObject.Properties['Expression']) { & $col.Expression $row } else { Get-AerValue $row $col.Key }
            if ($value -is [string] -and $col.PSObject.Properties['Tr']) { $value = Get-AerText $value }
            Add-AerPdfText $Ops ($xCursor + 5) ($yCursor + 5) $value 7.5 'F1' '#2E3455' ([math]::Max(8, [int]($col.Width / 4.2)))
            $xCursor += [double]$col.Width
        }
    }
}

function New-AerPdfTablePages {
    param(
        [string] $Title,
        [string] $Subtitle,
        [object[]] $Columns,
        [object[]] $Rows,
        [int] $RowsPerPage = 24,
        [int] $MaxRows = 1000
    )

    $pages = [System.Collections.Generic.List[string]]::new()
    $data = @(ConvertTo-AerArray $Rows | Select-Object -First $MaxRows)
    $chunks = [math]::Max(1, [math]::Ceiling($data.Count / $RowsPerPage))
    for ($p = 0; $p -lt $chunks; $p++) {
        $start = $p * $RowsPerPage
        $slice = @($data | Select-Object -Skip $start -First $RowsPerPage)
        $pageNo = $p + 1
        $pages.Add((New-AerPdfPage {
            param($ops)
            Add-AerPdfRect $ops 0 0 842 595 '#F8FAFC'
            Add-AerPdfPageHeader $ops $Title ("$(Get-AerText $Subtitle) · $(Get-AerText 'page') $pageNo $(Get-AerText 'of') $chunks")
            Add-AerPdfTable $ops 36 515 $Columns $slice $RowsPerPage
            $rowsText = if ($data.Count) { "$(Get-AerText 'Rows') $($start + 1)-$($start + $slice.Count) $(Get-AerText 'of') $($data.Count)" } else { Get-AerText 'No rows' }
            Add-AerPdfText $ops 36 22 "AER export · $rowsText" 8 'F1' '#536179' 120
        }))
    }
    return @($pages)
}

function Add-AerPdfPageSet {
    param(
        [System.Collections.Generic.List[string]] $Pages,
        $PageSet
    )

    foreach ($page in @($PageSet)) {
        $Pages.Add([string]$page)
    }
}

function New-AerPdfReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $ReportData,
        [Parameter(Mandatory)] [string] $Path
    )

    $dir = Split-Path -Parent $Path
    if ($dir) { $null = New-Item -ItemType Directory -Force -Path $dir }
    if (Test-Path -LiteralPath $Path) { Remove-Item -LiteralPath $Path -Force }

    $meta = Get-AerValue $ReportData 'metadata'
    $inv = Get-AerValue $ReportData 'inventory'
    $metrics = Get-AerExecutiveMetrics $ReportData
    $signals = Get-AerExecutiveSignals $ReportData
    $errors = ConvertTo-AerArray (Get-AerValue $ReportData 'collectionErrors')
    $pages = [System.Collections.Generic.List[string]]::new()

    $pages.Add((New-AerPdfPage {
        param($ops)
        Add-AerPdfRect $ops 0 0 842 595 '#0B1238'
        Add-AerPdfRect $ops 0 548 842 47 '#0B1238'
        Add-AerPdfRect $ops 0 544 842 4 '#0957F5'
        Add-AerPdfText $ops 36 570 'Azure Estate Report' 18 'F2' '#FFFFFF' 80
        Add-AerPdfText $ops 36 555 ("$(Get-AerText 'Generated') {0} · $(Get-AerText 'Tenant') {1}" -f (Get-AerValue $meta 'GeneratedAt'), (Get-AerValue $meta 'TenantDomain')) 8.5 'F1' '#CBD5E1' 130

        $cards = @($metrics | Where-Object Metric -in @('Well-Architected Score', 'Cost in 30 days', 'Possible saving per month', 'Subscriptions', 'Resources', 'Virtual machines', 'Advisor recommendations', 'Tag compliance', 'Collection errors'))
        $x = 36; $y = 472; $w = 128; $h = 50
        for ($i = 0; $i -lt $cards.Count; $i++) {
            $card = $cards[$i]
            $cx = $x + (($i % 3) * 138)
            $cy = $y - ([math]::Floor($i / 3) * 60)
            Add-AerPdfRect $ops $cx $cy $w $h '#111A3A'
            Add-AerPdfRect $ops $cx ($cy + $h - 4) $w 4 $(if ($card.Metric -eq 'Collection errors' -and [int]$card.Value -gt 0) { '#F59E0B' } else { '#0957F5' })
            Add-AerPdfText $ops ($cx + 10) ($cy + 32) (Get-AerText $card.Metric) 8 'F1' '#94A3B8' 30
            Add-AerPdfText $ops ($cx + 10) ($cy + 13) $card.Value $(if ("$($card.Value)".Length -gt 9) { 13 } else { 18 }) 'F2' '#4D9DFF' 20
        }

        Add-AerPdfText $ops 488 505 (Get-AerText 'Executive Signals') 14 'F2' '#FFFFFF' 40
        Add-AerPdfTable $ops 488 485 @(
            [pscustomobject]@{ Header = 'Area'; Width = 66; Key = 'Area'; Tr = $true },
            [pscustomobject]@{ Header = 'Signal'; Width = 108; Key = 'Signal'; Tr = $true },
            [pscustomobject]@{ Header = 'Status'; Width = 56; Key = 'Status'; Tr = $true },
            [pscustomobject]@{ Header = 'Action'; Width = 92; Key = 'Action'; Tr = $true }
        ) $signals 12

        Add-AerPdfText $ops 36 300 (Get-AerText 'Portfolio Distribution') 14 'F2' '#FFFFFF' 40
        Add-AerPdfTable $ops 36 278 @(
            [pscustomobject]@{ Header = 'Resource Type'; Width = 170; Expression = { param($r) Get-AerFirstValue $r @('Type', 'Label') } },
            [pscustomobject]@{ Header = 'Count'; Width = 60; Key = 'Count' }
        ) (ConvertTo-AerArray (Get-AerValue $inv 'ByType')) 10
        Add-AerPdfTable $ops 302 278 @(
            [pscustomobject]@{ Header = 'Subscription'; Width = 190; Expression = { param($r) Get-AerFirstValue $r @('SubscriptionName', 'SubscriptionId') } },
            [pscustomobject]@{ Header = 'Count'; Width = 60; Key = 'Count' }
        ) (ConvertTo-AerArray (Get-AerValue $inv 'BySubscription')) 10
        Add-AerPdfTable $ops 588 278 @(
            [pscustomobject]@{ Header = 'Region'; Width = 120; Key = 'Region' },
            [pscustomobject]@{ Header = 'Count'; Width = 60; Key = 'Count' }
        ) (ConvertTo-AerArray (Get-AerValue $inv 'ByRegion')) 10

        Add-AerPdfText $ops 36 24 "$(Get-AerText 'Collection errors'): $($errors.Count) · $(Get-AerText 'Full technical data available in XLSX export')" 8 'F1' '#94A3B8' 120
    }))

    Add-AerPdfPageSet $pages (New-AerPdfTablePages -Title 'Executive Summary' -Subtitle 'Business-readable metrics' -Columns @(
        [pscustomobject]@{ Header = 'Metric'; Width = 210; Key = 'Metric'; Tr = $true },
        [pscustomobject]@{ Header = 'Value'; Width = 90; Key = 'Value' },
        [pscustomobject]@{ Header = 'Signal'; Width = 220; Key = 'Signal'; Tr = $true }
    ) -Rows $metrics -RowsPerPage 20 -MaxRows 100)

    Add-AerPdfPageSet $pages (New-AerPdfTablePages -Title 'Technical Inventory' -Subtitle 'Resource inventory, capped for printable PDF' -Columns @(
        [pscustomobject]@{ Header = 'Subscription'; Width = 145; Expression = { param($r) Get-AerSubscriptionName -ReportData $ReportData -SubscriptionId (Get-AerFirstValue $r @('subscriptionId', 'SubscriptionId')) } },
        [pscustomobject]@{ Header = 'Resource Group'; Width = 120; Expression = { param($r) Get-AerFirstValue $r @('resourceGroup', 'ResourceGroup') } },
        [pscustomobject]@{ Header = 'Name'; Width = 150; Expression = { param($r) Get-AerFirstValue $r @('name', 'Name') } },
        [pscustomobject]@{ Header = 'Type'; Width = 190; Expression = { param($r) Get-AerFirstValue $r @('type', 'Type') } },
        [pscustomobject]@{ Header = 'Region'; Width = 80; Expression = { param($r) Get-AerFirstValue $r @('location', 'Location') } },
        [pscustomobject]@{ Header = 'State'; Width = 80; Expression = { param($r) Get-AerFirstValue $r @('provisioningState', 'ProvisioningState', 'Status') } }
    ) -Rows (ConvertTo-AerArray (Get-AerValue $inv 'ResourceList')) -RowsPerPage 24 -MaxRows 1000)

    $sec = Get-AerValue $ReportData 'security'
    $cost = Get-AerValue $ReportData 'cost'
    $adv = Get-AerValue $ReportData 'advisor'
    $spend = Get-AerValue $ReportData 'spend'
    $tags = Get-AerValue $ReportData 'tagCompliance'
    $currency = "$(Get-AerValue $spend 'Currency')"
    if (Get-AerValue $ReportData 'score') {
        Add-AerPdfPageSet $pages (New-AerPdfTablePages -Title 'Well-Architected Score' -Subtitle 'Each pillar is the average of its signals, from 0 to 100.' -Columns @(
            [pscustomobject]@{ Header = 'Pillar'; Width = 180; Key = 'Pillar'; Tr = $true },
            [pscustomobject]@{ Header = 'Signal'; Width = 290; Key = 'Signal'; Tr = $true },
            [pscustomobject]@{ Header = 'Score'; Width = 90; Key = 'Score' },
            [pscustomobject]@{ Header = 'Change'; Width = 90; Key = 'Change' }
        ) -Rows @(Get-AerScoreRows $ReportData) -RowsPerPage 24 -MaxRows 100)
    }
    if ($spend) {
        $period = "$(Get-AerText 'What Azure billed from') $(Get-AerValue $spend 'PeriodStart') $(Get-AerText 'to') $(Get-AerValue $spend 'PeriodEnd')"
        Add-AerPdfPageSet $pages (New-AerPdfTablePages -Title 'Cost by Subscription' -Subtitle $period -Columns @(
            [pscustomobject]@{ Header = 'Subscription'; Width = 330; Key = 'SubscriptionName' },
            [pscustomobject]@{ Header = 'Cost'; Width = 130; Expression = { param($r) Format-AerMoney $r.Cost $currency } },
            [pscustomobject]@{ Header = '%'; Width = 60; Key = 'Percent' }
        ) -Rows (ConvertTo-AerArray (Get-AerValue $spend 'Subscriptions')) -RowsPerPage 24 -MaxRows 300)
        Add-AerPdfPageSet $pages (New-AerPdfTablePages -Title 'Cost by Resource' -Subtitle $period -Columns @(
            [pscustomobject]@{ Header = 'Name'; Width = 210; Key = 'Name' },
            [pscustomobject]@{ Header = 'Service'; Width = 170; Key = 'Service' },
            [pscustomobject]@{ Header = 'Resource Group'; Width = 150; Key = 'ResourceGroup' },
            [pscustomobject]@{ Header = 'Subscription'; Width = 140; Key = 'SubscriptionName' },
            [pscustomobject]@{ Header = 'Cost'; Width = 100; Expression = { param($r) Format-AerMoney $r.Cost $currency } }
        ) -Rows (ConvertTo-AerArray (Get-AerValue $spend 'Resources')) -RowsPerPage 24 -MaxRows 48)
    }
    if ($tags -and (Get-AerValue $tags 'HasRules')) {
        Add-AerPdfPageSet $pages (New-AerPdfTablePages -Title 'Tag Compliance' -Subtitle 'Resources checked against the tag rules that you defined' -Columns @(
            [pscustomobject]@{ Header = 'Tag'; Width = 220; Key = 'TagName' },
            [pscustomobject]@{ Header = 'Follow the rule'; Width = 110; Key = 'Compliant' },
            [pscustomobject]@{ Header = 'Without the tag'; Width = 110; Key = 'Missing' },
            [pscustomobject]@{ Header = 'Values not accepted'; Width = 130; Key = 'Invalid' },
            [pscustomobject]@{ Header = '%'; Width = 60; Key = 'Percent' }
        ) -Rows (ConvertTo-AerArray (Get-AerValue $tags 'Rules')) -RowsPerPage 24 -MaxRows 100)
    }
    Add-AerPdfPageSet $pages (New-AerPdfTablePages -Title 'Security Findings' -Subtitle 'General security gaps' -Columns @(
        [pscustomobject]@{ Header = 'Severity'; Width = 80; Key = 'Severity'; Tr = $true },
        [pscustomobject]@{ Header = 'Finding'; Width = 320; Key = 'Title'; Tr = $true },
        [pscustomobject]@{ Header = 'Affected Type'; Width = 220; Expression = { param($r) Get-AerFindingAffectedType $r } },
        [pscustomobject]@{ Header = 'Count'; Width = 70; Key = 'Count' }
    ) -Rows (ConvertTo-AerArray (Get-AerValue $sec 'Items')) -RowsPerPage 24 -MaxRows 300)
    Add-AerPdfPageSet $pages (New-AerPdfTablePages -Title 'Cost Findings' -Subtitle 'Cost waste opportunities' -Columns @(
        [pscustomobject]@{ Header = 'Finding'; Width = 230; Key = 'Title'; Tr = $true },
        [pscustomobject]@{ Header = 'Reason'; Width = 210; Key = 'Note'; Tr = $true },
        [pscustomobject]@{ Header = 'Affected Type'; Width = 170; Expression = { param($r) Get-AerFindingAffectedType $r } },
        [pscustomobject]@{ Header = 'Count'; Width = 70; Key = 'Count' },
        [pscustomobject]@{ Header = 'Saving per Month'; Width = 80; Expression = { param($r) Format-AerMoney (Get-AerValue $r 'MonthlySavings') $currency } }
    ) -Rows (ConvertTo-AerArray (Get-AerValue $cost 'Items')) -RowsPerPage 24 -MaxRows 300)
    Add-AerPdfPageSet $pages (New-AerPdfTablePages -Title 'Advisor Recommendations' -Subtitle 'Azure Advisor data' -Columns @(
        [pscustomobject]@{ Header = 'Category'; Width = 100; Key = 'Category'; Tr = $true },
        [pscustomobject]@{ Header = 'Impact'; Width = 70; Key = 'Impact'; Tr = $true },
        [pscustomobject]@{ Header = 'Recommendation'; Width = 330; Expression = { param($r) Get-AerAdvisorRecommendationText $r } },
        [pscustomobject]@{ Header = 'Resource'; Width = 140; Expression = { param($r) Get-AerAdvisorResourceName $r } },
        [pscustomobject]@{ Header = 'Subscription'; Width = 130; Expression = { param($r) Get-AerAdvisorSubscriptionName -ReportData $ReportData -Recommendation $r } }
    ) -Rows (ConvertTo-AerArray (Get-AerValue $adv 'Recommendations')) -RowsPerPage 24 -MaxRows 500)

    $encoding = [System.Text.Encoding]::Latin1
    $objects = @{}
    $objects[1] = '<< /Type /Catalog /Pages 2 0 R >>'
    $objects[3] = '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>'
    $objects[4] = '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>'

    $kids = @()
    for ($i = 0; $i -lt $pages.Count; $i++) {
        $pageObj = 5 + ($i * 2)
        $contentObj = $pageObj + 1
        $kids += "$pageObj 0 R"
        $content = $pages[$i]
        $len = $encoding.GetByteCount($content)
        $objects[$pageObj] = "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 842 595] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents $contentObj 0 R >>"
        $objects[$contentObj] = "<< /Length $len >>`nstream`n$content`nendstream"
    }
    $objects[2] = "<< /Type /Pages /Kids [ $($kids -join ' ') ] /Count $($pages.Count) >>"

    $maxObj = ($objects.Keys | Measure-Object -Maximum).Maximum
    $parts = [System.Collections.Generic.List[string]]::new()
    $offsets = New-Object int[] ($maxObj + 1)
    $current = 0
    $add = {
        param([string] $Text)
        $parts.Add($Text)
        $script:pdfCurrent += $encoding.GetByteCount($Text)
    }

    $script:pdfCurrent = 0
    & $add "%PDF-1.4`n% AER`n"
    for ($i = 1; $i -le $maxObj; $i++) {
        $offsets[$i] = $script:pdfCurrent
        & $add "$i 0 obj`n$($objects[$i])`nendobj`n"
    }
    $xref = $script:pdfCurrent
    & $add "xref`n0 $($maxObj + 1)`n"
    & $add "0000000000 65535 f `n"
    for ($i = 1; $i -le $maxObj; $i++) {
        & $add ("{0:0000000000} 00000 n `n" -f $offsets[$i])
    }
    & $add "trailer`n<< /Size $($maxObj + 1) /Root 1 0 R >>`nstartxref`n$xref`n%%EOF`n"

    [System.IO.File]::WriteAllBytes($Path, $encoding.GetBytes(($parts -join '')))
    return $Path
}

function New-AerReportExports {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $ReportData,
        [Parameter(Mandatory)] [string] $OutputPath
    )

    $exportDir = Join-Path $OutputPath 'exports'
    $xlsxPath = Join-Path $exportDir 'aer-report.xlsx'
    $pdfPath = Join-Path $exportDir 'aer-report.pdf'
    $errors = [System.Collections.Generic.List[object]]::new()
    $xlsxRel = $null
    $pdfRel = $null

    Write-Progress -Activity 'Generating the report files' -Status 'Excel: preparing the sheets' -PercentComplete 5
    try {
        $null = New-AerExcelReport -ReportData $ReportData -Path $xlsxPath
        $xlsxRel = 'exports/aer-report.xlsx'
    } catch {
        $errors.Add([pscustomobject]@{ Export = 'XLSX'; Message = $_.Exception.Message })
    }

    Write-Progress -Activity 'Generating the report files' -Status 'PDF' -PercentComplete 72
    try {
        $null = New-AerPdfReport -ReportData $ReportData -Path $pdfPath
        $pdfRel = 'exports/aer-report.pdf'
    } catch {
        $errors.Add([pscustomobject]@{ Export = 'PDF'; Message = $_.Exception.Message })
    }

    $metaValue = [pscustomobject]@{
        Xlsx        = $xlsxRel
        Pdf         = $pdfRel
        GeneratedAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss') + ' UTC'
        Errors      = @($errors)
    }

    $meta = Get-AerValue $ReportData 'metadata'
    if ($meta) {
        Add-Member -InputObject $meta -MemberType NoteProperty -Name 'ExportFiles' -Value $metaValue -Force
    }

    return [pscustomobject]@{
        XlsxPath = if ($xlsxRel) { (Resolve-Path $xlsxPath).Path } else { $null }
        PdfPath  = if ($pdfRel) { (Resolve-Path $pdfPath).Path } else { $null }
        Xlsx     = $xlsxRel
        Pdf      = $pdfRel
        Errors   = @($errors)
    }
}
