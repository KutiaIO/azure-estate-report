#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

BeforeAll {
    . "$PSScriptRoot/../Core/ResourceGraph.ps1"
    . "$PSScriptRoot/../Collectors/Security.ps1"
}

Describe 'Get-AerSecurityGaps' {
    It 'returns correct TotalGaps count' {
        Mock Invoke-AerArgQuery { param($Query)
            return @([pscustomobject]@{ Count = 2 })
        }
        $result = Get-AerSecurityGaps -SubscriptionIds @('sub-1')
        $result.TotalGaps | Should -Be 8   # 4 checks × 2
    }

    It 'returns items sorted Critical first' {
        Mock Invoke-AerArgQuery { return @([pscustomobject]@{ Count = 1 }) }
        $result = Get-AerSecurityGaps -SubscriptionIds @('sub-1')
        $result.Items[0].Severity | Should -Be 'Critical'
    }

    It 'returns 0 gaps when all queries return 0' {
        Mock Invoke-AerArgQuery { return @([pscustomobject]@{ Count = 0 }) }
        $result = Get-AerSecurityGaps -SubscriptionIds @('sub-1')
        $result.TotalGaps | Should -Be 0
    }

    It 'returns exactly 4 gap categories' {
        Mock Invoke-AerArgQuery { return @([pscustomobject]@{ Count = 1 }) }
        $result = Get-AerSecurityGaps -SubscriptionIds @('sub-1')
        $result.Items.Count | Should -Be 4
    }

    It 'does not count a check that failed as zero' {
        Mock Invoke-AerArgQuery { if ($Query -match 'storageaccounts') { throw 'Forbidden' }; [pscustomobject]@{ Count = 1 } }
        $result = Get-AerSecurityGaps -SubscriptionIds @('sub-1') -WarningAction SilentlyContinue
        $result.FailedChecks | Should -Be @('Storage accounts with public access enabled')
        $result.Items.Title  | Should -Not -Contain 'Storage accounts with public access enabled'
    }

    It 'fails when no check worked' {
        Mock Invoke-AerArgQuery { throw 'Forbidden' }
        { Get-AerSecurityGaps -SubscriptionIds @('sub-1') -WarningAction SilentlyContinue } | Should -Throw '*Forbidden*'
    }

    It 'uses only the kinds of join that Azure Resource Graph accepts' {
        $source = Get-ChildItem "$PSScriptRoot/../Collectors/*.ps1" | Get-Content -Raw
        $kinds = [regex]::Matches("$source", 'join\s+kind\s*=\s*(\w+)') | ForEach-Object { $_.Groups[1].Value }
        $kinds | Should -Not -BeNullOrEmpty
        $kinds | Where-Object { $_ -notin 'innerunique', 'inner', 'leftouter', 'fullouter' } | Should -BeNullOrEmpty
    }

    It 'looks only at rules that allow traffic' {
        Mock Invoke-AerArgQuery { [pscustomobject]@{ Count = 0 } }
        $null = Get-AerSecurityGaps -SubscriptionIds @('sub-1')
        Should -Invoke Invoke-AerArgQuery -ParameterFilter { $Query -match 'securityRules' -and $Query -match "access =~ 'Allow'" }
        Should -Not -Invoke Invoke-AerArgQuery -ParameterFilter { $Query -match 'securityRules' -and $Query -notmatch "access =~ 'Allow'" }
    }
}
