#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

BeforeAll {
    function Get-InstalledModule { param($Name, [switch] $AllVersions) }
    function Update-Module { param($Name) }
    function Uninstall-Module { param($Name, $RequiredVersion, [switch] $Force) }
    . "$PSScriptRoot/../Public/Update-AerModule.ps1"
}

Describe 'Update-AerModule' {
    BeforeEach {
        Mock Write-Host { }
        Mock Update-Module { }
        Mock Uninstall-Module { }
        Mock Get-InstalledModule { foreach ($v in '0.9.0', '0.10.0', '0.2.0') { [pscustomobject]@{ Name = 'AER'; Version = $v } } }
    }

    It 'updates, and removes all but the newest version' {
        Update-AerModule
        Should -Invoke Update-Module -Times 1 -Exactly -ParameterFilter { $Name -eq 'AER' }
        Should -Invoke Uninstall-Module -Times 2 -Exactly
        Should -Not -Invoke Uninstall-Module -ParameterFilter { $RequiredVersion -eq '0.10.0' }
    }

    It 'removes nothing when the update fails' {
        Mock Update-Module { throw 'No network' }
        { Update-AerModule } | Should -Throw '*No network*'
        Should -Not -Invoke Uninstall-Module
    }

    It 'changes nothing with -WhatIf' {
        Update-AerModule -WhatIf
        Should -Not -Invoke Update-Module
        Should -Not -Invoke Uninstall-Module
    }

    It 'warns when a version is in use, and goes on' {
        Mock Uninstall-Module { throw 'In use.' }
        Update-AerModule -WarningVariable w -WarningAction SilentlyContinue
        @($w).Count | Should -Be 2
    }

    It 'says how to install when the module did not come from the gallery' {
        Mock Get-InstalledModule { }
        { Update-AerModule } | Should -Throw '*Install-Module AER*'
    }
}
