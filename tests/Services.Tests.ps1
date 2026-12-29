#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

# The catalog of services, the topology, and the collectors of services and operations.

BeforeAll {
    function Invoke-AzRestMethod { param($Method, $Path, $Payload) }
    Get-ChildItem "$PSScriptRoot/../Core/*.ps1", "$PSScriptRoot/../Renderer/*.ps1", "$PSScriptRoot/../Renderer/Assets/*.ps1" | ForEach-Object { . $_.FullName }
    . "$PSScriptRoot/../Collectors/Services.ps1"
    . "$PSScriptRoot/../Collectors/Operations.ps1"
    $script:Sub = '11111111-1111-1111-1111-111111111111'
    $script:Scope = @{ SubscriptionIds = @($Sub); SubscriptionMap = @{ $Sub = 'Production' } }
    $script:Net = "/subscriptions/$Sub/resourceGroups/rg/providers/Microsoft.Network"
    function New-Row([string] $Id, $Properties, [hashtable] $More = @{}) {
        $row = @{ id = $Id; name = ($Id -split '/')[-1]; type = (($Id -split '/providers/')[-1] -replace '/[^/]+$').ToLowerInvariant(); subscriptionId = $Sub; resourceGroup = 'rg'; location = 'eastus'; properties = $Properties } + $More
        $row | ConvertTo-Json -Depth 20 | ConvertFrom-Json
    }
}

Describe 'Catalog of services' {
    It 'has a category, a name and fields for each type, and no type twice' {
        $catalog = Get-AerServiceCatalog
        $catalog.Count | Should -BeGreaterThan 90
        $catalog | Where-Object { -not $_.Category -or -not $_.Service -or $_.Type -notmatch '^microsoft\.[a-z./]+$' -or -not $_.Fields.Count } | Should -BeNullOrEmpty
        $catalog | Group-Object { "$($_.Type)|$($_.KindPattern)" } | Where-Object Count -gt 1 | Should -BeNullOrEmpty
        foreach ($entry in $catalog) { ($entry.Fields.Label | Group-Object | Where-Object Count -gt 1).Name | Should -BeNullOrEmpty -Because $entry.Service }
    }

    It 'reads no property that can hold a secret' {
        $paths = (Get-AerServiceCatalog).Fields.Paths | ForEach-Object { $_ -join '.' }
        $paths | Where-Object { $_ -match 'password(?!Auth$)|connectionString|primaryKey|instrumentationKey|environmentVariables|\.env\b|sharedKey$|secret\.value' } | Should -BeNullOrEmpty
        $data = New-AerSampleReportData
        $data | ConvertTo-Json -Depth 20 | Should -Not -Match 'must-not-show'
    }

    It 'keeps the ID of a resource that another one uses' {
        $row = New-Row "$Net/networkInterfaces/nic-1" @{ virtualMachine = @{ id = "/subscriptions/$Sub/resourceGroups/rg/providers/Microsoft.Compute/virtualMachines/vm-1" } }
        $service = @(ConvertTo-AerServices -Rows @($row) -SubscriptionMap $Scope.SubscriptionMap)
        $service.Count | Should -Be 1
        $service[0].Items[0].SubscriptionName | Should -Be 'Production'
        $detail = $service[0].Items[0].Details | Where-Object value -eq 'vm-1'
        @($detail.ids)[0] | Should -BeLike '*/virtualMachines/vm-1'
    }

    It 'gives nothing for an environment without resources' { @(ConvertTo-AerServices -Rows @()).Count | Should -Be 0 }
}

