function Get-AerSecurityGaps {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string[]] $SubscriptionIds,
        $SubscriptionMap
    )

    $subLookup = @{}
    if ($SubscriptionMap -is [hashtable]) { $subLookup = $SubscriptionMap }
    elseif ($SubscriptionMap) { $SubscriptionMap.PSObject.Properties | ForEach-Object { $subLookup[$_.Name] = $_.Value } }

    # Each check = an ARG heuristic over the resource graph. Base yields the
    # affected resources; Count is computed exactly, Resources capped at 200.
    # Azure Resource Graph joins only with innerunique, inner, leftouter and fullouter; others are a bad request.
    $checks = @(
        @{ Severity = 'Critical'; Title = 'Storage accounts with public access enabled'; ResourceType = 'microsoft.storage/storageaccounts'
           Base = "resources | where type =~ 'microsoft.storage/storageaccounts' | where properties.allowBlobPublicAccess == true" }
        @{ Severity = 'High'; Title = 'NSGs with inbound Any/Any rules'; ResourceType = 'microsoft.network/networksecuritygroups'
           Base = "resources | where type =~ 'microsoft.network/networksecuritygroups' | mv-expand rule=properties.securityRules limit 2000 | where rule.properties.access =~ 'Allow' and rule.properties.direction =~ 'Inbound' and tostring(rule.properties.sourceAddressPrefix) in~ ('*','0.0.0.0/0','Internet') and tostring(rule.properties.destinationAddressPrefix) in~ ('*','0.0.0.0/0') | summarize rules=make_set(tostring(rule.name)) by id, name, type, resourceGroup, subscriptionId"
           DetailProperty = 'Details'; DetailQuery = 'tostring(rules)'; DetailPattern = '"([^"]+)"' }
        @{ Severity = 'Medium'; Title = 'VMs without AMA or MDE extension'; ResourceType = 'microsoft.compute/virtualmachines'
           Base = "resources | where type =~ 'microsoft.compute/virtualmachines' | extend vmId = tolower(id) | join kind=leftouter (resources | where type =~ 'microsoft.compute/virtualmachines/extensions' | where name startswith 'AzureMonitor' or name startswith 'MDE' | extend vmId = tostring(split(tolower(id), '/extensions/')[0]) | summarize agents=count() by vmId) on vmId | where isnull(agents)"
           DetailProperty = 'Details'; DetailQuery = "iff(tostring(properties.storageProfile.osDisk.osType) =~ 'Windows', 'AzureMonitorWindowsAgent', 'AzureMonitorLinuxAgent')"; DetailPattern = '^(.+)$' }
        @{ Severity = 'Info'; Title = 'Key Vaults with soft-delete disabled'; ResourceType = 'microsoft.keyvault/vaults'
           Base = "resources | where type =~ 'microsoft.keyvault/vaults' | where properties.enableSoftDelete != true" }
    )

    $severityOrder = @{ Critical = 0; High = 1; Medium = 2; Info = 3 }
    $run = Invoke-AerCheck -Checks $checks -SubscriptionIds $SubscriptionIds -SubscriptionNames $subLookup
    $items = foreach ($d in $run.Results) {
        $check = $d.Check
        [pscustomobject]@{
            Severity     = $check.Severity
            Title        = $check.Title
            ResourceType = $check.ResourceType
            Count        = $d.Count
            Resources    = @($d.Resources)
        }
    }
    $sorted = $items | Sort-Object { $severityOrder[$_.Severity] }

    return [pscustomobject]@{
        TotalGaps    = ($items | Measure-Object -Property Count -Sum).Sum
        Items        = @($sorted)
        FailedChecks = @($run.Failed)
    }
}
