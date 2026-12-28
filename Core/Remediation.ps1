# The commands that fix each finding. The report only shows them: AER runs none of them.
#
# {id}, {name}, {group}, {subscription} and {detail} are replaced by the values of each resource, in single
# quotes. A finding with more than one detail (such as the rules of an NSG) gets one command for each.
# Text such as <allowed-range> is for the person to fill in. Until then bash and PowerShell refuse the command.
# Risk: Deletes, Irreversible, Review (it can stop access or add cost) or Low.
$script:AerRemediation = [ordered]@{
    # Cost
    'Orphaned managed disks' = @{
        Command = 'az disk delete --ids {id}'; Risk = 'Deletes'
        Note = 'The data on the disk is lost. Create a snapshot first if someone may need it.'
        Url = 'https://learn.microsoft.com/azure/virtual-machines/disks-find-unattached-portal'
    }
    'Unassociated public IP addresses' = @{
        Command = 'az network public-ip delete --ids {id}'; Risk = 'Deletes'
        Note = 'The command does not ask for confirmation, and the address cannot be recovered. Check DNS records and firewall rules that use it.'
        Url = 'https://learn.microsoft.com/azure/virtual-network/ip-services/public-ip-addresses'
    }
    'Stopped VMs still provisioned' = @{
        Command = 'az vm delete --ids {id}'; Risk = 'Deletes'
        Note = 'The disks can stay after the VM is deleted, and they are the cost. Delete them too, or keep a snapshot, to get the saving.'
        Url = 'https://learn.microsoft.com/azure/virtual-machines/delete'
    }
    'Empty App Service Plans' = @{
        Command = 'az appservice plan delete --ids {id}'; Risk = 'Deletes'
        Note = 'Check that no deployment slot or pipeline still uses the plan.'
        Url = 'https://learn.microsoft.com/azure/app-service/app-service-plan-manage'
    }
    'Load balancers with no backend pools' = @{
        Command = 'az network lb delete --ids {id}'; Risk = 'Deletes'
        Note = 'The command does not ask for confirmation. Its public IP address stays, and is billed until you delete it.'
        Url = 'https://learn.microsoft.com/azure/load-balancer/load-balancer-overview'
    }
    # General
    'Storage accounts with public access enabled' = @{
        Command = 'az storage account update --ids {id} --allow-blob-public-access false'; Risk = 'Review'
        Note = 'Anonymous reads of blobs stop at once. Check for sites and downloads that use them.'
        Url = 'https://learn.microsoft.com/azure/storage/blobs/anonymous-read-access-prevent'
    }
    'NSGs with inbound Any/Any rules' = @{
        Command = 'az network nsg rule update --subscription {subscription} --resource-group {group} --nsg-name {name} --name {detail} --source-address-prefixes <allowed-range>'; Risk = 'Review'
        Note = 'Replace <allowed-range> with the addresses that need access, such as 203.0.113.0/24. All other sources lose access.'
        Url = 'https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview'
    }
    'VMs without AMA or MDE extension' = @{
        Command = "az vm identity assign --ids {id}`naz vm extension set --ids {id} --name {detail} --publisher Microsoft.Azure.Monitor --enable-auto-upgrade true"; Risk = 'Review'
        Note = 'The agent collects data only after you associate the VM with a data collection rule. The logs are billed by volume.'
        Url = 'https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-manage'
    }
    'Key Vaults with soft-delete disabled' = @{
        Command = 'az resource update --ids {id} --set properties.enableSoftDelete=true'; Risk = 'Irreversible'
        Note = 'Soft-delete cannot be disabled again. The name of a deleted vault stays in use until the retention ends.'
        Url = 'https://learn.microsoft.com/azure/key-vault/general/soft-delete-change'
    }
    # Observability
    'Resources without diagnostic settings' = @{
        Command = "az monitor diagnostic-settings create --name aer-diagnostics --resource {id} --workspace <workspace-id> --logs '[{category-group:allLogs,enabled:true}]' --metrics '[{category:AllMetrics,enabled:true}]'"; Risk = 'Review'
        Note = 'Replace <workspace-id> with the ID of a Log Analytics workspace. Some types have only logs or only metrics: remove the option that Azure refuses. The logs are billed by volume.'
        Url = 'https://learn.microsoft.com/azure/azure-monitor/platform/diagnostic-settings'
    }
    'VM / Arc machines without Azure Monitor Agent' = @{
        Command = "az vm identity assign --ids {id}`naz vm extension set --ids {id} --name {detail} --publisher Microsoft.Azure.Monitor --enable-auto-upgrade true"; Risk = 'Review'
        CommandArc = 'az connectedmachine extension create --subscription {subscription} --resource-group {group} --machine-name {name} --name {detail} --type {detail} --publisher Microsoft.Azure.Monitor --enable-auto-upgrade true'
        Note = 'The agent collects data only after you associate the VM with a data collection rule. The logs are billed by volume.'
        Url = 'https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-manage'
    }
    'Log Analytics workspaces with retention under 30 days' = @{
        Command = 'az monitor log-analytics workspace update --ids {id} --retention-time 30'; Risk = 'Low'
        Note = 'The Free plan does not accept 30 days.'
        Url = 'https://learn.microsoft.com/azure/azure-monitor/logs/data-retention-configure'
    }
    'Log Analytics workspaces without data export to storage' = @{
        Command = 'az monitor log-analytics workspace data-export create --subscription {subscription} --resource-group {group} --workspace-name {name} --name aer-export --destination <storage-account-id> --tables <tables> --enable'; Risk = 'Review'
        Note = 'Replace <storage-account-id> with the ID of a storage account in the same region, and <tables> with the names of the tables. The export is billed by volume.'
        Url = 'https://learn.microsoft.com/azure/azure-monitor/logs/logs-data-export'
    }
    # Tags. {tags} is one <value> for each tag that is missing or not valid.
    'Resources that do not follow the tag rules' = @{
        Command = 'az tag update --resource-id {id} --operation Merge --tags {tags}'; Risk = 'Low'
        Note = 'Replace <value> with the value of each tag. Merge keeps the other tags of the resource.'
        Url = 'https://learn.microsoft.com/azure/azure-resource-manager/management/tag-resources-cli'
    }
    # Policy
    'Policy remediation' = @{
        Command = 'az policy remediation create --name aer-remediation {scope} --policy-assignment {assignment} {reference}'; Risk = 'Review'
        Note = 'It starts deployments that change every non-compliant resource in the scope. Use another name if this one exists.'
        Url = 'https://learn.microsoft.com/azure/governance/policy/how-to/remediate-resources'
    }
}

