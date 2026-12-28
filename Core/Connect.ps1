# Azure portal of the cloud that the session is signed in to.
function Get-AerPortalUrl {
    param([string] $EnvironmentName)
    switch ($EnvironmentName) {
        'AzureUSGovernment' { 'https://portal.azure.us' }
        'AzureChinaCloud'   { 'https://portal.azure.cn' }
        default             { 'https://portal.azure.com' }
    }
}

function Resolve-AerContext {
    [CmdletBinding()]
    param(
        [string[]] $SubscriptionId,
        [string[]] $ExcludeSubscriptionName = @()
    )

    $context = Get-AzContext -ErrorAction SilentlyContinue
    if ($null -eq $context -or $null -eq $context.Account) {
        Write-Host "No Azure context found. Launching interactive login..." -ForegroundColor Yellow
        Connect-AzAccount -ErrorAction Stop | Out-Null
        $context = Get-AzContext -ErrorAction Stop
    }

    # Without the tenant, Get-AzSubscription also lists the other tenants of the account, which this session cannot query.
    $tenant = if ($context.Tenant.Id) { @{ TenantId = $context.Tenant.Id } } else { @{} }
    $subs = @(Get-AzSubscription @tenant -ErrorAction Stop | Where-Object { $_.State -eq 'Enabled' })

    if ($SubscriptionId -and $SubscriptionId.Count -gt 0) {
        $wanted = @($SubscriptionId | ForEach-Object { $_.Trim().ToLowerInvariant() })
        $subs   = @($subs | Where-Object { $wanted -contains $_.Id.ToLowerInvariant() })
    }

    foreach ($pattern in $ExcludeSubscriptionName) {
        if (-not [string]::IsNullOrWhiteSpace($pattern)) {
            $subs = @($subs | Where-Object { $_.Name -notlike "*$pattern*" })
        }
    }

    if ($subs.Count -eq 0) { throw "No enabled subscriptions match the provided filters." }

    $map = @{}
    foreach ($s in $subs) { $map[$s.Id.ToLowerInvariant()] = $s.Name }

    return [pscustomobject]@{
        TenantId        = $context.Tenant.Id
        TenantDomain    = $context.Tenant.Domain ?? $context.Tenant.Id
        Account         = $context.Account.Id
        PortalUrl       = Get-AerPortalUrl "$($context.Environment.Name)"
        Subscriptions   = @($subs)
        SubscriptionIds = @($subs | ForEach-Object { $_.Id })
        SubscriptionMap = $map
    }
}
