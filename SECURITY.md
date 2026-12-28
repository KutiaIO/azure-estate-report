# Security

## Supported versions

Only the latest version gets security fixes.

## Report a vulnerability

Do not open a public issue. Use [Report a vulnerability](https://github.com/KutiaIO/azure-estate-report/security/advisories/new) in the Security tab of this repository, which only the maintainers can read. Include the version, the steps to reproduce it and the impact.

These are examples of what counts as a vulnerability:

- The tool sends a request that changes something in Azure.
- A credential, token or secret appears in the report, in an exported file or in the console.
- Data from Azure, such as the name of a resource, runs as code when the report is opened.
- The report or the tool sends data to somewhere other than Azure.

## What the tool can access

- It uses your Azure PowerShell session, so it can read no more than your account can. Reader is enough for most pages.
- It only lists and queries. Some of these requests use `POST`, because Azure requires it: Resource Graph queries, batches of reads, policy states, and the list of app settings.
- App settings can hold secrets. If your account has `Microsoft.Web/sites/config/list/Action`, Azure returns their values to the module, which only looks for the names of the Application Insights settings. It writes no setting or value to the report. The Reader role does not have this permission, and the report works without it.
- There is no telemetry.

## Before you share a report

A report has the names, IDs, tags, addresses and configuration of your resources, the tenant domain and the account that ran it. Read it first, share it only with people who may see all of it, and never attach it to a public issue. To show a problem, use `Invoke-AerReport -SampleData`.
