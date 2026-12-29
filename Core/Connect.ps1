# Azure portal of the cloud that the session is signed in to.
function Get-AerPortalUrl {
    param([string] $EnvironmentName)
    switch ($EnvironmentName) {
        'AzureUSGovernment' { 'https://portal.azure.us' }
        'AzureChinaCloud'   { 'https://portal.azure.cn' }
        default             { 'https://portal.azure.com' }
    }
}

# Get-AzContext also returns a session that has expired, and Get-AzSubscription then finds nothing.
# Asking for a token is what tells if the session still works.
function Test-AerSession {
    param($Context)
    if (-not $Context -or -not $Context.Account) { return $false }
    try { $null = Get-AzAccessToken -ErrorAction Stop -WarningAction SilentlyContinue; $true } catch { $false }
}

# Signs in with a device code. The browser opens on the page that asks for the code, and Azure PowerShell prints it.
function Connect-AerAccount {
    param($Context)

    # Nobody can type the code in a scheduled run, and it would wait until the code expires.
    if (-not (Test-AerInteractive)) {
        throw 'Not signed in to Azure. Run Connect-AzAccount with a service principal or a managed identity before Invoke-AerReport.'
    }

    $reason = if ($Context) { 'Your Azure session has expired.' } else { 'You are not signed in to Azure.' }
    Write-Host "  ! $reason Sign in on the page that opens, with the code below." -ForegroundColor Yellow

    # The same tenant and cloud as the expired session.
    $params = @{ UseDeviceAuthentication = $true; ErrorAction = 'Stop' }
    if ($Context.Tenant.Id)        { $params.Tenant = $Context.Tenant.Id }
    if ($Context.Environment.Name) { $params.Environment = $Context.Environment.Name }

    # The other clouds have their own page, and the message with the code has its address.
    if ("$($Context.Environment.Name)" -in '', 'AzureCloud') {
        try { Start-Process 'https://login.microsoft.com/device' -ErrorAction Stop } catch { Write-Verbose "The browser did not open: $($_.Exception.Message)" }
    }
    Connect-AzAccount @params | Out-Null
}

function Test-AerInteractive {
    [Environment]::UserInteractive -and -not @([Environment]::GetCommandLineArgs() | Where-Object { $_ -match '^[-/]noni' }).Count
}

function Resolve-AerContext {
    [CmdletBinding()]
    param(
        [string[]] $SubscriptionId,
        [string[]] $ExcludeSubscriptionName = @(),
        [string]   $ManagementGroup
    )

    $context = Get-AzContext -ErrorAction SilentlyContinue
    if (-not (Test-AerSession $context)) {
        Connect-AerAccount $context
        $context = Get-AzContext -ErrorAction Stop
        if (-not $context -or -not $context.Account) { throw 'The sign-in to Azure was not completed. Run Invoke-AerReport again.' }
    }

    # Without the tenant, Get-AzSubscription also lists the other tenants of the account, which this session cannot query.
    $tenant = if ($context.Tenant.Id) { @{ TenantId = $context.Tenant.Id } } else { @{} }
    $subs = @(Get-AzSubscription @tenant -ErrorAction Stop | Where-Object { $_.State -eq 'Enabled' })

    if ($subs.Count -eq 0) {
        throw "The account $($context.Account.Id) has no enabled subscription in the tenant $($context.Tenant.Id). To use another tenant, run Connect-AzAccount -Tenant <tenant> -UseDeviceAuthentication."
    }

    if ($SubscriptionId -and $SubscriptionId.Count -gt 0) {
        $wanted = @($SubscriptionId | ForEach-Object { $_.Trim().ToLowerInvariant() })
        $subs   = @($subs | Where-Object { $wanted -contains $_.Id.ToLowerInvariant() })
    }

    if ($ManagementGroup) {
        $name = $ManagementGroup.Trim().Replace('\', '\\').Replace("'", "\'")
        $under = @(Invoke-AerArgQuery -SubscriptionIds @($subs.Id) -Query "resourcecontainers | where type =~ 'microsoft.resources/subscriptions' | mv-expand parent = properties.managementGroupAncestorsChain | where parent.name =~ '$name' or parent.displayName =~ '$name' | distinct subscriptionId" | ForEach-Object { "$($_.subscriptionId)" })
        $subs = @($subs | Where-Object { $under -contains $_.Id })
        if ($subs.Count -eq 0) { throw "No enabled subscription was found under the management group '$ManagementGroup'." }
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
