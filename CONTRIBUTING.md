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
Install-Module Pester -RequiredVersion 5.7.1 -Scope CurrentUser
Import-Module ./AER.psd1 -Force
Invoke-AerReport -SampleData -OutputPath ./output-test/sample -OpenReport
```

PowerShell keeps a module in memory. After you change a `.ps1` file, run `Import-Module ./AER.psd1 -Force` again.

The [README](README.md#-architecture) explains how the code is organized, how to add a page, and some traps of Azure Resource Graph.

## Test

```powershell
Invoke-Pester ./tests
```

The tests do not connect to Azure and do not need the Az modules. They also run on every pull request, on Linux and Windows.

Generate the sample report too, and look at the pages that you changed. When you add a page, add made-up data for it in `Core/SampleData.ps1`. Test data must not have names, addresses or IDs from a real environment.

When a collector returns a new property, `-Anonymize` hides its text. If the text comes from Azure and identifies nobody, such as a size or a state, add the property to a list in `Core/Anonymize.ps1`.

The icons are in `Renderer/Assets/Icons.ps1` and the colors in `Renderer/Assets/Style.ps1`. Use a color from the variables at the top of that file, so that both themes work.

## Pull requests

- Branch off `main` and open the pull request into `main`.
- Keep each pull request to one change, and say how you tested it.
- Write code, commits and documentation in English. `README.pt-br.md` is the translation of `README.md`, so change both.
- Add a line under "Unreleased" in [CHANGELOG.md](CHANGELOG.md) when users will notice the change.
- If you change an option, a permission or a page, say so in the pull request. The [guide](https://kutia.io/azure-estate-report/guide.html) is part of the Kutia website, and a maintainer updates it with the release.

Contributions are under the [MIT](LICENSE) license.

## Release a version

For maintainers. A version in the PowerShell Gallery cannot be replaced or deleted, so check it first.

1. In a pull request, change `ModuleVersion` in [AER.psd1](AER.psd1), and rename "Unreleased" in [CHANGELOG.md](CHANGELOG.md) to the version and date.
2. Merge it. GitHub Actions creates the tag and publishes the module to the PowerShell Gallery.
