# Changelog

Versions follow [Semantic Versioning](https://semver.org/). Before 1.0, a minor version can change options and pages.

## Unreleased

- The website moved to [kutia.io/azure-estate-report](https://kutia.io/azure-estate-report/). The old addresses redirect to it.

## v0.1.7

New:

- `-CompareWith` compares the report with an earlier one. The new Changes page and Excel sheet show what was added, removed or changed.
- `-Anonymize` replaces names, IDs and addresses with labels, so that you can share a report.
- Azure Government and Azure in China work: the module follows the cloud of your session. This was not tested in those clouds yet.
- New look, with a light and a dark theme, icons in place of emojis, and a menu that fits on a phone.

Fixed:

- The slices of the donut charts were in the wrong position.
- On the first page of the PDF, a table was cut on the right, and some characters appeared as `?`.

Other changes:

- The project is now part of [Kutia](https://kutia.io/en/). It has a [website](https://kutia.io/azure-estate-report/) with a guide and a sample report.
- The module asks for PowerShell 7.1, because the code does not run on 7.0.
- The tests cover the current behavior and run on every pull request.
- The help of `-ExcludeSubscriptionName` says what it does: it matches any part of the name.

## v0.1.6 - 2026-06-01

First version in the PowerShell Gallery.

- `Invoke-AerReport`, which reads the subscriptions you can access and writes an offline HTML report with 33 pages.
- Inventory, compute, databases, applications, network, observability, policy, security and findings.
- Excel and PDF files with each report.
- `-SampleData`, to try it without connecting to Azure.
