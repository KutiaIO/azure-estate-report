#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

# Savings, score, tag rules and fix commands

BeforeAll { Get-ChildItem "$PSScriptRoot/../Core/*.ps1" | ForEach-Object { . $_.FullName } }

Describe 'Add-AerSavings' {
    BeforeEach {
        $script:data = [pscustomobject]@{
            spend = [pscustomobject]@{ Currency = 'BRL'; Total = 100; FailedSubscriptions = @(); Resources = @(
                [pscustomobject]@{ Id = '/s/disk1'; Cost = 10.5 }, [pscustomobject]@{ Id = '/s/osdisk'; Cost = 20 }) }
            cost  = [pscustomobject]@{ Items = @(
                [pscustomobject]@{ Title = 'Orphaned managed disks'; Count = 1; Resources = @([pscustomobject]@{ Id = '/S/Disk1'; SubscriptionName = 'Prod' }) }
                [pscustomobject]@{ Title = 'Stopped VMs still provisioned'; Count = 1; Resources = @([pscustomobject]@{ Id = '/s/vm'; SubscriptionName = 'Prod'; RelatedIds = @('/s/osdisk') }) }) }
        }
    }

    It 'gives the saving of each finding, and the disks for a stopped VM' {
        Add-AerSavings $data
        $data.cost.Items.MonthlySavings | Should -Be 10.5, 20
        $data.cost.MonthlySavings | Should -Be 30.5
        $data.cost.SavingsPartial | Should -BeFalse
    }

    It 'says that the saving is not complete when a subscription could not be read' {
        $data.spend.FailedSubscriptions = @([pscustomobject]@{ SubscriptionName = 'Prod' })
        Add-AerSavings $data
        $data.cost.Items[0].Resources[0].MonthlyCost | Should -BeNullOrEmpty
        $data.cost.SavingsPartial | Should -BeTrue
    }

    It 'shows no amount without the cost' {
        $data.spend = $null
        Add-AerSavings $data
        $null -eq $data.cost.MonthlySavings | Should -BeTrue
    }
}

Describe 'Tag rules' {
    BeforeAll {
        $script:file = Join-Path $TestDrive 'rules.json'
        function Set-Rules($Text) { Set-Content -LiteralPath $file -Value $Text; Import-AerTagRules $file }
        function New-Res($Name, $Tags, $Type = 'microsoft.compute/disks') { [pscustomobject]@{ name = $Name; type = $Type; resourceGroup = 'rg'; subscriptionId = 'S1'; tags = $Tags; id = "/$Name" } }
    }

    It 'reads the example of the repository' {
        (Import-AerTagRules "$PSScriptRoot/../examples/tag-rules.json").Required.Count | Should -BeGreaterThan 0
    }

    It 'explains what is wrong in the file' {
        { Import-AerTagRules (Join-Path $TestDrive 'none.json') } | Should -Throw '*not found*'
        { Set-Rules 'not json' } | Should -Throw '*not valid JSON*'
        { Set-Rules '{}' } | Should -Throw '*no rules*'
        { Set-Rules '{"required":["owner","Owner"]}' } | Should -Throw '*more than once*'
        { Set-Rules '{"required":[{"name":"a","pattern":"("}]}' } | Should -Throw '*regular expression*'
    }

    It 'finds the missing tags and the values that are not accepted' {
        $rules = Set-Rules '{"required":["owner",{"name":"env","allowed":["prod"]},{"name":"cc","pattern":"^cc-[0-9]+$"}],"excludeTypes":["microsoft.network/*"]}'
        $r = Get-AerTagCompliance -Rules $rules -SubscriptionMap @{ s1 = 'Prod' } -Resources @(
            New-Res 'good' @{ Owner = 'x'; env = 'prod'; cc = 'cc-1' }
            New-Res 'none' $null
            New-Res 'bad' ([pscustomobject]@{ owner = ' '; env = 'Prod'; cc = 'x' })
            New-Res 'net' $null 'Microsoft.Network/virtualNetworks')
        $r.Evaluated, $r.Excluded, $r.Compliant, $r.Percent | Should -Be 3, 1, 1, 33
        ($r.Resources | Where-Object Name -eq 'none').MissingTags | Should -Be 'owner', 'env', 'cc'
        ($r.Resources | Where-Object Name -eq 'bad').MissingTags | Should -Be 'owner'
        ($r.Resources | Where-Object Name -eq 'bad').InvalidTags.TagName | Should -Be 'env', 'cc'
    }

    It 'only counts the tags without rules' {
        $r = Get-AerTagCompliance -Resources @((New-Res 'a' @{ x = '1' }), (New-Res 'b' $null))
        $r.HasRules | Should -BeFalse
        $r.TaggedPercent | Should -Be 50
        $r.Resources.Count | Should -Be 0
    }
}

