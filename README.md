# AER — Azure Estate Report

> Read-only, fully-offline HTML dashboards for your Azure estate — generated from a single PowerShell command.

**AER** is a PowerShell 7 module that connects to Azure with your existing credentials, collects a **read-only** inventory of your tenant through **Azure Resource Graph** and **ARM REST APIs**, and renders a rich, multi-page **self-contained HTML report** you can open straight from disk — no web server, no database, and no internet connection required to view it.

> 🌐 **Português:** see [README.pt-br.md](README.pt-br.md)

**[Website](https://kutia.io/azure-estate-report/)** · **[Guide](https://kutia.io/azure-estate-report/guide.html)** · **[Sample report](https://kutia.io/azure-estate-report/sample/)**

[![PowerShell](https://img.shields.io/badge/PowerShell-7.1%2B-5391FE?logo=powershell&logoColor=white)](https://learn.microsoft.com/powershell/)
[![Publish PowerShell Gallery](https://github.com/KutiaIO/azure-estate-report/actions/workflows/publish-powershell-gallery.yml/badge.svg)](https://github.com/KutiaIO/azure-estate-report/actions/workflows/publish-powershell-gallery.yml)
[![Read-only](https://img.shields.io/badge/mode-read--only-2ea44f)](#-security--privacy)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](#-license)

---

## ✨ Highlights

- **One command, full estate.** `Invoke-AerReport` discovers every subscription you can access and produces a complete report.
- **100% read-only.** AER never creates, changes, or deletes anything in Azure. Safe to run in production.
- **Real cost.** What Azure billed in the last 30 days by subscription, service and resource, and how much each cost finding can save, in your billing currency or in dollars.
- **Well-Architected score.** A score from 0 to 100 for each pillar, and its evolution from report to report.
- **Every detail in one click.** Select a row to open a panel with the properties, cost, backup, findings and connected resources of the item.
- **Topology.** Networks, load balancers and resource groups in diagrams that export to PNG, SVG and draw.io.
- **A command for each finding.** The Azure CLI command that fixes it, ready to copy, with its risk. AER runs none of them.
- **Your tag rules.** Define the tags that every resource must have, and see which ones do not follow them.
- **English and Portuguese.** The pages, the workbook and the PDF in the language you choose.
- **Fully offline output.** The report is plain HTML/CSS/JS with the data embedded — share the folder, open it on an air-gapped machine, attach it to a ticket.
- **Executive XLSX and PDF exports.** The home page includes buttons to download a rich Excel workbook and a share-ready PDF report.
- **Compare and share.** See what changed since an earlier report, or hide the real names before you share one.
- **Fast.** Collectors run in parallel across the tenant.
- **Modern, navigable UI.** Light and dark themes. A multi-page SPA-like experience: sidebar navigation, searchable/filterable/resizable tables, contextual accordions, donut/bar charts, and interactive diagrams (topology, peering, VM→DCR→destination) with zoom, pan and PNG export.

## 📊 What's in the report

| Area | Pages |
|------|-------|
| **Assessment** | Overview · Resource Inventory · Well-Architected Score · Cloud Structure (management groups & subscriptions) · Azure Advisor · Cost by Subscription · Changes since an earlier report · All Services (about 100 types, with their properties) · Service Health (events, retirements, support requests) |
| **Compute** | Virtual Machines · Virtual Machine Scale Sets · Backup · Capacity & Reservations |
| **Databases** | Overview · Relational (incl. SQL-on-VM) · NoSQL · Cache · Analytics · Table Storage |
| **Applications** | Overview · Web / App Services · Functions & Logic Apps · Containers · API & Integration · AKS |
| **Network** | Overview (IP utilization, DNS, balancers) · Topology (networks, load balancers, resource groups) · Virtual Networks (subnets, UDRs, peering diagram) · Load Balancers |
| **Observability** | Coverage Overview · Diagnostic Settings · AMA & Data Collection (VM→DCR→destination diagram) · Inventory (Log Analytics / App Insights) |
| **Policy** | Overview (compliance, assignments by effect) · Exemptions · Remediation · Tag Compliance |
| **Security** | Defender for Cloud Overview (plan coverage) · Recommendations |
| **Findings** | Cost optimization (with the saving) · Observability recommendations · General (security/config gaps) — each finding with the command that fixes it |

Every data table supports global search, per-column multi-select filters, column show/hide (persisted), column resize, pagination, a side panel with the details of the item and an expandable detail accordion.

### XLSX and PDF exports

In addition to the offline HTML site, every run creates an `exports/` folder inside `-OutputPath`:

| File | Contents |
|------|----------|
| `exports/aer-report.xlsx` | Excel workbook with a first **Dashboard** sheet, executive KPIs, estate distribution, compute panels, operational signals, and executive/technical tabs for score, cost, inventory, findings, fix commands, tags, Advisor, Defender, Policy, data services, applications and collection errors. There is also a sheet for each service, for the rules of the NSGs, routes and subnets, and for service health, backup, quotas and reservations. |
| `exports/aer-report.pdf` | Landscape PDF report with an executive cover, key metrics and printable table pages for score, cost, tags, inventory, security/cost findings and Azure Advisor recommendations. |

The buttons to download them are at the top of the Overview page. Files are generated locally alongside the report and do not depend on external services.

---

## 🖼️ Output examples

You can generate a local sample report without connecting to Azure:

```powershell
Import-Module ./AER.psd1 -Force
Invoke-AerReport -SampleData -OutputPath ./output-test/sample -OpenReport
```

### Assessment

| Overview | Inventory |
|----------|-----------|
| ![Assessment overview](assets/images/assessment-overview.png) | ![Resource inventory](assets/images/assessment-inventory.png) |

| Cloud Structure | Azure Advisor |
|-----------------|---------------|
| ![Cloud structure](assets/images/assessment-cloudStructure.png) | ![Azure Advisor](assets/images/assessment-advisor.png) |

| Well-Architected Score | Cost by Subscription |
|------------------------|----------------------|
| ![Well-Architected Score](assets/images/assessment-score.png) | ![Cost by Subscription](assets/images/assessment-cost.png) |

| Changes | Dark theme |
|---------|------------|
| ![Changes since an earlier report](assets/images/assessment-changes.png) | ![Overview in the dark theme](assets/images/assessment-overview-dark.png) |

| All Services | Service Health |
|--------------|----------------|
| ![All Services](assets/images/assessment-services.png) | ![Service Health](assets/images/assessment-health.png) |

| Report in Portuguese (`-Language pt-BR`) |
|------------------------------------------|
| ![Overview in Portuguese](assets/images/assessment-overview-ptbr.png) |

### Compute

| Virtual Machines | VM Scale Sets |
|------------------|---------------|
| ![Virtual Machines](assets/images/compute-vm.png) | ![Virtual Machine Scale Sets](assets/images/compute-vmss.png) |

| Details of an item | Backup | Capacity & Reservations |
|--------------------|--------|-------------------------|
| ![Panel with the details of a virtual machine](assets/images/compute-details.png) | ![Backup](assets/images/compute-backup.png) | ![Capacity and reservations](assets/images/compute-capacity.png) |

### Databases

| Overview | Relational | NoSQL |
|----------|------------|-------|
| ![Database overview](assets/images/databases-overview.png) | ![Relational databases](assets/images/databases-relational.png) | ![NoSQL databases](assets/images/databases-nosql.png) |

| Cache | Analytics | Table Storage |
|-------|-----------|---------------|
| ![Cache](assets/images/databases-cache.png) | ![Analytics](assets/images/databases-analytics.png) | ![Table Storage](assets/images/databases-tableStorage.png) |

### Applications

| Overview | Web / App Services | Functions & Logic |
|----------|--------------------|-------------------|
| ![Applications overview](assets/images/applications-overview.png) | ![Web and App Services](assets/images/applications-webapp.png) | ![Functions and Logic Apps](assets/images/applications-function.png) |

| Containers | API & Integration | AKS |
|------------|-------------------|-----|
| ![Containers](assets/images/applications-container.png) | ![API and Integration](assets/images/applications-api.png) | ![AKS clusters](assets/images/applications-aks.png) |

### Network

| Overview | Virtual Networks | Load Balancers |
|----------|------------------|----------------|
| ![Network overview](assets/images/network-overview.png) | ![Virtual Networks](assets/images/network-vnet.png) | ![Load Balancers](assets/images/network-lbs.png) |

| Topology: networks | Topology: load balancers |
|--------------------|--------------------------|
| ![Topology of the networks](assets/images/network-topology.png) | ![Topology of the load balancers](assets/images/network-topology-lbs.png) |

### Observability

| Overview | Diagnostic Settings |
|----------|---------------------|
| ![Observability overview](assets/images/observability-overview.png) | ![Diagnostic Settings](assets/images/observability-diagSettings.png) |

| AMA & Data Collection | Inventory |
|-----------------------|-----------|
| ![AMA and Data Collection](assets/images/observability-ama-dcr.png) | ![Observability inventory](assets/images/observability-inventory.png) |

### Policy & Security

| Policy Overview | Exemptions | Remediation |
|-----------------|------------|-------------|
| ![Policy overview](assets/images/policy-overview.png) | ![Policy exemptions](assets/images/policy-exemption.png) | ![Policy remediation](assets/images/policy-remediation.png) |

| Tag Compliance |
|----------------|
| ![Tag Compliance](assets/images/policy-tags.png) |

| Security Overview | Security Recommendations |
|-------------------|--------------------------|
| ![Security overview](assets/images/security-overview.png) | ![Security recommendations](assets/images/security-recommendation.png) |

### Findings

| General | Cost | Observability |
|---------|------|---------------|
| ![General findings](assets/images/findings-general.png) | ![Cost findings](assets/images/findings-cost.png) | ![Observability findings](assets/images/findings-observability.png) |

---

## ✅ Requirements

- **PowerShell 7.1+** (`pwsh`)
- **Az PowerShell modules**: `Az.Accounts`, `Az.ResourceGraph`
- An **Azure session**. Without one, or when it has expired, AER opens the sign-in with a device code
- **Azure RBAC** on the target scope:
  - `Reader` — minimum, for inventory and most pages
  - `Monitoring Reader` — recommended, for richer observability data
  - `Cost Management Reader` — for the cost and the savings. *Reader* also works in most agreements, when the billing owner lets users see the charges. Without access, the pages say that the cost was not read
  - To read App Service settings (App Insights coverage) the identity needs `Microsoft.Web/sites/config/list/Action` ; with plain *Reader* that signal is skipped gracefully. App settings can hold secrets: AER only checks for the Application Insights names and writes no setting to the report ([details](https://kutia.io/azure-estate-report/guide.html#permissions)).

## 📦 Installation

```powershell
Install-Module AER -Scope CurrentUser
```

This installs the module from the [PowerShell Gallery](https://www.powershellgallery.com/packages/AER), with `Az.Accounts` and `Az.ResourceGraph`. To run it from the source code instead, see [Development setup](#development-setup).

To update, use:

```powershell
Update-AerModule
```

It installs the newest version and removes the older ones. `Update-Module` keeps them, because PowerShell installs each version next to the others. `Update-AerModule` exists since version 0.2.1, so the first time run `Update-Module AER`, open a new window and then run `Update-AerModule`.

## 🚀 Quick start

```powershell
# Generate the report for every subscription you can access.
# If you are not signed in to Azure, the sign-in page opens and the code to type is shown here.
Invoke-AerReport -OpenReport
```

The report is written to `.\aer-report\index.html` (override with `-OutputPath`). `-OpenReport` opens it in your default browser when it's ready.

Exports are written beside it: `.\aer-report\exports\aer-report.xlsx` and `.\aer-report\exports\aer-report.pdf`.

To validate the layout without Azure access, use the built-in sample dataset:

```powershell
Invoke-AerReport -SampleData -OutputPath .\aer-sample -OpenReport
```

```
  AER · Azure Estate Report v0.3.4
  ──────────────────────────────────────────────
  ▶ Resolving Azure context…
  ✓ Signed in as you@contoso.com  tenant: contoso.onmicrosoft.com
  ✓ 21 subscription(s) in scope
  ▶ Collecting estate data…  24 collectors · parallelism 4
  ✓ Collected all 22 data sets
  ▶ Rendering HTML report…
  ✓ Report generated  C:\...\aer-report\index.html
  ✓ Excel export      C:\...\aer-report\exports\aer-report.xlsx
  ✓ PDF export        C:\...\aer-report\exports\aer-report.pdf

  Summary
  ──────────────────────────────────────
    Subscriptions                    21
    Resource groups                 312
    Resources                     4,096
    ...
  ✓ Done.
```

## 🛠️ Usage

```powershell
# All subscriptions in the current context
Invoke-AerReport

# Custom output folder + open when done
Invoke-AerReport -OutputPath C:\Reports\Contoso -OpenReport

# Only specific subscriptions
Invoke-AerReport -SubscriptionId '00000000-0000-0000-0000-000000000000','1111...'

# Exclude subscriptions by name, with more parallelism
Invoke-AerReport -ExcludeSubscriptionName 'Sandbox','Lab' -MaxParallelCollectors 8

# Show what changed since an earlier report
Invoke-AerReport -OutputPath .\report-june -CompareWith .\report-may

# Check the tags against your own rules
Invoke-AerReport -TagRules .\tag-rules.json

# The report in Portuguese, with the cost in US dollars
Invoke-AerReport -Language pt-BR -Currency USD

# A report without real names, IDs or addresses
Invoke-AerReport -OutputPath .\report-to-share -Anonymize

# Azure Government (AzureChinaCloud for Azure in China)
Connect-AzAccount -Environment AzureUSGovernment
Invoke-AerReport

# Generate a layout/demo report with built-in sample data
Invoke-AerReport -SampleData -OutputPath .\aer-sample -OpenReport

# Capture a summary object for automation
$r = Invoke-AerReport -PassThru
$r.Resources; $r.Score; $r.MonthlyCost; $r.MonthlySavings; $r.IndexHtml; $r.ExcelWorkbook; $r.PdfReport
```

### Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `-OutputPath` | string | `.\aer-report` | Folder for the HTML report (created if missing). Entry point: `index.html`. |
| `-SubscriptionId` | string[] | *(all)* | One or more subscription IDs to include. |
| `-ExcludeSubscriptionName` | string[] | *(none)* | Exclude subscriptions with this text in any part of the name (case-insensitive). |
| `-ManagementGroup` | string | *(none)* | Name or ID of a management group. The report has only the subscriptions under it, at any level. |
| `-MaxParallelCollectors` | int (1–10) | `4` | Number of collectors to run concurrently. |
| `-CompareWith` | string | *(none)* | Folder of an earlier report. The Changes page shows what was added, removed or changed since then, and the score keeps its history. |
| `-TagRules` | string | *(none)* | JSON file with the tags that every resource must have. See [Tag rules](#tag-rules). |
| `-Currency` | `Billing`, `USD` | `Billing` | Currency of the cost. With subscriptions billed in more than one currency, the report uses dollars. |
| `-Language` | `en`, `pt-BR` | `en` | Language of the pages, the workbook and the PDF. The text that Azure writes, such as Advisor recommendations, stays in English. |
| `-Anonymize` | switch | off | Replace names, IDs and addresses with labels such as `resource-12`. [Review the result](https://kutia.io/azure-estate-report/guide.html#share) before you share it. |
| `-SampleData` | switch | off | Generate a rich fake-data report without connecting to Azure. Useful for screenshots, demos and layout validation. |
| `-OpenReport` | switch | off | Open the report in the browser when finished. |
| `-PassThru` | switch | off | Return a summary object (paths, counts, duration). |

### Tag rules

Write the rules in a JSON file, such as [examples/tag-rules.json](examples/tag-rules.json), and give its path with `-TagRules`:

```json
{
  "required": [
    { "name": "owner" },
    { "name": "environment", "allowed": ["prod", "test", "dev"] },
    { "name": "costCenter", "pattern": "^cc-[0-9]{4}$" }
  ],
  "excludeTypes": ["microsoft.network/networkwatchers"]
}
```

- `allowed` is the list of accepted values, and `pattern` is a regular expression. A rule with only the name accepts any value.
- Azure ignores the case of tag names, and so does AER. The values must match the case.
- `excludeTypes` leaves out types of resource. It accepts `*`, such as `microsoft.insights/*`.

### How the score works

Each pillar is the average of the signals that the report could read, from 0 to 100, and the overall score is the average of the pillars. The signals are the Azure Advisor score, Defender for Cloud assessments, the checks of the General page, the cost without waste, diagnostic settings, the Azure Monitor Agent, policy compliance and your tag rules. The Well-Architected Score page lists each one with its value. It is a guide to follow the evolution, and not the official assessment of Microsoft.

To see the evolution, compare each report with the one before it: `Invoke-AerReport -OutputPath .\report-june -CompareWith .\report-may`.

Full help is available in the console:

```powershell
Get-Help Invoke-AerReport -Full
Get-Help Invoke-AerReport -Examples
```

---

## 🔒 Security & privacy

- **Read-only by design.** AER only issues read/list/query calls (Resource Graph + ARM GET / `POST …/summarize|queryResults|list`). It performs no write operations.
- **Your data stays with you.** Collection happens locally with your credentials; the resulting HTML embeds the data in `assets/data.js`. Nothing is uploaded anywhere.
- **Offline.** The generated report has no external dependencies and works under `file://`.
- ⚠️ The report contains environment metadata (resource names, IDs, configuration). Treat the output folder as you would any infrastructure inventory.

## 🧱 Architecture

```
AER.psd1 / AER.psm1          Module manifest + loader (dot-sources everything)
Public/Invoke-AERReport.ps1  Orchestrator (context → parallel collection → render)
Core/ResourceGraph.ps1       ARG query helper, columnar-safe row expander, ARM batch, aggregators
Core/Compare.ps1             What changed between two reports
Core/Savings.ps1             The cost of each resource in the cost findings
Core/Score.ps1               The score of each pillar
Core/ServiceCatalog.ps1      The services and the properties that the report reads
Core/Topology.ps1            Networks, gateways and connections for the diagrams
Core/Tags.ps1                The tag rules and who follows them
Core/Remediation.ps1         The command that fixes each finding
Core/Anonymize.ps1           Labels in place of names, IDs and addresses
Collectors/*.ps1             One Get-Aer* function per domain → returns a plain object
Renderer/
  Dashboard.ps1              Page registry, sidebar nav, per-page HTML scaffolds, document shell
  Export.ps1                 Offline XLSX/PDF generation and native OpenXML/PDF helpers
  Assets/Script.ps1          The single-IIFE vanilla-JS app (tables, charts, diagrams)
  Assets/ScriptDetails.ps1   The side panel and the pages of services and operations
  Assets/ScriptTopology.ps1  The diagrams of the Topology page
  Assets/Style.ps1           The stylesheet, with the light and dark themes
  Assets/Icons.ps1           The icons (Lucide)
  Assets/Strings.ps1         The Portuguese texts
examples/tag-rules.json      An example for -TagRules
```

The flow: **collectors** query Azure and return PowerShell objects → the orchestrator serializes them into `window.AerData` → the **renderer** emits one HTML file per page plus shared `assets/` (style.css, app.js, data.js, services.js) → the exporter creates `exports/aer-report.xlsx` and `exports/aer-report.pdf`. The JS reads `AerData` and builds the UI on the client.

---

## 🤝 How to contribute

Contributions are very welcome — new collectors, pages, checks, fixes and docs. [CONTRIBUTING.md](CONTRIBUTING.md) has the rules, the tests and how to release. To report a vulnerability, follow [SECURITY.md](SECURITY.md).

### Development setup

```powershell
git clone https://github.com/KutiaIO/azure-estate-report.git
cd azure-estate-report
Install-Module Az.Accounts, Az.ResourceGraph -Scope CurrentUser
Connect-AzAccount
Import-Module ./AER.psd1 -Force
Invoke-AerReport -OutputPath ./output-test   # ./output-test is git-ignored
```

> 💡 PowerShell caches imported modules. After editing any `.ps1`, re-run `Import-Module ./AER.psd1 -Force` (or use a fresh terminal) before regenerating.

### Branching & PR flow

1. Branch off `main` (e.g. `feature-xxxx` / `fix-...`).
2. Make focused commits.
3. Open a Pull Request into `main`. Keep PRs scoped to one feature/fix.
4. Describe what changed and how you validated it.

### Adding a new domain section (the pattern)

1. **Collector** — create `Collectors/MyThing.ps1` with `Get-AerMyThing` returning a `[pscustomobject]`.
2. **Wire it** in `Public/Invoke-AERReport.ps1` (four touch points): the `$collectors` array, the `$collectorFile` switch, the `$data` switch, and the `$reportData` key.
3. **Page** — in `Renderer/Dashboard.ps1`: add a `$script:AerPages` entry, a `navItem` in the sidebar, and an HTML scaffold in `Get-AerPageContent`.
4. **Render** — in `Renderer/Assets/Script.ps1`: read `d.myThing` and build the UI (reuse `initDataTable`, `renderDonut`, `renderBars`, `setHeader`, `kvGrid`, the cell-pill helpers).
5. **Language** — put the text for people inside `T('...')`, in English, and add its line to `Renderer/Assets/Strings.ps1`. A test finds the texts without a translation.

### Conventions & gotchas (learned the hard way)

- **Target PowerShell 7**; use `CancellationToken`-friendly, read-only Azure calls only.
- **ARG columnar quirk:** `Search-AzGraph` may intermittently return one *columnar* object instead of per-row objects. For scalar-only `project` queries, wrap results with `Expand-AerRows` (in `Core/ResourceGraph.ps1`). Don't use it on queries that legitimately return array-valued columns.
- **Management-group-scoped resources** (e.g. Policy assignments/exemptions) are **dropped** by a subscription-scoped query — query the ARG REST endpoint **without** a `subscriptions` filter (and `resultFormat=objectArray`) when you need MG scope.
- **KQL reserved words:** don't use `kind` as a `project` output column (alias it, e.g. `dcrKind = tostring(kind)`).
- **PowerShell automatic vars:** never reuse `$pid` or `$host` as your own variables (read-only).
- **JSON arrays:** `ConvertTo-Json` unwraps single-element arrays — the JS side normalizes lists with `toArr()`; PS7 `ConvertFrom-Json` auto-parses ISO dates to `[datetime]` (format defensively).
- **ARM batch:** use `Invoke-AerArmBatch` (≤20 requests/call) for per-resource REST (e.g. diagnostic settings).
- **Validate before committing:**
  ```powershell
  [System.Management.Automation.Language.Parser]::ParseFile('path\to\file.ps1',[ref]$null,[ref]([ref]$errs).Value)
  Import-Module ./AER.psd1 -Force; Invoke-AerReport -OutputPath ./output-test
  ```

---

## 🗺️ Roadmap

- Per-category detail pages for additional sections
- Optional CSV export of the collected data

## 📄 License

MIT. See [LICENSE](LICENSE). By [Kutia](https://kutia.io/en/). Not affiliated with Microsoft.

For a deeper look at monitoring, log category by log category, see the [Azure Observability Report](https://kutia.io/azure-observability-report/).
