#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

BeforeAll {
    # Stand-ins, so that the tests run without the Az modules.
    function Search-AzGraph { param($Query, $Subscription, $First, $Skip, $SkipToken) }
    function Invoke-AzRestMethod { param($Method, $Path, $Payload) }
    . "$PSScriptRoot/../Core/ResourceGraph.ps1"
}

Describe 'Invoke-AerArgQuery' {
    It 'returns the rows of a single page' {
        Mock Search-AzGraph { [pscustomobject]@{ id = 'res-1'; type = 'vm' }; [pscustomobject]@{ id = 'res-2'; type = 'disk' } }
        $result = Invoke-AerArgQuery -Query 'resources' -SubscriptionIds @('sub-aaa')
        $result.Count   | Should -Be 2
        $result[0].type | Should -Be 'vm'
        $result[1].id   | Should -Be 'res-2'
        Should -Invoke Search-AzGraph -Times 1 -Exactly
    }

    It 'asks for the next page while pages are full' {
        Mock Search-AzGraph {
            if ($Skip) { [pscustomobject]@{ id = 'res-3' } }
            else { [pscustomobject]@{ id = 'res-1' }; [pscustomobject]@{ id = 'res-2' } }
        }
        $result = Invoke-AerArgQuery -Query 'resources' -SubscriptionIds @('sub-aaa') -PageSize 2
        $result.id | Should -Be @('res-1', 'res-2', 'res-3')
        Should -Invoke Search-AzGraph -Times 1 -Exactly -ParameterFilter { $Skip -eq 2 }
    }

    Context 'with the response object that Az.ResourceGraph returns' {
        BeforeAll {
            # One object that is a list of rows and has the token of the next page.
            class AerFakeResponse : System.Collections.Generic.List[object] { [string] $SkipToken }
            function New-FakeResponse([object[]] $Rows, [string] $Token) {
                $response = [AerFakeResponse]::new()
                foreach ($row in $Rows) { $response.Add($row) }
                $response.SkipToken = $Token
                return , $response
            }
        }

        It 'follows the token until the last page' {
            Mock Search-AzGraph {
                if ($SkipToken -eq 'page-2') { return , (New-FakeResponse @([pscustomobject]@{ id = 'res-3' }) '') }
                return , (New-FakeResponse @([pscustomobject]@{ id = 'res-1' }, [pscustomobject]@{ id = 'res-2' }) 'page-2')
            }
            $result = Invoke-AerArgQuery -Query 'resources' -SubscriptionIds @('sub-aaa') -PageSize 2
            $result.id | Should -Be @('res-1', 'res-2', 'res-3')
            Should -Invoke Search-AzGraph -Times 2 -Exactly
        }

        It 'skips the rows it has when a full page comes without a token' {
            Mock Search-AzGraph {
                if ($Skip) { return , (New-FakeResponse @([pscustomobject]@{ id = 'res-3' }) '') }
                return , (New-FakeResponse @([pscustomobject]@{ id = 'res-1' }, [pscustomobject]@{ id = 'res-2' }) '')
            }
            $result = Invoke-AerArgQuery -Query 'resources' -SubscriptionIds @('sub-aaa') -PageSize 2
            $result.id | Should -Be @('res-1', 'res-2', 'res-3')
        }

        It 'returns rows, and not the response object' {
            Mock Search-AzGraph { return , (New-FakeResponse @([pscustomobject]@{ id = 'res-1'; list = @(1, 2, 3) }) '') }
            $result = @(Invoke-AerArgQuery -Query 'resources' -SubscriptionIds @('sub-aaa'))
            $result.Count         | Should -Be 1
            $result[0].list.Count | Should -Be 3
        }
    }

    It 'throws when Azure refuses the query' {
        Mock Search-AzGraph { throw 'Forbidden' }
        { Invoke-AerArgQuery -Query 'resources' -SubscriptionIds @('sub-aaa') } | Should -Throw
    }

    It 'says why Azure refused the query' {
        Mock Search-AzGraph {
            $e = [System.Exception]::new('BadRequest')
            $e | Add-Member -NotePropertyName Response -NotePropertyValue ([pscustomobject]@{ Content = '{"error":{"details":[{"message":"Table x is invalid"}]}}' })
            throw $e
        }
        { Invoke-AerArgQuery -Query 'x' -SubscriptionIds @('sub-aaa') } | Should -Throw 'BadRequest Table x is invalid'
    }

    It 'returns nothing when there are no rows' {
        Mock Search-AzGraph { }
        $result = @(Invoke-AerArgQuery -Query 'resources' -SubscriptionIds @('sub-aaa'))
        $result.Count | Should -Be 0
    }
}

Describe 'Invoke-AerArmBatch' {
    It 'sends at most 20 requests in each call and maps the answers by name' {
        Mock Invoke-AzRestMethod {
            $names = @(($Payload | ConvertFrom-Json).requests.name)
            [pscustomobject]@{ Content = (@{ responses = @($names | ForEach-Object { @{ name = $_; httpStatusCode = 200 } }) } | ConvertTo-Json -Depth 5) }
        }
        $requests = [System.Collections.Generic.List[object]]::new()
        1..45 | ForEach-Object { $requests.Add([ordered]@{ httpMethod = 'GET'; name = "r$_"; url = "/x/$_" }) }
        $result = Invoke-AerArmBatch -Requests $requests
        $result.Count | Should -Be 45
        $result['r45'].httpStatusCode | Should -Be 200
        Should -Invoke Invoke-AzRestMethod -Times 3 -Exactly
    }

    It 'uses a relative path, so that it follows the cloud of the session' {
        Mock Invoke-AzRestMethod { [pscustomobject]@{ Content = '{"responses":[]}' } }
        $requests = [System.Collections.Generic.List[object]]::new()
        $requests.Add([ordered]@{ httpMethod = 'GET'; name = 'r1'; url = '/x' })
        $null = Invoke-AerArmBatch -Requests $requests
        Should -Invoke Invoke-AzRestMethod -ParameterFilter { $Path -like '/batch?*' }
    }
}