Describe 'Topology' {
    It 'puts the resources in their subnets, and shows a peering once' {
        $a = New-Row "$Net/virtualNetworks/a" @{ addressSpace = @{ addressPrefixes = @('10.0.0.0/16') }; subnets = @(@{ id = "$Net/virtualNetworks/a/subnets/s1"; name = 's1'; properties = @{ addressPrefix = '10.0.1.0/24' } })
            virtualNetworkPeerings = @(@{ name = 'p'; properties = @{ peeringState = 'Connected'; remoteVirtualNetwork = @{ id = "$Net/virtualNetworks/b" } } }) }
        $b = New-Row "$Net/virtualNetworks/b" @{ virtualNetworkPeerings = @(@{ name = 'p'; properties = @{ peeringState = 'Connected'; remoteVirtualNetwork = @{ id = "$Net/virtualNetworks/a" } } }) }
        $firewall = New-Row "$Net/azureFirewalls/fw" @{ ipConfigurations = @(@{ properties = @{ privateIPAddress = '10.0.1.4'; subnet = @{ id = "$Net/virtualNetworks/a/subnets/s1" } } }) }
        $rows = @($a, $b, $firewall)
        $topology = New-AerTopology -Rows $rows -Services @(ConvertTo-AerServices -Rows $rows) -SubscriptionMap $Scope.SubscriptionMap
        $topology.Networks.Count | Should -Be 2
        $topology.Peerings.Count | Should -Be 1
        $subnet = ($topology.Networks | Where-Object Name -eq 'a').Subnets[0]
        $subnet.Prefix | Should -Be '10.0.1.0/24'
        $subnet.Resources[0].Name | Should -Be 'fw'
        @(($topology.Networks | Where-Object Name -eq 'b').Subnets).Count | Should -Be 0
    }

    It 'works without networks' { @((New-AerTopology -Rows @() -Services @() -SubscriptionMap @{}).Networks).Count | Should -Be 0 }
}

Describe 'Services collector' {
    It 'asks for smaller pages when the answer is too large' {
        Mock Invoke-AerArgQuery {
            if ($Query -notlike 'resources |*') { return }
            if ($PageSize -gt 50) { throw 'ResponsePayloadTooLarge' }
            New-Row "$Net/virtualNetworks/a" @{}
        }
        $result = Get-AerServices @Scope
        $result.Services.Total | Should -Be 1
        $result.Services.FailedChecks.Count | Should -Be 0
    }

    It 'names the part that failed, and keeps the rest' {
        Mock Invoke-AerArgQuery { if ($Query -like 'networkresources*') { throw 'BadRequest' }; if ($Query -like 'resources |*') { New-Row "$Net/virtualNetworks/a" @{} } }
        $result = Get-AerServices @Scope -WarningAction SilentlyContinue
        $result.Services.FailedChecks | Should -Be @('Firewall rule collection groups')
        $result.Topology.Networks.Count | Should -Be 1
    }
}

