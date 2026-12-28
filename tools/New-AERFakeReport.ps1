[CmdletBinding()]
param(
    [string] $OutputPath = (Join-Path $PSScriptRoot '..\output-test\aer-fake-report')
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Get-ChildItem "$repoRoot/Core/*.ps1", "$repoRoot/Renderer/*.ps1", "$repoRoot/Renderer/Assets/*.ps1" | ForEach-Object { . $_.FullName }

$version = (Import-PowerShellDataFile (Join-Path $repoRoot 'AER.psd1')).ModuleVersion
$reportData = New-AerSampleReportData -ModuleVersion $version
$reportData = Complete-AerReportData -ReportData $reportData -PreviousData (New-AerSamplePreviousData $reportData) -TagRules (Get-AerSampleTagRules)
$index = New-AerReportSite -ReportData $reportData -OutputPath $OutputPath

[pscustomobject]@{
    OutputPath = (Resolve-Path $OutputPath).Path
    IndexHtml  = (Resolve-Path $index).Path
    Xlsx       = (Resolve-Path (Join-Path $OutputPath 'exports\aer-report.xlsx')).Path
    Pdf        = (Resolve-Path (Join-Path $OutputPath 'exports\aer-report.pdf')).Path
    Pages      = $script:AerPages.Count
    Resources  = $reportData.inventory.TotalResources
}
