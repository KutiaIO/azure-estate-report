# Replaces what identifies the estate with labels such as subscription-1 or resource-12, so that a report
# can be shown to other people. The same value always gets the same label, so the links between pages work.
#
# It fails closed: a text stays only if its property is in one of the lists below. A new property that a
# collector adds is hidden until someone adds it here.

# Properties with values that Azure or this module define.
$script:AerSafeProperties = [System.Collections.Generic.HashSet[string]]::new([string[]]@(
    'GeneratedAt', 'ModuleVersion', 'PortalUrl', 'Collector', 'FailedChecks'
    'Type', 'ResourceType', 'Label', 'Category', 'Kind', 'Location', 'Region', 'Tier', 'Sku', 'Size', 'VmSize'
    'Severity', 'Impact', 'RiskLevel', 'RiskFactors', 'Status', 'State', 'Health', 'PowerState', 'ProvisioningState'
    'Api', 'Version', 'AmaVersion', 'Os', 'OrchestrationMode', 'Protocol', 'NextHop', 'IdentityType', 'CreatedByType'
    'PricingTier', 'HaMode', 'LicenseType', 'ManagementMode', 'SqlEdition', 'SubPlan', 'IngestionAccess'
    'Effect', 'EnforcementMode', 'DataSourceKinds', 'Destinations', 'LogsEnabled', 'LogsDisabled', 'MetricsEnabled'
    'CreatedOn', 'ExpiresOn', 'LastChange', 'TimeCreated', 'Metric', 'Area', 'Change', 'Difference', 'PreviousGeneratedAt'
    'Fields', 'Delegation', 'Workload', 'Quota', 'SupportPlan', 'Term', 'LookBack', 'RetiresOn', 'Started', 'Ended'
    'LastBackup', 'LastPoint', 'LastStatus', 'AzureServices', 'Regions', 'Bandwidth'
    'Currency', 'Service', 'PeriodStart', 'PeriodEnd', 'Pillar', 'Command', 'CommandArc', 'Risk', 'HelpUrl', 'Language'
), [System.StringComparer]::OrdinalIgnoreCase)

# Labels of the service details with values that Azure defines. The other details can hold names and addresses.
$script:AerSafeDetails = [System.Collections.Generic.HashSet[string]]::new([string[]]@(
    'Status', 'SKU', 'SKU tier', 'Tier', 'Version', 'OS', 'Min TLS', 'Kind', 'Capacity', 'VNet type', 'Total nodes'
    'State', 'Shards', 'Serverless', 'Regions', 'Redis version', 'RBAC', 'Public access', 'Private cluster'
    'Power state', 'Non-SSL port', 'Network plugin', 'Multi-region writes', 'Kubernetes version', 'Internal LB'
    'Instances', 'HTTPS only', 'Free tier', 'Default consistency', 'Cluster type', 'Backup', 'Admin user'
    'Access tier', 'API'
    'Size', 'OS name', 'OS version', 'Image SKU', 'Generation', 'Hybrid benefit', 'Security type', 'Performance tier'
    'Storage redundancy', 'Backup redundancy', 'Primary region', 'Secondary region', 'Read regions', 'Write regions'
    'Gateway type', 'VPN type', 'Connection type', 'Peering location', 'Circuit status', 'Provider status', 'Allocation'
    'IP type', 'Network policy', 'Network features', 'Upgrade policy', 'Upgrade mode', 'Orchestration', 'Runtime'
    'Runbook type', 'Workspace type', 'Ingestion mode', 'Application type', 'Threat intelligence', 'Intrusion detection'
    'Service endpoints', 'Delegation', 'Family', 'License', 'Service level', 'Frequency', 'Window', 'Type'
    'Access', 'Direction', 'Priority', 'Protocol', 'Mode', 'NextHop', 'Health', 'Severity', 'Source port', 'Destination port'
), [System.StringComparer]::OrdinalIgnoreCase)

