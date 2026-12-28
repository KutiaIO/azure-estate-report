#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

BeforeAll {
    function Get-AzContext { }
    function Get-AzSubscription { param($TenantId) }
    . "$PSScriptRoot/../Core/Connect.ps1"
}

Describe 'Resolve-AerContext' {
    BeforeEach {
        Mock Get-AzContext {
            [pscustomobject]@{
                Account = [pscustomobject]@{ Id = 'user@contoso.example' }
                Tenant = [pscustomobject]@{ Id = 'tenant-1'; Domain = $null }
                Environment = [pscustomobject]@{ Name = 'AzureUSGovernment' }
            }
        }
        Mock Get-AzSubscription {
            [pscustomobject]@{ Id = 'AAA'; Name = 'Production'; State = 'Enabled' }
            [pscustomobject]@{ Id = 'bbb'; Name = 'Data Sandbox 2'; State = 'Enabled' }
            [pscustomobject]@{ Id = 'ccc'; Name = 'Old'; State = 'Disabled' }
        }
    }

    It 'keeps only enabled subscriptions' {
        (Resolve-AerContext).SubscriptionIds | Should -Be @('AAA', 'bbb')
    }

    It 'asks only for the subscriptions of the tenant in use' {
        $null = Resolve-AerContext
        Should -Invoke Get-AzSubscription -Times 1 -Exactly -ParameterFilter { $TenantId -eq 'tenant-1' }
    }

    It 'filters by ID without looking at the case' {
        (Resolve-AerContext -SubscriptionId 'aaa').SubscriptionIds | Should -Be @('AAA')
    }

    It 'leaves out a subscription by any part of its name' {
        (Resolve-AerContext -ExcludeSubscriptionName 'sandbox').SubscriptionIds | Should -Be @('AAA')
    }

    It 'fails when no subscription is left' {
        { Resolve-AerContext -SubscriptionId 'zzz' } | Should -Throw
    }

    It 'links to the portal of the cloud in use' {
        (Resolve-AerContext).PortalUrl | Should -Be 'https://portal.azure.us'
    }
}
