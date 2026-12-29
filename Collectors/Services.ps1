# Every resource of the types in Core/ServiceCatalog.ps1, with its properties, and the topology of the networks.
function Get-AerServices {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string[]] $SubscriptionIds,
        [Parameter(Mandatory)]            $SubscriptionMap
    )

    $columns = 'project id, name, type = tolower(type), resourceKind = tostring(kind), location, subscriptionId, resourceGroup, sku, zones, tags, managedBy, properties | order by id asc'
    # Resource Graph has some types in tables of their own.
    $tables = [ordered]@{
        resources                       = @()
        networkresources                = @('microsoft.network/firewallpolicies/rulecollectiongroups')
        desktopvirtualizationresources  = @('microsoft.desktopvirtualization/hostpools/sessionhosts')
    }
    $others = @($tables.Values | ForEach-Object { $_ })
    $tables['resources'] = @((Get-AerServiceCatalog).Type | Where-Object { $_ -notin $others } | Select-Object -Unique)

    $failed = [System.Collections.Generic.List[string]]::new()
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($table in $tables.Keys) {
        $types = ($tables[$table] | ForEach-Object { "'$_'" }) -join ', '
        # The answer of Resource Graph has a limit of 16 MB, and some resources have many properties.
        foreach ($size in 300, 50, 10) {
            try {
                $found = @(Invoke-AerArgQuery -SubscriptionIds $SubscriptionIds -PageSize $size -Query "$table | where type in~ ($types) | $columns")
                # An ID that is a list means one object with the columns, in place of one object per row.
                if ($found.Count -eq 1 -and $found[0].id -is [array]) { $found = @(Expand-AerRows $found) }
                foreach ($row in $found) { if ($row) { $row | Add-Member -NotePropertyName kind -NotePropertyValue "$($row.resourceKind)" -Force; $rows.Add($row) } }
                break
            } catch {
                if ($size -gt 10 -and $_.Exception.Message -match 'payload|too ?large|exceeded') { continue }
                if ($table -eq 'resources') { throw }
                Write-Warning "[Services:$table] $($_.Exception.Message)"
                $failed.Add($(if ($table -eq 'networkresources') { 'Firewall rule collection groups' } else { 'Virtual Desktop session hosts' }))
                break
            }
        }
    }

    $services = @(ConvertTo-AerServices -Rows $rows -SubscriptionMap $SubscriptionMap)
    [pscustomobject]@{
        Services = [pscustomobject]@{ Total = [int]($services | Measure-Object Count -Sum).Sum; FailedChecks = @($failed); Services = $services }
        Topology = New-AerTopology -Rows $rows -Services $services -SubscriptionMap $SubscriptionMap
    }
}
