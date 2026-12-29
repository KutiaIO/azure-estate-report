#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

BeforeAll {
    function Invoke-AzRestMethod { param($Method, $Path, $Payload) }
    . "$PSScriptRoot/../Collectors/Spend.ps1"

    # An answer of Cost Management. Each row: cost, dollars, resource, service, currency.
    function New-CostAnswer($Rows, $Next, [switch] $NoUsd) {
        $columns = @('cost'; if (-not $NoUsd) { 'usd' }; 'ResourceId', 'ServiceName', 'Currency')
        $values = @(foreach ($r in $Rows) { , @(if ($NoUsd) { $r[0], $r[2], $r[3], $r[4] } else { $r }) })
        $body = @{ properties = @{ columns = @($columns | ForEach-Object { @{ name = $_ } }); rows = $values; nextLink = $Next } }
        [pscustomobject]@{ StatusCode = 200; Content = ($body | ConvertTo-Json -Depth 8); Headers = $null }
    }
    $script:disk = '/subscriptions/sub-1/resourceGroups/rg-a/providers/Microsoft.Compute/disks/Disk1'
    $script:Scope = @{ SubscriptionIds = @('sub-1', 'sub-2'); SubscriptionMap = @{ 'sub-1' = 'Production'; 'sub-2' = 'Sandbox' }; Today = [datetime]'2026-03-31' }
}

Describe 'Get-AerSpend' {
    It 'adds up the cost of the last 30 full days' {
        Mock Invoke-AzRestMethod {
            if ($Path -match 'sub-1') { New-CostAnswer @(@(30.0, 6.0, $disk, 'Storage', 'BRL'), @(10.0, 2.0, $disk.ToLower(), 'Bandwidth', 'BRL')) }
            else { New-CostAnswer @(, @(60.0, 12.0, '', 'Support', 'BRL')) }
        }
        $r = Get-AerSpend @Scope
        $r.Total | Should -Be 100
        $r.Currency | Should -Be 'BRL'
        $r.PeriodStart, $r.PeriodEnd | Should -Be '2026-03-01', '2026-03-30'
        $r.Subscriptions.SubscriptionName | Should -Be 'Sandbox', 'Production'
        $r.Resources.Count | Should -Be 1
        $r.Resources[0].Cost | Should -Be 40
        $r.Resources[0].Service | Should -Be 'Storage'
        $r.Resources[0].Type | Should -Be 'microsoft.compute/disks'
    }

    It 'uses dollars when the subscriptions are billed in more than one currency' {
        Mock Invoke-AzRestMethod {
            if ($Path -match 'sub-1') { New-CostAnswer @(, @(50.0, 10.0, $disk, 'Storage', 'BRL')) } else { New-CostAnswer @(, @(9.0, 10.0, $disk, 'Storage', 'EUR')) }
        }
        $r = Get-AerSpend @Scope
        $r.Currency, $r.Total, $r.Converted | Should -Be 'USD', 20, $true
    }

    It 'never adds two currencies when the cost in dollars is missing' {
        Mock Invoke-AzRestMethod {
            if ($Payload -match 'CostUSD') { return [pscustomobject]@{ StatusCode = 400; Content = '{}' } }
            if ($Path -match 'sub-1') { New-CostAnswer @(, @(50.0, 0, $disk, 'Storage', 'BRL')) -NoUsd } else { New-CostAnswer @(, @(9.0, 0, $disk, 'Storage', 'USD')) -NoUsd }
        }
        $r = Get-AerSpend @Scope
        $r.Total | Should -Be 9
        $r.FailedSubscriptions.SubscriptionName | Should -Be 'Production'
    }

    It 'waits as long as Azure asks when there are too many requests' {
        $script:calls = 0
        $script:busy = [System.Net.Http.HttpResponseMessage]::new()
        $busy.Headers.Add('x-ms-ratelimit-microsoft.costmanagement-qpu-retry-after', '7')
        Mock Start-Sleep { }
        Mock Invoke-AzRestMethod {
            $script:calls++
            if ($script:calls -eq 1) { return [pscustomobject]@{ StatusCode = 429; Content = ''; Headers = $busy.Headers } }
            New-CostAnswer @(, @(1.0, 1.0, $disk, 'Storage', 'USD'))
        }
        (Get-AerSpend -SubscriptionIds 'sub-1').Total | Should -Be 1
        Should -Invoke Start-Sleep -Times 1 -Exactly -ParameterFilter { $Seconds -eq 7 }
    }

    It 'stops waiting for Cost Management when the time for all the subscriptions ended' {
        Mock Start-Sleep { }
        Mock Invoke-AzRestMethod { [pscustomobject]@{ StatusCode = 429; Content = ''; Headers = $null } }
        { Get-AerSpend -SubscriptionIds 'sub-1', 'sub-2' -MaxWaitMinutes 0 } | Should -Throw '*Too many requests*'
        Should -Invoke Start-Sleep -Times 0 -Exactly
    }

    It 'reads every page of the answer' {
        Mock Invoke-AzRestMethod {
            if ($Path -match 'skiptoken') { New-CostAnswer @(, @(2.0, 2.0, $disk, 'Storage', 'USD')) }
            else { New-CostAnswer @(, @(1.0, 1.0, $disk, 'Storage', 'USD')) -Next 'https://management.azure.com/subscriptions/sub-1/x?$skiptoken=2' }
        }
        (Get-AerSpend -SubscriptionIds 'sub-1').Total | Should -Be 3
    }

    It 'names the subscription that it could not read, and fails when it could read none' {
        Mock Invoke-AzRestMethod {
            if ($Path -match 'sub-1') { return [pscustomobject]@{ StatusCode = 403; Content = '{}' } }
            New-CostAnswer @(, @(5.0, 5.0, $disk, 'Storage', 'USD'))
        }
        $r = Get-AerSpend @Scope
        $r.FailedSubscriptions.SubscriptionName | Should -Be 'Production'
        $r.Total | Should -Be 5
        { Get-AerSpend -SubscriptionIds 'sub-1' } | Should -Throw '*Cost Management Reader*'
    }
}