# Text that Azure or this module write. It can mention a resource, so the names found elsewhere are replaced.
$script:AerTextProperties = [System.Collections.Generic.HashSet[string]]::new([string[]]@(
    'Title', 'Problem', 'Solution', 'Remediation', 'Note', 'Message', 'Summary'
), [System.StringComparer]::OrdinalIgnoreCase)

# Text that people write, and local file paths.
$script:AerRemovedProperties = [System.Collections.Generic.HashSet[string]]::new([string[]]@(
    'Description', 'StackTrace', 'Pattern'
), [System.StringComparer]::OrdinalIgnoreCase)

$script:AerGuidPattern  = '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}'
$script:AerIpv4Pattern  = '\b\d{1,3}(\.\d{1,3}){3}\b'

function Get-AerLabel {
    param([hashtable] $State, [string] $Value, [string] $Prefix)
    if ([string]::IsNullOrWhiteSpace($Value)) { return $Value }
    $key = $Value.ToLowerInvariant()
    if (-not $State.Labels.ContainsKey($key)) {
        $number = [int]($State.Counters[$Prefix] ?? 0) + 1
        $State.Counters[$Prefix] = $number
        $State.Labels[$key] = if ($Prefix -eq 'guid') { '00000000-0000-0000-0000-{0:d12}' -f $number } else { "$Prefix-$number" }
    }
    return $State.Labels[$key]
}

function ConvertTo-AerAnonymousId {
    param([hashtable] $State, [string] $Id)
    $parts = $Id -split '/'
    $previous = ''
    $afterProvider = -1      # position after "providers": 0 = namespace, then type, name, type, name…
    for ($i = 0; $i -lt $parts.Count; $i++) {
        $part = $parts[$i]
        if (-not $part) { continue }
        if ($part -eq 'providers') { $afterProvider = 0 }
        elseif ($afterProvider -ge 0) {
            if ($afterProvider -ge 2 -and $afterProvider % 2 -eq 0) {
                $prefix = if ($previous -eq 'managementGroups') { 'management-group' } else { 'resource' }
                $parts[$i] = Get-AerLabel $State $part $prefix
            }
            elseif ($part -notmatch '^[A-Za-z][A-Za-z0-9.]*$') { $parts[$i] = Get-AerLabel $State $part 'resource' }
            $afterProvider++
        }
        elseif ($previous -eq 'subscriptions')  { $parts[$i] = Get-AerLabel $State $part 'guid' }
        elseif ($previous -eq 'resourceGroups') { $parts[$i] = Get-AerLabel $State $part 'group' }
        elseif ($part -notin 'subscriptions', 'resourceGroups') { $parts[$i] = Get-AerLabel $State $part 'resource' }
        $previous = $part
    }
    return $parts -join '/'
}