Describe 'Operations collector' {
    It 'finds the machines without a backup, whatever the case of the ID' {
        $vm = "/subscriptions/$Sub/resourceGroups/rg/providers/Microsoft.Compute/virtualMachines"
        Mock Invoke-AerArmBatch { @{} }
        Mock Invoke-AerArgQuery {
            if ($Query -like '*recoveryservicesresources*') { [pscustomobject]@{ id = "/subscriptions/$Sub/resourceGroups/rg/providers/Microsoft.RecoveryServices/vaults/rsv/x/y"; name = 'y'; subscriptionId = $Sub; friendly = 'vm-1'; source = "$vm/VM-1"; policy = '/a/daily'; state = 'Protected' } }
            elseif ($Query -like '*virtualmachines*project id, name*') { foreach ($n in 'vm-1', 'vm-2') { [pscustomobject]@{ id = "$vm/$n"; name = $n; subscriptionId = $Sub; resourceGroup = 'rg'; location = 'eastus' } } }
        }
        $backup = (Get-AerOperations @Scope).Backup
        $backup.Items[0].Vault | Should -Be 'rsv'
        $backup.Unprotected.Name | Should -Be 'vm-2'
        $backup.TotalVMs | Should -Be 2
    }

    It 'does not say that machines have no backup when the backups were not read' {
        Mock Invoke-AerArmBatch { @{} }
        Mock Invoke-AerArgQuery { if ($Query -like '*recoveryservicesresources*') { throw 'Forbidden' } }
        $backup = (Get-AerOperations @Scope -WarningAction SilentlyContinue).Backup
        $backup.Unprotected | Should -BeNullOrEmpty
        $backup.FailedChecks | Should -Be @('Backup items')
    }

    It 'joins the subscriptions of the same event, and reads quotas and reservations' {
        Mock Invoke-AerArgQuery {
            if ($Query -like '*servicehealthresources*') { foreach ($s in $Sub, 'other') { [pscustomobject]@{ subscriptionId = $s; trackingId = 'T1'; eventType = 'ServiceIssue'; status = 'Active'; title = 'x'; impact = @([pscustomobject]@{ ImpactedService = 'Storage'; ImpactedRegions = @([pscustomobject]@{ ImpactedRegion = 'East US' }) }) } } }
            elseif ($Query -like '*summarize total*') { [pscustomobject]@{ subscriptionId = $Sub; location = 'eastus' } }
        }
        Mock Invoke-AerArmBatch {
            $out = @{}
            foreach ($r in $Requests) {
                $content = if ($r.url -like '*usages*') { '{"value":[{"name":{"localizedValue":"Cores"},"currentValue":9,"limit":10},{"name":{"localizedValue":"Zero"},"currentValue":0,"limit":10}]}' }
                    else { '{"value":[{"sku":"D2","location":"eastus","properties":{"term":"P1Y","recommendedQuantity":2,"netSavings":10.5}},{"sku":"D4","properties":{"term":"P3Y","netSavings":{"value":20,"currency":"BRL"}}}]}' }
                $out[$r.name] = [pscustomobject]@{ httpStatusCode = 200; content = ($content | ConvertFrom-Json) }
            }
            $out
        }
        $result = Get-AerOperations @Scope
        $result.ServiceHealth.Events.Count | Should -Be 1
        $result.ServiceHealth.Events[0].Subscriptions | Should -Be @('Production', 'other')
        $result.ServiceHealth.Events[0].Regions | Should -Be @('East US')
        $result.Capacity.Quotas.Quota | Should -Be 'Cores'
        $result.Capacity.Quotas[0].Percent | Should -Be 90
        $result.Capacity.Reservations.Savings | Should -Be @(20, 10.5)
    }
}

Describe 'Columns of the workbook' {
    It 'names column <Index> as <Letters>' -ForEach @(
        @{ Index = 1; Letters = 'A' }, @{ Index = 26; Letters = 'Z' }, @{ Index = 27; Letters = 'AA' }, @{ Index = 53; Letters = 'BA' }, @{ Index = 703; Letters = 'AAA' }
    ) { ConvertTo-AerColumnLetter $Index | Should -Be $Letters }
}

Describe 'Rows of the workbook' {
    It 'writes text, numbers, empty values and translated words' {
        $sheet = New-AerSimpleWorkbookSheet -Name 'x' -Title 'x' -Columns @(
            [pscustomobject]@{ Header = 'A'; Key = 'A' }, [pscustomobject]@{ Header = 'B'; Key = 'B' }, [pscustomobject]@{ Header = 'C'; Key = 'C' },
            [pscustomobject]@{ Header = 'D'; Expression = { param($r) $r.A + '!' } }, [pscustomobject]@{ Header = 'E'; Key = 'E' }
        ) -Items @([pscustomobject]@{ A = '<b>&'; B = 1.5; C = $null; E = $true })
        $xml = [xml](ConvertTo-AerWorksheetXml $sheet)
        $cells = $xml.worksheet.sheetData.row[4].c
        $cells.r | Should -Be @('A5', 'B5', 'C5', 'D5', 'E5')
        $cells[0].is.t | Should -Be '<b>&'
        $cells[1].v | Should -Be '1.5'
        $cells[1].s | Should -Be '8'
        $cells[2].HasChildNodes | Should -BeFalse
        $cells[3].is.t | Should -Be '<b>&!'
        $cells[4].is.t | Should -Be 'Yes'
    }
}

