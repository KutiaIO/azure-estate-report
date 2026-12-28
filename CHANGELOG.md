# Changelog

Versions follow [Semantic Versioning](https://semver.org/). Before 1.0, a minor version can change options and pages.

## v0.2.1 - 2026-12-28

New:

- `Update-AerModule` installs the newest version and removes the older ones, which `Update-Module` keeps. `Invoke-AerReport` tells you when there are older versions.

Fixed:

- Without a session in Azure, or with one that expired, `Invoke-AerReport` opens the sign-in with a device code. An expired session ended with the error "No enabled subscriptions match the provided filters".
- The check "VMs without AMA or MDE extension" works. Azure Resource Graph refused its query with a bad request.

## v0.2.0 - 2026-12-28

New:

- The cost that Azure billed in the last 30 days, by subscription, service and resource, on the new Cost page. Each cost finding shows how much it can save. `-Currency USD` shows dollars.
- The new Well-Architected Score page gives a score from 0 to 100 to each pillar. With `-CompareWith` it shows the evolution.
- Each finding has the Azure CLI command that fixes it, with its risk. The report runs none of them.
- `-TagRules` checks the tags of every resource against your rules, on the new Tag Compliance page.
- `-Language pt-BR` writes the pages, the workbook and the PDF in Portuguese.
- The Excel file has sheets for the score, the cost, the fix commands and the tags. The PDF has pages for the score, the cost and the tags.
- The report uses the [Kutia](https://kutia.io/en/) design system: title bar, areas separated by tone, status bar, and the light and dark themes. The search of pages is in the title bar (Ctrl+K).
- A section that failed says "not collected" on its page and in the Excel and PDF files, in place of zeros. A security or cost check that failed is named on the page.

Fixed:

- The Defender sheet of the Excel file shows the recommendation, the resource and its ID, which were empty.
- The PDF keeps the accents of the names.
- Queries read all the pages of Azure Resource Graph. Large environments had resources missing from the report.
- The names from Azure are encoded in the pages, so a name with HTML cannot run code in the report.
- The security check of network security groups no longer reports Deny rules, and also finds the sources `0.0.0.0/0` and `Internet`.
- A public IP address that a NAT gateway uses is not reported as unused.
- Advisor shows the Reliability category, which was empty.
- Missing values no longer count as one item in load balancers, data collection rules, diagnostic settings, policy exemptions and Defender risk factors.
- The network page counts only Front Door profiles as Front Door.
- Only the subscriptions of the tenant you are signed in to are read.
- Filters on columns with numbers return rows. "Select all" selects only the values that the search shows.
- The slices of the donut charts are exact. Before, small ones disappeared.
- A control character or a very long text no longer makes Excel refuse the file.
- The number of the first menu item no longer changes in place of the page's own badge.

Other changes:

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