function ConvertTo-AerAnonymousText {
    param([hashtable] $State, [string] $Value, [string] $Property)

    if ([string]::IsNullOrWhiteSpace($Value)) { return $Value }
    if ($script:AerRemovedProperties.Contains($Property)) { return '' }
    if ($script:AerTextProperties.Contains($Property)) { return $Value }      # second pass
    if ($script:AerSafeProperties.Contains($Property)) { return $Value }
    if ($Property -eq 'Streams' -and $Value -like 'Microsoft-*') { return $Value }
    if ($Property -eq 'Image' -and $Value -match '^(\w[\w-]*:[\w.-]+:[\w.-]+(:[\w.-]+)?|SQL Server .*)$') { return $Value }

    if ($Property -eq 'Details' -and $Value -match '^AzureMonitor(Linux|Windows)Agent$') { return $Value }
    if ($Property -in 'Ticket', 'TrackingId') { return Get-AerLabel $State $Value 'case' }
    if ($Property -in 'Source', 'Destination' -and $Value -in '*', 'Any', 'Internet', 'VirtualNetwork', 'AzureLoadBalancer') { return $Value }
    if ($Property -in 'TagName', 'MissingTags') { return Get-AerLabel $State "tag:$Value" 'tag' }
    if ($Property -in 'TagValue', 'Allowed') { return Get-AerLabel $State $Value 'value' }

    # Dates, plain numbers, sizes and on/off values
    if ($Value -match '^\d{4}-\d\d-\d\d([T ][\d:.]+(Z| UTC)?)?$' -or
        $Value -match '^\d+([.,]\d+)?( ?(%|GB|TB|MB|vCores?|DTUs?|days?))?$' -or
        $Value -in 'true', 'false', 'yes', 'no', 'enabled', 'disabled', 'none', 'n/a', '—', '-') { return $Value }

    if ($Value -match "^$script:AerGuidPattern$") { return Get-AerLabel $State $Value 'guid' }
    if ($Value -match '^/(subscriptions|providers)/') { return ConvertTo-AerAnonymousId $State $Value }

    # Lists such as "10.0.0.4, 10.0.0.5", and addresses with the size of the network
    if ($Value -match ', ') {
        return (@($Value -split ', ' | ForEach-Object { ConvertTo-AerAnonymousText $State $_ $Property }) -join ', ')
    }
    if ($Value -match "^($script:AerIpv4Pattern|[0-9a-fA-F:]*:[0-9a-fA-F:]+)(/\d{1,3})?$") {
        $address, $size = $Value -split '/'
        if ($address -eq '0.0.0.0') { return $Value }
        $label = Get-AerLabel $State $address 'address'
        return $(if ($size) { "$label/$size" } else { $label })
    }

    $prefix = switch ($Property) {
        { $_ -in 'SubscriptionName', 'Subscription', 'sub', 'AddedSubscriptions', 'RemovedSubscriptions', 'Subscriptions' }  { 'subscription'; break }
        { $_ -in 'ResourceGroup', 'rg', 'ResourceSelectors' } { 'group'; break }
        { $_ -in 'ManagementGroup', 'Parent', 'ChildGroups' }                { 'management-group'; break }
        { $_ -in 'TenantDomain' }                             { 'tenant'; break }
        { $_ -in 'Account', 'CreatedBy', 'AdminLogin' }       { 'account'; break }
        { $_ -in 'Assignment', 'Definition', 'Policy', 'Members', 'ReferenceIds', 'AppliesTo' } { 'policy'; break }
        { $_ -in 'Tags' }                                     { 'value'; break }
        default                                               { 'resource' }
    }
    return Get-AerLabel $State $Value $prefix
}