Describe 'Get-AerScore' {
    BeforeAll {
        $script:data = [pscustomobject]@{
            metadata = [pscustomobject]@{ GeneratedAt = '2026-02-01 00:00:00 UTC' }
            advisor  = [pscustomobject]@{ Scores = @([pscustomobject]@{ Category = 'Security'; Score = 60 }, [pscustomobject]@{ Category = 'Reliability'; Score = 90 }) }
            defender = [pscustomobject]@{ Summary = [pscustomobject]@{ Healthy = 80; Unhealthy = 20 } }
        }
    }

    It 'is the average of the signals, and leaves out what could not be read' {
        $s = Get-AerScore -ReportData $data
        ($s.Pillars | Where-Object Pillar -eq 'Security').Score | Should -Be 70
        $null -eq ($s.Pillars | Where-Object Pillar -eq 'Cost').Score | Should -BeTrue
        $s.Overall | Should -Be 80
    }

    It 'gives the change only when both reports have the same signals' {
        $before = Get-AerScore -ReportData $data
        $before.Pillars[0].Score = 65; $before.Overall = 75
        (Get-AerScore -ReportData $data -PreviousData ([pscustomobject]@{ score = $before })).Change | Should -Be 5
        $before.Signals = @($before.Signals | Select-Object -Skip 1)
        $null -eq (Get-AerScore -ReportData $data -PreviousData ([pscustomobject]@{ score = $before })).Change | Should -BeTrue
    }

    It 'keeps the history of the earlier reports' {
        $before = Get-AerScore -ReportData $data
        $before.History[0].GeneratedAt = '2026-01-01 00:00:00 UTC'
        (Get-AerScore -ReportData $data -PreviousData ([pscustomobject]@{ score = $before })).History.Count | Should -Be 2
    }
}

Describe 'Fix commands' {
    It 'puts the ID in single quotes' {
        Get-AerFixCommand 'Orphaned managed disks' ([pscustomobject]@{ Id = '/subscriptions/s/resourceGroups/rg (1)/x' }) | Should -Be "az disk delete --ids '/subscriptions/s/resourceGroups/rg (1)/x'"
    }

    It 'gives no command for a value that could run something else: <_>' -ForEach "x'; rm -rf / #", 'a$(id)', 'a"b', 'a;b', 'a|b', 'a&b', '--yes', ([string][char]96 + 'id'), "a`nb", "a$([char]0x2019)b" {
        Get-AerFixCommand 'Orphaned managed disks' ([pscustomobject]@{ Id = $_ }) | Should -BeNullOrEmpty
        ConvertTo-AerShellValue $_ | Should -BeNullOrEmpty
    }

    It 'gives one command for each rule of an NSG' {
        $r = [pscustomobject]@{ Id = '/subscriptions/s/x'; Name = 'nsg'; ResourceGroup = 'rg'; Details = @('allow-1', 'allow-2') }
        @((Get-AerFixCommand 'NSGs with inbound Any/Any rules' $r) -split "`n").Count | Should -Be 2
    }

    It 'runs the remediation in the scope of the assignment' {
        Get-AerPolicyFixCommand ([pscustomobject]@{ AssignmentId = '/providers/Microsoft.Management/managementGroups/root/providers/Microsoft.Authorization/policyAssignments/a'; ReferenceId = 'ref' }) |
            Should -Match "--management-group 'root' .*--definition-reference-id 'ref'$"
        Get-AerPolicyFixCommand ([pscustomobject]@{ AssignmentId = '/subscriptions/s/resourceGroups/rg/providers/Microsoft.Authorization/policyAssignments/a' }) | Should -Match "--subscription 's' --resource-group 'rg'"
        Get-AerPolicyFixCommand ([pscustomobject]@{ AssignmentId = "/subscriptions/s'x/providers/y" }) | Should -BeNullOrEmpty
    }

    It 'has a command for every finding of the collectors' {
        $source = Get-Content "$PSScriptRoot/../Collectors/Cost.ps1", "$PSScriptRoot/../Collectors/Security.ps1" -Raw
        $titles = [regex]::Matches(($source -join ''), "Title\s*=\s*'([^']+)'") | ForEach-Object { $_.Groups[1].Value }
        @($titles).Count | Should -Be 9
        foreach ($t in $titles) { $AerRemediation.Contains($t) | Should -BeTrue -Because $t }
    }
}