# The value in single quotes, which bash and PowerShell read as plain text. The names that Azure accepts for
# resources fit in this list. Any other character could run something else, so there is no command for it.
function ConvertTo-AerShellValue {
    param([string] $Value)
    if ([string]::IsNullOrWhiteSpace($Value) -or $Value -notmatch '^[\p{L}\p{N} _./()@:+,=#-]+$' -or $Value.StartsWith('-')) { return $null }
    return "'$Value'"
}

# The commands for one resource. Empty when a value is not safe to put in a command.
function Get-AerFixCommand {
    param([Parameter(Mandatory)] [string] $Title, [Parameter(Mandatory)] $Resource)

    $fix = $script:AerRemediation[$Title]
    if (-not $fix) { return '' }
    $template = if ($fix.CommandArc -and "$($Resource.Id)" -match '/Microsoft\.HybridCompute/') { $fix.CommandArc } else { $fix.Command }
    $details = @(''); if ($template.Contains('{detail}')) { $details = @($Resource.Details | Where-Object { $_ }) }
    $commands = foreach ($detail in $details) {
        $values = @{
            id = $Resource.Id; name = $Resource.Name; group = $Resource.ResourceGroup; detail = $detail
            subscription = if ("$($Resource.Id)" -match '/subscriptions/([^/]+)') { $Matches[1] } else { '' }
        }
        $text = $template
        foreach ($key in $values.Keys) {
            if (-not $text.Contains("{$key}")) { continue }
            $safe = ConvertTo-AerShellValue "$($values[$key])"
            if (-not $safe) { $text = ''; break }
            $text = $text.Replace("{$key}", $safe)
        }
        if ($text.Contains('{tags}')) {
            $tags = @(@($Resource.MissingTags) + @($Resource.InvalidTags | Where-Object { $_ } | ForEach-Object { $_.TagName }) | Where-Object { $_ } | ForEach-Object { ConvertTo-AerShellValue $_ })
            $text = if ($tags.Count -and $tags -notcontains $null) { $text.Replace('{tags}', (@($tags | ForEach-Object { "$_=<value>" }) -join ' ')) } else { '' }
        }
        if ($text) { $text }
    }
    return @($commands) -join "`n"
}

# The command that starts the remediation of one policy. It runs in the scope of the assignment.
function Get-AerPolicyFixCommand {
    param([Parameter(Mandatory)] $Item)

    $id = "$($Item.AssignmentId)"
    $assignment = ConvertTo-AerShellValue $id
    if (-not $assignment) { return '' }
    $scope = @()
    if ($id -match '^/providers/Microsoft\.Management/managementGroups/([^/]+)/') { $scope = @('--management-group', $Matches[1]) }
    elseif ($id -match '^/subscriptions/([^/]+)/resourceGroups/([^/]+)/providers/') { $scope = @('--subscription', $Matches[1], '--resource-group', $Matches[2]) }
    elseif ($id -match '^/subscriptions/([^/]+)/providers/') { $scope = @('--subscription', $Matches[1]) }
    else { return '' }
    $scopeText = @(for ($i = 0; $i -lt $scope.Count; $i += 2) {
        $value = ConvertTo-AerShellValue $scope[$i + 1]
        if (-not $value) { return '' }
        "$($scope[$i]) $value"
    }) -join ' '
    $reference = ''
    if ($Item.ReferenceId) {
        $value = ConvertTo-AerShellValue "$($Item.ReferenceId)"
        if (-not $value) { return '' }
        $reference = "--definition-reference-id $value"
    }
    return $script:AerRemediation['Policy remediation'].Command.Replace('{scope}', $scopeText).Replace('{assignment}', $assignment).Replace('{reference}', $reference).Trim()
}

# The list that the pages use.
function Get-AerRemediationList {
    foreach ($title in $script:AerRemediation.Keys) {
        $f = $script:AerRemediation[$title]
        [pscustomobject]@{ Title = $title; Command = $f.Command; CommandArc = "$($f.CommandArc)"; Risk = $f.Risk; Note = $f.Note; HelpUrl = $f.Url }
    }
}
