# Changelog

Versions follow [Semantic Versioning](https://semver.org/). Before 1.0, a minor version can change options and pages.

## v0.3.4 - 2026-12-29

### Changed

- Topology: when you point to a network, the rest of the diagram fades. Only that network, its lines and the networks it connects to stay clear. Select the network to keep it in focus.
- Topology: the lines of the peerings are solid, with a dot where they start and an arrow on each network they reach. A dashed line now only means a peering that is not connected.
- Topology: a list above the diagram names the networks connected to the one in focus. Select a name to go to that network, also when it is off the screen.

## v0.3.3 - 2026-12-29

New:

- While it generates the files, `Invoke-AerReport` shows the current step: each Excel sheet, the PDF, the data and the pages.

Fixed:

- The Excel workbook of a large environment is generated about five times faster. Version 0.3.2 took minutes with more than 100,000 assessments of Defender for Cloud.
- Topology: the lines between the items of the load balancers are back. Version 0.3.2 hid them with more than 10 lines. They are easier to see, and have arrows.
- Excel dashboard: the number of critical and high findings no longer counts healthy assessments of Defender for Cloud.

## v0.3.2 - 2026-12-29

New:

- Topology: each network shows its number of peerings. With many peerings between spokes, the diagram shows the lines of the network under the pointer, or of the selected one. A list on the toolbar shows all of them.

Fixed:

- The Excel workbook failed when a sheet had more than 26 columns, with "Cannot convert value 65 to type System.Char".
- Topology: the lines of the peerings go between the networks, and no longer over their names and subnets.

## v0.3.1 - 2026-12-29

New:

- While it collects, `Invoke-AerReport` shows how many of the collectors ended, the time, and which ones are still running.

Fixed:

- The support requests of the last 12 months come from the support service. Azure Resource Graph refused the query with a bad request.
- With many subscriptions, the report waits up to 10 minutes in total for the limits of Cost Management. It could wait much longer without a word. The Cost page names the subscriptions that were not read.
- A query that Azure Resource Graph refuses shows the reason, and not only "BadRequest".

## v0.3.0 - 2026-12-29

New:

- Select a row of any table to open a panel with all the details of the item: properties, tags, cost, backup, findings and the resources connected to it, which open in the same panel. The arrow at the start of the row still opens the details under it.
- The new Topology page draws the networks (subnets, resources, peerings, VPN, ExpressRoute and Virtual WAN), the load balancers (from the frontend to each server) and the resource groups. It exports to PNG, SVG and draw.io.
- The new All Services page has about 100 types of service with the properties of each resource. The Excel file has a sheet for each one, and for the rules of the NSGs, routes and subnets.
- The new Service Health page has the events, the services that will be retired and the support requests.
- The new Backup page has the protected items and the virtual machines without a backup.
- The new Capacity & Reservations page has the compute quotas, the size of the storage accounts and the reservations that Azure recommends.
- `-ManagementGroup` limits the report to the subscriptions under a management group.

Changed:

- The Load Balancers page shows the name of the machines and scale sets behind each balancer, and the path rules of Application Gateway.

## v0.2.2 - 2026-12-28

Fixed:

- `Invoke-AerReport` works when the window has more than one version of AER loaded. It ended with "Cannot convert value System.Object[] to type System.Version".
- `Update-AerModule` loads the newest version in the same window, so there is no need to open a new one.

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
