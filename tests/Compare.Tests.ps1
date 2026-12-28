#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

BeforeAll {
    . "$PSScriptRoot/../Core/SampleData.ps1"
    . "$PSScriptRoot/../Core/Anonymize.ps1"
    . "$PSScriptRoot/../Core/Compare.ps1"
    $script:current  = New-AerSampleReportData -ModuleVersion '0.0.0'
    $script:previous = New-AerSamplePreviousData $script:current
}

Describe 'Get-AerReportChanges' {
    BeforeAll { $script:changes = Get-AerReportChanges -Previous $script:previous -Current $script:current }

    It 'finds the resources that were added and removed' {
        $changes.Added   | Should -Be 3
        $changes.Removed | Should -Be 1
        ($changes.Resources | Where-Object Change -eq 'Removed').Name | Should -Be 'old-test-01'
    }

    It 'says what changed in a resource' {
        $changes.Resources.Difference | Should -Contain 'Tags'
        $changes.Resources.Difference -match '^Size: Standard_D8s_v5 to ' | Should -Not -BeNullOrEmpty
    }

    It 'shows the totals and findings that moved' {
        ($changes.Metrics | Where-Object Metric -eq 'General findings').Change | Should -Be -3
        @($changes.Findings).Count | Should -Be 2
    }

    It 'finds nothing between a report and itself' {
        $same = $current | ConvertTo-Json -Depth 20 | ConvertFrom-Json -Depth 100
        $result = Get-AerReportChanges -Previous $same -Current $current
        $result.Resources.Count | Should -Be 0
        $result.Findings.Count  | Should -Be 0
    }

    It 'does not count the resources of a subscription that is only in one report' {
        $other = $previous | ConvertTo-Json -Depth 20 | ConvertFrom-Json -Depth 100
        $id = @($other.inventory.SubscriptionMap.PSObject.Properties.Name)[0]
        $other.inventory.SubscriptionMap.PSObject.Properties.Remove($id)
        $result = Get-AerReportChanges -Previous $other -Current $current
        $result.AddedSubscriptions.Count | Should -Be 1
        $result.Resources.SubscriptionName | Should -Not -Contain $result.AddedSubscriptions[0]
    }

    It 'leaves out a section that failed in one of the runs' {
        $failed = $previous | ConvertTo-Json -Depth 20 | ConvertFrom-Json -Depth 100
        $failed.security = $null
        (Get-AerReportChanges -Previous $failed -Current $current).Metrics.Metric | Should -Not -Contain 'General findings'
    }
}

Describe 'Import-AerReportData' {
    It 'reads the data back from a report' {
        $folder = New-Item -ItemType Directory (Join-Path $TestDrive 'r/assets') -Force
        "window.AerData = $($current | ConvertTo-Json -Depth 20 -Compress);" | Out-File (Join-Path $folder 'data.js')
        (Import-AerReportData (Join-Path $TestDrive 'r')).inventory.TotalResources | Should -Be $current.inventory.TotalResources
    }

    It 'refuses a folder without a report, and a report without real names' {
        { Import-AerReportData (Join-Path $TestDrive 'nothing') } | Should -Throw '*No report found*'
        'window.AerData = {"metadata":{"Anonymized":true}};' | Out-File (Join-Path $TestDrive 'data.js')
        { Import-AerReportData (Join-Path $TestDrive 'data.js') } | Should -Throw '*no real names*'
    }
}

Describe 'ConvertTo-AerAnonymousReport' {
    BeforeAll {
        $script:anonymous = Complete-AerReportData -ReportData $current -PreviousData $previous -Anonymize
        $script:json = $anonymous | ConvertTo-Json -Depth 20
    }

    It 'leaves no name, ID or address of the estate' {
        $known = @($current.inventory.ResourceList.name) + @($current.inventory.ResourceList.resourceGroup) +
            @($current.inventory.ResourceList.subscriptionId) + @($current.structure.ManagementGroups.Id) +
            @($current.virtualMachines.VirtualMachines.PrivateIp) + @($current.virtualMachines.VirtualMachines.PublicIp) +
            @($current.metadata.Account, $current.metadata.TenantDomain, 'old-test-01', 'contoso')
        $left = @($known | Where-Object { $_ } | Sort-Object -Unique | Where-Object { $json -match "(?<![\w-])$([regex]::Escape($_))(?![\w-])" })
        $left | Should -BeNullOrEmpty
    }

    It 'hides a property that it does not know' {
        $data = [pscustomobject]@{ metadata = [pscustomobject]@{}; SomethingNew = 'secret-project' }
        (ConvertTo-AerAnonymousReport $data).SomethingNew | Should -Be 'resource-1'
    }

    It 'gives the same label to the same resource everywhere' {
        $id = $anonymous.virtualMachines.VirtualMachines[0].Id
        $anonymous.inventory.ResourceList.id | Should -Contain $id
    }

    It 'keeps types, regions and counts' {
        $anonymous.inventory.TotalResources | Should -Be $current.inventory.TotalResources
        $anonymous.inventory.ResourceList.type | Should -Be $current.inventory.ResourceList.type
        $anonymous.inventory.ResourceList.location | Should -Be $current.inventory.ResourceList.location
    }
}
