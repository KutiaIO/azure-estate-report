# Contributing

Bug reports, new pages, new checks and documentation are welcome. For a new page or a large change, open an issue first, so that we can agree on the scope.

## Scope

These promises do not change:

- The module is read-only in Azure.
- The report opens offline and loads nothing from the internet.
- There is no telemetry.

## Report a problem

Open an [issue](https://github.com/KutiaIO/azure-estate-report/issues) with the version of the module (`Get-Module AER -ListAvailable`), the version of PowerShell, the command you ran, and what you expected. Issues are public: remove the names and IDs of your environment, and do not attach a report. If you can reproduce it with `-SampleData`, say so.

For a security problem, follow [SECURITY.md](SECURITY.md) instead.

## Set up

You need PowerShell 7.1 or later.

```powershell
git clone https://github.com/KutiaIO/azure-estate-report.git
cd azure-estate-report
Install-Module Az.Accounts, Az.ResourceGraph -Scope CurrentUser
Install-Module Pester -MinimumVersion 5.0 -Scope CurrentUser
Import-Module ./AER.psd1 -Force
Invoke-AerReport -SampleData -OutputPath ./output-test/sample -OpenReport
```

PowerShell keeps a module in memory. After you change a `.ps1` file, run `Import-Module ./AER.psd1 -Force` again.

The [README](README.md#-architecture) explains how the code is organized, how to add a page, and some traps of Azure Resource Graph.

## Test

```powershell
Import-Module Az.Accounts, Az.ResourceGraph
Invoke-Pester ./tests
```

The tests do not connect to Azure. Five of them describe older behavior and fail today: three in `ResourceGraph.Tests.ps1` and two in `Security.Tests.ps1`. A change must not add others.

Generate the sample report too, and look at the pages that you changed. When you add a page, add made-up data for it in `Core/SampleData.ps1`. Test data must not have names, addresses or IDs from a real environment.

## Pull requests

- Branch off `main` and open the pull request into `main`.
- Keep each pull request to one change, and say how you tested it.
- Write code, commits and documentation in English. `README.pt-br.md` is the translation of `README.md`, so change both.
- Add a line under "Unreleased" in [CHANGELOG.md](CHANGELOG.md) when users will notice the change.
- If you change an option, a permission or a page, update the website in `site/`. It is plain HTML, and a push to `main` publishes it.

Contributions are under the [MIT](LICENSE) license.

## Release a version

For maintainers. A version in the PowerShell Gallery cannot be replaced or deleted, so check it first.

1. In a pull request, change `ModuleVersion` in [AER.psd1](AER.psd1), and rename "Unreleased" in [CHANGELOG.md](CHANGELOG.md) to the version and date.
2. Merge it. GitHub Actions creates the tag and publishes the module to the PowerShell Gallery.
