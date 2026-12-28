# Changelog

Versions follow [Semantic Versioning](https://semver.org/). Before 1.0, a minor version can change options and pages.

## Unreleased

- The project is now part of [Kutia](https://kutia.io/en/). It has a [website](https://kutiaio.github.io/azure-estate-report/) with a guide and a sample report.
- The module asks for PowerShell 7.1, because the code does not run on 7.0.
- The help of `-ExcludeSubscriptionName` says what it does: it matches any part of the name.

## v0.1.6 - 2026-06-01

First version in the PowerShell Gallery.

- `Invoke-AerReport`, which reads the subscriptions you can access and writes an offline HTML report with 33 pages.
- Inventory, compute, databases, applications, network, observability, policy, security and findings.
- Excel and PDF files with each report.
- `-SampleData`, to try it without connecting to Azure.