function ConvertTo-AerAnonymousNode {
    param([hashtable] $State, $Node, [string] $Property, [string] $Parent, [int] $Pass)

    if ($null -eq $Node) { return $null }
    if ($Node -is [string]) {
        if ($Pass -eq 1) { return ConvertTo-AerAnonymousText $State $Node $Property }
        if (-not $script:AerTextProperties.Contains($Property)) { return $Node }
        $text = $Node
        if ($State.PhrasePattern) {
            $text = $State.PhrasePattern.Replace($text, { param($match) $State.Names[$match.Value.ToLowerInvariant()] })
        }
        $text = [regex]::Replace($text, '\w[\w.-]*\w', { param($match) $State.Names[$match.Value.ToLowerInvariant()] ?? $match.Value })
        $text = [regex]::Replace($text, '[\w.+-]+@[\w-]+(\.[\w-]+)+', 'account')
        $text = [regex]::Replace($text, "(?<!0{8}-0{4}-0{4}-0{4}-\d*)$script:AerGuidPattern", { param($match)
            if ($match.Value.StartsWith('00000000-0000-0000-0000-')) { $match.Value } else { Get-AerLabel $State $match.Value 'guid' } })
        return [regex]::Replace($text, $script:AerIpv4Pattern, { param($match) Get-AerLabel $State $match.Value 'address' })
    }
    if ($Node -is [ValueType]) { return $Node }

    if ($Node -is [System.Collections.IDictionary] -or $Node -is [pscustomobject]) {
        $pairs = if ($Node -is [System.Collections.IDictionary]) { @($Node.GetEnumerator() | ForEach-Object { [pscustomobject]@{ Name = "$($_.Key)"; Value = $_.Value } }) }
                 else { @($Node.PSObject.Properties | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Value = $_.Value } }) }
        $names = @($pairs.Name)
        $isDetail = $names.Count -le 3 -and $names -contains 'label' -and $names -contains 'value'
        $detail   = if ($isDetail) { "$(($pairs | Where-Object Name -eq 'label').Value)" } else { '' }
        $result = [ordered]@{}
        foreach ($pair in $pairs) {
            $name = $pair.Name
            $childProperty = $name
            if ($Pass -eq 1) {
                if ($Property -eq 'Tags') { $name = Get-AerLabel $State "tag:$name" 'tag'; $childProperty = 'Tags' }
                elseif ($name -match "^$script:AerGuidPattern$") { $name = Get-AerLabel $State $name 'guid'; $childProperty = 'SubscriptionName' }
                elseif ($isDetail -and $name -eq 'value' -and $script:AerSafeDetails.Contains($detail)) { $childProperty = 'Label' }
                elseif ($isDetail -and $name -eq 'label' -and $detail -match '^(Pool · )(.+)$') {
                    $result[$name] = $Matches[1] + (Get-AerLabel $State $Matches[2] 'resource'); continue
                }
                elseif ($Property -eq 'Rows' -and $script:AerSafeDetails.Contains($name)) { $childProperty = 'Label' }
                elseif ($name -eq 'Title' -and $Property -eq 'Tickets') { $childProperty = 'Description' }      # a person wrote it
                elseif ($name -eq 'Name' -and $Property -in 'Plans', 'Extensions') { $childProperty = 'Label' }
                elseif ($name -in 'Name', 'Id' -and $Parent -eq 'structure') {
                    $childProperty = if ($Property -eq 'ManagementGroups') { 'ManagementGroup' } else { 'SubscriptionName' }
                }
            }
            $result[$name] = ConvertTo-AerAnonymousNode $State $pair.Value $childProperty $Property $Pass
        }
        return [pscustomobject]$result
    }

    if ($Node -is [System.Collections.IEnumerable]) {
        $list = [System.Collections.Generic.List[object]]::new()
        foreach ($item in $Node) { $list.Add((ConvertTo-AerAnonymousNode $State $item $Property $Parent $Pass)) }
        return , $list.ToArray()
    }
    return ''
}

function ConvertTo-AerAnonymousReport {
    param([Parameter(Mandatory)] $ReportData)

    $state = @{ Labels = @{}; Counters = @{}; Names = @{}; PhrasePattern = $null }
    $first = ConvertTo-AerAnonymousNode $state $ReportData '' '' 1

    # Names to look for inside text. Tag values are common words such as "apps", so they are left out.
    foreach ($entry in $state.Labels.GetEnumerator()) {
        if ($entry.Key.Length -ge 4 -and $entry.Value -notmatch '^(tag|value)-') { $state.Names[$entry.Key] = $entry.Value }
    }
    # Names of one word are looked up word by word. The others need a pattern, with the longest first.
    $phrases = @($state.Names.Keys | Where-Object { $_ -notmatch '^\w[\w.-]*\w$' } | Sort-Object Length -Descending)
    if ($phrases.Count) {
        $pattern = '(?<![\w-])(' + (($phrases | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')(?![\w-])'
        $state.PhrasePattern = [regex]::new($pattern, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    }
    $second = ConvertTo-AerAnonymousNode $state $first '' '' 2
    $second.metadata | Add-Member -NotePropertyName Anonymized -NotePropertyValue $true -Force
    return $second
}
