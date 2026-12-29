#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

BeforeAll {
    Get-ChildItem "$PSScriptRoot/../Core/*.ps1", "$PSScriptRoot/../Renderer/*.ps1", "$PSScriptRoot/../Renderer/Assets/*.ps1" | ForEach-Object { . $_.FullName }
    $script:lines = @($AerTranslations['pt-BR'] -split '\r?\n' | Where-Object { $_ })

    # Names of products and words that are the same in Portuguese
    $script:same = 'AMA', 'Analysis Services', 'API Management', 'App Gateway (AGW)', 'App Insights', 'App Service Env', 'App Service Plan', 'Application Gateway',
        'Application Insights', 'Azure Advisor', 'Azure Firewall', 'Azure Monitor Agent', 'Backup', 'Cache', 'Container Apps', 'Container Apps Env', 'Container Instances',
        'Container Registry', 'Cosmos DB', 'Data Explorer', 'Databricks', 'DCEs', 'DCRs', 'DINE / Modify', 'Endpoint', 'Event Hub', 'ExpressRoute', 'Front Door',
        'Front Door (AFD)', 'Function App', 'Gateways', 'HDInsight', 'Item', 'Linux', 'Load Balancer', 'Load Balancer (ALB)', 'Log Analytics', 'Logs', 'Managed Grafana',
        'Managed Redis (Enterprise)', 'MySQL Flexible', 'NoSQL', 'NSG', 'Peering', 'Peerings', 'Peerings (', 'PostgreSQL Flexible', 'Service Fabric', 'SKU',
        'SQL Database', 'SQL Managed Instance', 'Standard', 'Static Web App', 'Status', 'Streams', 'Synapse', 'Table Storage', 'Tags', 'Total', 'Traffic Manager',
        'vCores', 'VNet', 'VM + Arc', 'VMs', 'VNets', 'Web / App Service', 'Web / App Services', 'Web App', 'Windows', 'Workbooks', 'Workspace', "$([char]0x2197) Portal"
}

AfterAll { Set-AerLanguage 'en' }

Describe 'Portuguese' {
    It 'has one translation in each line, with no quotes that would break an attribute' {
        foreach ($line in $lines) { $line | Should -Match '^\S.* => \S'; $line | Should -Not -Match '"' }
        $keys = $lines | ForEach-Object { $_.Substring(0, $_.IndexOf(' => ')) }
        ($keys | Group-Object -CaseSensitive | Where-Object Count -gt 1).Name | Should -BeNullOrEmpty
    }

    It 'keeps the text that the person has to fill in' {
        foreach ($line in $lines) {
            $key, $value = $line -split ' => ', 2
            foreach ($m in [regex]::Matches($key, '<[a-z-]+>')) { $value | Should -Match ([regex]::Escape($m.Value)) }
        }
    }

    It 'has every text of the pages' {
        Set-AerLanguage 'pt-BR'
        $keys = [regex]::Matches((Get-AerAppJs), "\bT\('((?:[^'\\]|\\.)*)'\)") | ForEach-Object { $_.Groups[1].Value }
        $keys += foreach ($p in $AerPages.Values) { $p.Title }
        $keys += foreach ($f in $AerRemediation.GetEnumerator()) { $f.Key; $f.Value.Note }
        $keys.Count | Should -BeGreaterThan 500
        $keys | Where-Object { -not $AerStrings.ContainsKey($_) -and $_ -cnotin $same } | Sort-Object -Unique | Should -BeNullOrEmpty
    }

    It 'uses names that Excel accepts for the sheets' {
        Set-AerLanguage 'pt-BR'
        $data = Complete-AerReportData -ReportData (New-AerSampleReportData) -TagRules (Get-AerSampleTagRules)
        $names = (New-AerWorkbookSheets -ReportData $data).Name
        foreach ($n in $names) { $n.Length | Should -BeLessOrEqual 31; $n | Should -Not -Match '[\[\]:*?/\\]' }
        @($names | Sort-Object -Unique).Count | Should -Be $names.Count
        $names | Should -Contain "Custo por servi$([char]0xE7)o"
    }

    It 'keeps the accents in the PDF' {
        ConvertTo-AerPdfText "Confian$([char]0xE7)a $([char]0x2014) $([char]0x141)$([char]0x17C)" | Should -Be "Confian$([char]0xE7)a - ?z"
    }

    It 'leaves the text as it is in English' {
        Set-AerLanguage 'en'
        Get-AerText 'Overview' | Should -Be 'Overview'
        ConvertTo-AerLocalHtml '<h3>Overview</h3>' | Should -Be '<h3>Overview</h3>'
    }

    It 'does not translate a name that is only part of the text' {
        Set-AerLanguage 'pt-BR'
        ConvertTo-AerLocalHtml '<b title="Overview">Overview</b><i>Overview of x</i>' | Should -Not -Match '>Overview<|"Overview"'
        ConvertTo-AerLocalHtml '<i>Overview of x</i>' | Should -Be '<i>Overview of x</i>'
    }
}
