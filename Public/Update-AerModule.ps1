function Update-AerModule {
<#
.SYNOPSIS
    Installs the newest version of AER and removes the older ones.

.DESCRIPTION
    Update-Module keeps every earlier version of a module on the computer. This command updates AER
    from the PowerShell Gallery and then uninstalls the versions of AER that are older than the newest
    one installed, and loads the newest one in this window. It does not touch other modules.

.EXAMPLE
    Update-AerModule

.EXAMPLE
    Update-AerModule -WhatIf

    Shows what would be installed and removed.
#>
    [CmdletBinding(SupportsShouldProcess)]
    param()

    if (-not @(Get-InstalledModule -Name AER -AllVersions -ErrorAction SilentlyContinue).Count) {
        throw 'AER was not installed from the PowerShell Gallery. Install it with: Install-Module AER -Scope CurrentUser'
    }

    if ($PSCmdlet.ShouldProcess('AER', 'Install the newest version')) { Update-Module -Name AER -ErrorAction Stop }

    # Only after the update worked, so that there is always one version left.
    $versions = @(Get-InstalledModule -Name AER -AllVersions -ErrorAction Stop | Sort-Object { [version]("$($_.Version)" -replace '-.*$') } -Descending)
    foreach ($old in @($versions | Select-Object -Skip 1)) {
        if (-not $PSCmdlet.ShouldProcess("AER $($old.Version)", 'Uninstall')) { continue }
        try {
            Uninstall-Module -Name AER -RequiredVersion $old.Version -Force -ErrorAction Stop
            Write-Host "  ✓ Removed AER $($old.Version)" -ForegroundColor Green
        } catch {
            Write-Warning "AER $($old.Version) was not removed: $($_.Exception.Message) Close the other PowerShell windows and run Update-AerModule again."
        }
    }

    # This window still has the version that ran this command, and maybe others, whose files are gone now.
    $newest = Join-Path $versions[0].InstalledLocation 'AER.psd1'
    if ($PSCmdlet.ShouldProcess("AER $($versions[0].Version)", 'Load in this window')) {
        Get-Module -Name AER | Remove-Module -Force
        Import-Module $newest -Force -Global -ErrorAction Stop
        Write-Host "  ✓ AER $($versions[0].Version) is installed and ready to use." -ForegroundColor Green
    }
}
