#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

# Values that Azure leaves out must not turn into entries that do not exist.

BeforeAll {
    function Invoke-AzRestMethod { param($Method, $Path, $Payload) }
    . "$PSScriptRoot/../Core/ResourceGraph.ps1"
    foreach ($name in 'DataCollection', 'LoadBalancers', 'DiagnosticSettings', 'Policy', 'Defender', 'Network') {
        . "$PSScriptRoot/../Collectors/$name.ps1"
    }
    $script:Scope = @{ SubscriptionIds = @('sub-1'); SubscriptionMap = @{ 'sub-1' = 'Production' } }
}

Describe 'Collectors with missing values' {
    It 'shows only the destinations that the data collection rule has' {
        Mock Invoke-AerArgQuery {
            if ($Query -notmatch 'datacollectionrules') { return }
            [pscustomobject]@{
                id = '/subscriptions/sub-1/r/dcr'; name = 'dcr'; subscriptionId = 'sub-1'; dataFlows = ''; dataSources = ''; tags = ''
                destinations = '{"azureMonitorMetrics":{"name":"m"}}'
            }
        }
        $result = Get-AerDataCollection @Scope
        $result.Dcrs[0].Destinations.Type | Should -Be @('Azure Monitor Metrics')
        $result.Graph.Dests.Count         | Should -Be 1
    }

    It 'shows no servers for an empty backend pool, and no endpoints without rules' {
        Mock Invoke-AerArgQuery {
            if ($Query -notmatch 'loadbalancers') { return }
            [pscustomobject]@{
                id = '/lb/1'; name = 'lb-1'; subscriptionId = 'sub-1'; probes = $null
                pools = @([pscustomobject]@{ id = '/pool/1'; properties = [pscustomobject]@{} })
                rules = @([pscustomobject]@{ name = 'http'; properties = [pscustomobject]@{ backendAddressPool = [pscustomobject]@{ id = '/pool/1' } } })
            }
            [pscustomobject]@{ id = '/lb/2'; name = 'lb-2'; subscriptionId = 'sub-1'; pools = $null; rules = $null; probes = $null }
        }
        $json = Get-AerLoadBalancers @Scope | ConvertTo-Json -Depth 10
        $json | Should -Not -Match 'backend NIC'
        $lb2 = ($json | ConvertFrom-Json).PSObject.Properties.Value | ForEach-Object { $_ } | Where-Object { $_.Name -eq 'lb-2' }
        @($lb2.Endpoints | Where-Object { $_ }).Count | Should -Be 0
    }

    It 'lists no log or metric category when the setting has none' {
        Mock Invoke-AerArgQuery {
            if ($Query -match 'type in~') { [pscustomobject]@{ id = '/kv/1'; name = 'kv'; type = 'microsoft.keyvault/vaults'; subscriptionId = 'sub-1' } }
        }
        Mock Invoke-AerArmBatch {
            @{ '0' = ('{"httpStatusCode":200,"content":{"value":[{"name":"s","properties":{"workspaceId":"/w/log","logs":[{"category":"AuditEvent","enabled":true}]}}]}}' | ConvertFrom-Json) }
        }
        $setting = (Get-AerDiagnosticSettings @Scope).Resources[0].Settings[0]
        $setting.LogsEnabled           | Should -Be @('AuditEvent')
        $setting.LogsDisabled.Count    | Should -Be 0
        $setting.MetricsDisabled.Count | Should -Be 0
    }

    It 'says that an exemption without references is for all policies' {
        Mock Invoke-AzRestMethod {
            $query = if ($Payload) { ($Payload | ConvertFrom-Json).query } else { '' }
            $rows = if ($query -match 'policyexemptions') { '[{"id":"/subscriptions/sub-1/e/1","name":"e1","assignmentId":"/a/1","refIds":"","selectors":""}]' }
                    elseif ($query -match 'policyassignments') { '[{"id":"/a/1","name":"a1","defId":"/x/policysetdefinitions/unknown","scope":"/subscriptions/sub-1"}]' }
                    else { '[]' }
            [pscustomobject]@{ StatusCode = 200; Content = '{"data":' + $rows + ',"value":[]}' }
        }
        $result = Get-AerPolicy @Scope
        $result.Exemptions[0].AppliesTo               | Should -Be @('All policies in the assignment')
        $result.Exemptions[0].ReferenceIds.Count      | Should -Be 0
        $result.Exemptions[0].ResourceSelectors.Count | Should -Be 0
        $result.Items[0].Members.Count                | Should -Be 0
    }

    It 'lists no risk factor when Defender sends none' {
        Mock Invoke-AerArgQuery {
            if ($Query -match 'assessments') { [pscustomobject]@{ id = '/subscriptions/sub-1/providers/microsoft.security/assessments/1'; status = 'Unhealthy'; severity = 'High'; title = 'T'; riskFactors = '' } }
        }
        @((Get-AerDefender @Scope).Recommendations[0].RiskFactors).Count | Should -Be 0
    }

    It 'counts only Front Door profiles as Front Door' {
        Mock Invoke-AerArgQuery { }
        $null = Get-AerNetwork @Scope
        Should -Invoke Invoke-AerArgQuery -ParameterFilter { $Query -match 'summarize c = count' -and $Query -match "microsoft.cdn/profiles' or sku.name in~" }
    }
}