Describe 'Support requests' {
    BeforeEach { Mock Invoke-AerArgQuery { } }

    It 'reads every page of each subscription' {
        Mock Invoke-AerArmBatch {
            $out = @{}
            foreach ($r in $Requests) {
                $content = if ($r.url -like '*supportTickets*page2*') { '{"value":[{"properties":{"supportTicketId":"2","title":"b","status":"Closed","createdDate":"2026-01-02T10:00:00Z"}}]}' }
                    elseif ($r.url -like '*supportTickets*') { '{"value":[{"properties":{"supportTicketId":"1","title":"a","status":"Open","createdDate":"2026-01-03T10:00:00Z"}}],"nextLink":"https://management.azure.com/subscriptions/x/providers/Microsoft.Support/supportTickets?page2"}' }
                    else { '{"value":[]}' }
                $out[$r.name] = [pscustomobject]@{ httpStatusCode = 200; content = ($content | ConvertFrom-Json) }
            }
            $out
        }
        $health = (Get-AerOperations @Scope).ServiceHealth
        $health.Tickets.Ticket | Should -Be @('1', '2')
        $health.Tickets[0].SubscriptionName | Should -Be 'Production'
        $health.FailedChecks.Count | Should -Be 0
        Should -Invoke Invoke-AerArgQuery -Times 0 -Exactly -ParameterFilter { $Query -like '*supportresources*' }
    }

    It 'says on the page that they were not read' {
        Mock Invoke-AerArmBatch { $out = @{}; foreach ($r in $Requests) { $out[$r.name] = [pscustomobject]@{ httpStatusCode = $(if ($r.url -like '*supportTickets*') { 403 } else { 200 }); content = $null } }; $out }
        (Get-AerOperations @Scope -WarningAction SilentlyContinue).ServiceHealth.FailedChecks | Should -Be @('Support requests')
    }
}

Describe 'Report with the services' {
    BeforeAll { $script:Data = Complete-AerReportData -ReportData (New-AerSampleReportData) }

    It 'adds the used capacity to the storage accounts' {
        $storage = $Data.services.Services | Where-Object Type -eq 'microsoft.storage/storageaccounts'
        $storage.Fields | Should -Contain 'Used capacity (GB)'
        $storage.Items.Details.label | Should -Contain 'Used capacity (GB)'
    }

    It 'writes the properties to a file of their own' {
        New-AerReportSite -ReportData $Data -OutputPath "$TestDrive/site" | Out-Null
        $services = Get-Content "$TestDrive/site/assets/services.js" -Raw
        $services | Should -Match '^window\.AerServices = \{'
        (Get-Content "$TestDrive/site/assets/data.js" -Raw) | Should -Not -Match '"Fields":'
        (Get-Content "$TestDrive/site/topology.html" -Raw) | Should -Match 'id="topo-graph"'
    }

    It 'has a sheet with a unique name for each service' {
        $names = (New-AerWorkbookSheets -ReportData $Data).Name
        ($names | Group-Object | Where-Object Count -gt 1).Name | Should -BeNullOrEmpty
        foreach ($name in $names) { $name.Length | Should -BeLessOrEqual 31; $name | Should -Not -Match '[\[\]:*?/\\]' }
        foreach ($name in 'Service Health', 'Backup', 'Quotas', 'Reservations', 'Key vaults', 'Security rules - Network securit') { $names | Should -Contain $name.Substring(0, [math]::Min(31, $name.Length)) }
    }

    It 'hides the names in the new sections when it is anonymous' {
        $names = @($Data.services.Services.Items.Name) + $Data.topology.Networks.Name + $Data.topology.Sites.Name + $Data.backup.Items.Name + $Data.serviceHealth.Tickets.Title + $Data.serviceHealth.Tickets.Ticket + $Data.serviceHealth.Events.TrackingId
        $hidden = ConvertTo-AerAnonymousReport -ReportData $Data
        $json = $hidden | Select-Object services, topology, serviceHealth, backup, capacity | ConvertTo-Json -Depth 20
        foreach ($name in ($names | Where-Object { $_.Length -ge 6 } | Sort-Object -Unique)) { $json | Should -Not -Match "(?<![\w-])$([regex]::Escape($name))(?![\w-])" }
        $json | Should -Not -Match '\b(10|20|192|198|203)\.\d+\.\d+\.\d+\b'
        $hidden.services.Services[0].Service | Should -Be $Data.services.Services[0].Service
        # The parts still point to each other
        $hidden.services.Services.Items.Id | Should -Contain $hidden.topology.Networks[0].Id
    }
}
