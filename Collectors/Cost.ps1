function Get-AerCostWaste {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string[]] $SubscriptionIds,
        $SubscriptionMap
    )

    $subLookup = @{}
    if ($SubscriptionMap -is [hashtable]) { $subLookup = $SubscriptionMap }
    elseif ($SubscriptionMap) { $SubscriptionMap.PSObject.Properties | ForEach-Object { $subLookup[$_.Name] = $_.Value } }

    # Each check = an ARG heuristic for idle/orphaned resources that typically
    # incur cost without delivering value. Base yields the affected resources.
    $checks = @(
        @{ Title = 'Orphaned managed disks'; ResourceType = 'microsoft.compute/disks'; Note = 'Not attached to any VM'
           Base = "resources | where type =~ 'microsoft.compute/disks' | where isnull(managedBy) or managedBy == ''" }
        @{ Title = 'Unassociated public IP addresses'; ResourceType = 'microsoft.network/publicipaddresses'; Note = 'Not linked to any resource'
           Base = "resources | where type =~ 'microsoft.network/publicipaddresses' | where isnull(properties.ipConfiguration) and isnull(properties.natGateway)" }
        @{ Title = 'Stopped VMs still provisioned'; ResourceType = 'microsoft.compute/virtualmachines'; Note = 'Deallocated but still incurring storage costs'
           Base = "resources | where type =~ 'microsoft.compute/virtualmachines' | where properties.extended.instanceView.powerState.code =~ 'PowerState/deallocated'"
           DetailProperty = 'RelatedIds'; DetailQuery = 'tostring(properties.storageProfile)'; DetailPattern = '"id"\s*:\s*"([^"]+/disks/[^"]+)"' }
        @{ Title = 'Empty App Service Plans'; ResourceType = 'microsoft.web/serverfarms'; Note = 'No apps deployed'
           Base = "resources | where type =~ 'microsoft.web/serverfarms' | where properties.numberOfSites == 0" }
        @{ Title = 'Load balancers with no backend pools'; ResourceType = 'microsoft.network/loadbalancers'; Note = 'Idle, no backend configured'
           Base = "resources | where type =~ 'microsoft.network/loadbalancers' | where array_length(properties.backendAddressPools) == 0" }
    )

    foreach ($check in $checks) { $check.Limit = 1000 }      # the saving is the sum of the listed resources
    $run = Invoke-AerCheck -Checks $checks -SubscriptionIds $SubscriptionIds -SubscriptionNames $subLookup
    $items = foreach ($d in $run.Results) {
        $check = $d.Check
        [pscustomobject]@{
            Title        = $check.Title
            ResourceType = $check.ResourceType
            Note         = $check.Note
            Count        = $d.Count
            Resources    = @($d.Resources)
        }
    }

    return [pscustomobject]@{
        TotalWastedResources = ($items | Measure-Object -Property Count -Sum).Sum
        Items                = @($items | Sort-Object Count -Descending)
        FailedChecks         = @($run.Failed)
    }
}
