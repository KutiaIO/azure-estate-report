#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

BeforeAll {
    function Get-AzContext { }
    function Get-AzAccessToken { }
    function Connect-AzAccount { param([switch] $UseDeviceAuthentication, $Tenant, $Environment) }
    function Get-AzSubscription { param($TenantId) }
    . "$PSScriptRoot/../Core/Connect.ps1"
}

Describe 'Resolve-AerContext' {
    BeforeEach {
        Mock Get-AzAccessToken { 'token' }
        Mock Connect-AzAccount { $script:signedIn = $true }
        Mock Start-Process { }
        Mock Write-Host { }
        Mock Test-AerInteractive { $true }
        $script:signedIn = $false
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

    It 'does not ask to sign in when the session works' {
        $null = Resolve-AerContext
        Should -Not -Invoke Connect-AzAccount
    }

    It 'signs in with a device code when there is no session' {
        Mock Get-AzContext { if ($script:signedIn) { [pscustomobject]@{ Account = [pscustomobject]@{ Id = 'user@contoso.example' }; Tenant = [pscustomobject]@{ Id = 'tenant-1' } } } }
        (Resolve-AerContext).Account | Should -Be 'user@contoso.example'
        Should -Invoke Connect-AzAccount -Times 1 -Exactly -ParameterFilter { $UseDeviceAuthentication -and -not $Tenant }
        Should -Invoke Start-Process -Times 1 -Exactly
    }

    It 'signs in again to the same tenant and cloud when the session has expired' {
        Mock Get-AzAccessToken { throw 'Your credentials have expired' }
        $null = Resolve-AerContext
        Should -Invoke Connect-AzAccount -Times 1 -Exactly -ParameterFilter { $UseDeviceAuthentication -and $Tenant -eq 'tenant-1' -and $Environment -eq 'AzureUSGovernment' }
    }

    It 'stops when nobody can type the code' {
        Mock Get-AzContext { }
        Mock Test-AerInteractive { $false }
        { Resolve-AerContext } | Should -Throw '*Not signed in*'
        Should -Not -Invoke Connect-AzAccount
    }

    It 'says when the account has no subscription, and not that the filters are wrong' {
        Mock Get-AzSubscription { }
        { Resolve-AerContext } | Should -Throw '*has no enabled subscription*'
    }

    It 'links to the portal of the cloud in use' {
        (Resolve-AerContext).PortalUrl | Should -Be 'https://portal.azure.us'
    }
}
