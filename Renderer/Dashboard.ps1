$script:AerSvgLogo = @'
<svg width="32" height="32" aria-hidden="true" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="aer-tile" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#18234d"/><stop offset="1" stop-color="#070c20"/></linearGradient><linearGradient id="aer-bars" gradientUnits="userSpaceOnUse" x1="12" y1="54" x2="52" y2="9"><stop offset="0" stop-color="#6a3df5"/><stop offset=".5" stop-color="#2f7bff"/><stop offset="1" stop-color="#5fd0ff"/></linearGradient></defs><rect width="64" height="64" rx="16" fill="url(#aer-tile)"/><rect x=".75" y=".75" width="62.5" height="62.5" rx="15.25" fill="none" stroke="#fff" stroke-opacity=".16" stroke-width="1.5"/><g fill="url(#aer-bars)"><path d="M11 40l11.5-7v20H14a3 3 0 0 1-3-3z"/><path d="M26.25 28.5l11.5-7V53h-11.5z"/><path d="M41.5 17L53 10v40a3 3 0 0 1-3 3h-8.5z"/></g></svg>
'@

# Page registry: key → file name + topbar title
$script:AerPages = [ordered]@{
    overview       = @{ File = 'index.html';           Title = 'Overview' }
    score          = @{ File = 'score.html';           Title = 'Well-Architected Score' }
    inventory      = @{ File = 'inventory.html';       Title = 'Resource Inventory' }
    services       = @{ File = 'services.html';        Title = 'All Services' }
    cloudstructure = @{ File = 'cloud-structure.html'; Title = 'Cloud Structure' }
    advisor        = @{ File = 'advisor.html';         Title = 'Azure Advisor' }
    spend          = @{ File = 'spend.html';           Title = 'Cost by Subscription' }
    changes        = @{ File = 'changes.html';         Title = 'Changes' }
    servicehealth  = @{ File = 'service-health.html';  Title = 'Service Health' }
    virtualmachines= @{ File = 'virtual-machines.html'; Title = 'Virtual Machines' }
    vmscalesets    = @{ File = 'vmss.html';            Title = 'Virtual Machine Scale Sets' }
    backup         = @{ File = 'backup.html';          Title = 'Backup' }
    capacity       = @{ File = 'capacity.html';        Title = 'Capacity & Reservations' }
    databases      = @{ File = 'databases.html';       Title = 'Database Services' }
    relational     = @{ File = 'relational-databases.html'; Title = 'Relational Databases' }
    nosql          = @{ File = 'nosql-databases.html';  Title = 'NoSQL Databases' }
    cache          = @{ File = 'cache.html';            Title = 'Cache' }
    analytics      = @{ File = 'analytics.html';        Title = 'Analytics' }
    tablestorage   = @{ File = 'table-storage.html';    Title = 'Table Storage' }
    applications   = @{ File = 'applications.html';     Title = 'Application Services' }
    webapps        = @{ File = 'web-app-services.html'; Title = 'Web / App Services' }
    functions      = @{ File = 'functions-logic.html';  Title = 'Functions & Logic Apps' }
    containers     = @{ File = 'containers.html';       Title = 'Containers' }
    integration    = @{ File = 'api-integration.html';  Title = 'API & Integration' }
    aks            = @{ File = 'aks-clusters.html';     Title = 'AKS Clusters' }
    network        = @{ File = 'network.html';          Title = 'Network' }
    topology       = @{ File = 'topology.html';         Title = 'Topology' }
    vnets          = @{ File = 'vnets.html';            Title = 'Virtual Networks' }
    loadbalancers  = @{ File = 'load-balancers.html';   Title = 'Load Balancers' }
    observability  = @{ File = 'observability.html';    Title = 'Observability' }
    diagsettings   = @{ File = 'diagnostic-settings.html'; Title = 'Diagnostic Settings' }
    amadcr         = @{ File = 'ama-dcr.html';           Title = 'AMA & Data Collection' }
    obsinventory   = @{ File = 'observability-inventory.html'; Title = 'Observability Inventory' }
    policy         = @{ File = 'policy.html';            Title = 'Policy' }
    policyexemptions = @{ File = 'policy-exemptions.html'; Title = 'Policy Exemptions' }
    policyremediation = @{ File = 'policy-remediation.html'; Title = 'Policy Remediation' }
    tags           = @{ File = 'tags.html';              Title = 'Tag Compliance' }
    securityoverview = @{ File = 'security-overview.html'; Title = 'Security' }
    securityrecommendations = @{ File = 'security-recommendations.html'; Title = 'Security Recommendations' }
    security       = @{ File = 'security.html';        Title = 'General Findings' }
    cost           = @{ File = 'cost.html';            Title = 'Cost Optimization' }
    obsfindings    = @{ File = 'observability-findings.html'; Title = 'Observability Recommendations' }
}

# Translates the text and the labels of a template. Only a text that is equal to an entry of the dictionary changes.
function ConvertTo-AerLocalHtml {
    param([string] $Html)
    if (-not $script:AerStrings.Count) { return $Html }
    $text = [regex]::Replace($Html, '>(\s*)([^<>]*[A-Za-z][^<>]*?)(\s*)<', { param($m) '>' + $m.Groups[1].Value + (Get-AerText $m.Groups[2].Value) + $m.Groups[3].Value + '<' })
    return [regex]::Replace($text, '(\s(?:title|placeholder|aria-label)=")([^"]*)(")', { param($m) $m.Groups[1].Value + (Get-AerText $m.Groups[2].Value) + $m.Groups[3].Value })
}

function ConvertTo-AerHtmlText { param($Value) [System.Net.WebUtility]::HtmlEncode("$Value") }

function Get-AerSidebarHtml {
    param([string] $Active)

    $pages = $script:AerPages
    function navItem($key, $label, $badge) {
        $isActive = $key -eq $Active
        $class    = if ($isActive) { ' active' } else { '' }
        $current  = if ($isActive) { ' aria-current="page"' } else { '' }
        $badgeHtml = if ($badge) { "<span class=`"nav-badge $badge`">0</span>" } else { '' }
        "      <a class=`"nav-item$class`"$current data-page=`"$key`" href=`"$($pages[$key].File)`" title=`"$label`">`n" +
        "        <span class=`"nav-icon`">$(Get-AerIcon $key 16)</span><span class=`"nav-label`">$label</span>$badgeHtml`n      </a>"
    }

    @"
<aside class="sidebar" id="sidebar">
  <nav class="sidebar-nav" id="sidebar-nav" aria-label="Pages">
    <div class="nav-group" data-group="assessment">
      <button class="nav-section" type="button"><span class="nav-section-label">Assessment</span><span class="nav-section-chevron">&#9662;</span></button>
      <div class="nav-group-items">
$(navItem 'overview'  'Overview' $null)
$(navItem 'score' 'Well-Architected Score' $null)
$(navItem 'inventory' 'Inventory' $null)
$(navItem 'services' 'All Services' $null)
$(navItem 'cloudstructure' 'Cloud Structure' $null)
$(navItem 'advisor'  'Advisor' $null)
$(navItem 'spend' 'Cost' $null)
$(navItem 'changes' 'Changes' $null)
$(navItem 'servicehealth' 'Service Health' $null)
      </div>
    </div>
    <div class="nav-group" data-group="compute">
      <button class="nav-section" type="button"><span class="nav-section-label">Compute</span><span class="nav-section-chevron">&#9662;</span></button>
      <div class="nav-group-items">
$(navItem 'virtualmachines' 'Virtual Machines' $null)
$(navItem 'vmscalesets' 'VM Scale Sets' $null)
$(navItem 'backup' 'Backup' $null)
$(navItem 'capacity' 'Capacity & Reservations' $null)
      </div>
    </div>
    <div class="nav-group" data-group="databases">
      <button class="nav-section" type="button"><span class="nav-section-label">Databases</span><span class="nav-section-chevron">&#9662;</span></button>
      <div class="nav-group-items">
$(navItem 'databases' 'Overview' $null)
$(navItem 'relational' 'Relational' $null)
$(navItem 'nosql' 'NoSQL' $null)
$(navItem 'cache' 'Cache' $null)
$(navItem 'analytics' 'Analytics' $null)
$(navItem 'tablestorage' 'Table Storage' $null)
      </div>
    </div>
    <div class="nav-group" data-group="applications">
      <button class="nav-section" type="button"><span class="nav-section-label">Applications</span><span class="nav-section-chevron">&#9662;</span></button>
      <div class="nav-group-items">
$(navItem 'applications' 'Overview' $null)
$(navItem 'webapps' 'Web / App Services' $null)
$(navItem 'functions' 'Functions & Logic' $null)
$(navItem 'containers' 'Containers' $null)
$(navItem 'integration' 'API & Integration' $null)
$(navItem 'aks' 'AKS Clusters' $null)
      </div>
    </div>
    <div class="nav-group" data-group="network">
      <button class="nav-section" type="button"><span class="nav-section-label">Network</span><span class="nav-section-chevron">&#9662;</span></button>
      <div class="nav-group-items">
$(navItem 'network' 'Overview' $null)
$(navItem 'topology' 'Topology' $null)
$(navItem 'vnets' 'Virtual Networks' $null)
$(navItem 'loadbalancers' 'Load Balancers' $null)
      </div>
    </div>
    <div class="nav-group" data-group="observability">
      <button class="nav-section" type="button"><span class="nav-section-label">Observability</span><span class="nav-section-chevron">&#9662;</span></button>
      <div class="nav-group-items">
$(navItem 'observability' 'Overview' $null)
$(navItem 'diagsettings' 'Diagnostic Settings' $null)
$(navItem 'amadcr' 'AMA & Data Collection' $null)
$(navItem 'obsinventory' 'Inventory' $null)
      </div>
    </div>
    <div class="nav-group" data-group="policy">
      <button class="nav-section" type="button"><span class="nav-section-label">Policy</span><span class="nav-section-chevron">&#9662;</span></button>
      <div class="nav-group-items">
$(navItem 'policy' 'Overview' $null)
$(navItem 'policyexemptions' 'Exemptions' $null)
$(navItem 'policyremediation' 'Remediation' $null)
$(navItem 'tags' 'Tags' $null)
      </div>
    </div>
    <div class="nav-group" data-group="securitysection">
      <button class="nav-section" type="button"><span class="nav-section-label">Security</span><span class="nav-section-chevron">&#9662;</span></button>
      <div class="nav-group-items">
$(navItem 'securityoverview' 'Overview' $null)
$(navItem 'securityrecommendations' 'Recommendations' $null)
      </div>
    </div>
    <div class="nav-group" data-group="findings">
      <button class="nav-section" type="button"><span class="nav-section-label">Findings</span><span class="nav-section-chevron">&#9662;</span></button>
      <div class="nav-group-items">
$(navItem 'security' 'General' 'bad')
$(navItem 'cost'     'Cost' 'warn')
$(navItem 'obsfindings' 'Observability' 'warn')
      </div>
    </div>
  </nav>

</aside>
"@
}

# A card with a table that initDataTable fills
function Get-AerTableHtml {
    param([string] $Prefix, [string] $SearchPlaceholder)
    @"
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon">$(Get-AerIcon search 14)</span><input type="text" id="$Prefix-global-search" placeholder="$SearchPlaceholder"/></div>
          <div class="table-active-filters" id="$Prefix-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="$Prefix-table"><colgroup id="$Prefix-colgroup"></colgroup><thead id="$Prefix-thead"></thead><tbody id="$Prefix-tbody"></tbody></table></div>
        <div class="pager" id="$Prefix-pager"></div>
      </div>
"@
}

function Get-AerServicePageHtml {
    param([string] $Prefix, [string] $SearchPlaceholder)
    @"
      <div class="page-header" id="$Prefix-header"></div>

      <h2 class="section-title">Summary</h2>
      <div class="stat-tiles" id="$Prefix-tiles"></div>

      <h2 class="section-title">Resources</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search">
            <span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span>
            <input type="text" id="$Prefix-global-search" placeholder="$SearchPlaceholder"/>
          </div>
          <div class="table-active-filters" id="$Prefix-active-filters"></div>
        </div>
        <div class="table-scroll">
          <table class="aer-table" id="$Prefix-table">
            <colgroup id="$Prefix-colgroup"></colgroup>
            <thead id="$Prefix-thead"></thead>
            <tbody id="$Prefix-tbody"></tbody>
          </table>
        </div>
        <div class="pager" id="$Prefix-pager"></div>
      </div>
"@
}

function Get-AerOverviewPageHtml {
    param([string] $Prefix)
    @"
      <div class="page-header" id="$Prefix-header"></div>

      <h2 class="section-title">Summary</h2>
      <div class="stat-tiles" id="$Prefix-tiles"></div>

      <h2 class="section-title">Distribution</h2>
      <div class="charts-row">
        <div class="card"><h3>By Category</h3><div id="$Prefix-chart-category"></div></div>
        <div class="card"><h3>Top Resource Types</h3><div id="$Prefix-chart-type"></div></div>
        <div class="card"><h3>By Region</h3><div id="$Prefix-chart-region"></div></div>
      </div>
"@
}

function Get-AerPageContent {
    param([string] $Page)

    switch ($Page) {
        'overview' {
@'
      <h2 class="section-title">Executive Summary</h2>
      <div class="kpi-grid" id="kpi-grid"></div>

      <h2 class="section-title">Resource Inventory</h2>
      <div class="charts-row">
        <div class="card"><h3>Resources by Subscription</h3><div id="chart-by-sub"></div></div>
        <div class="card"><h3>Top Resource Types</h3><div id="chart-by-type"></div></div>
        <div class="card"><h3>Distribution by Region</h3><div id="chart-by-region"></div></div>
      </div>

      <h2 class="section-title">Azure Advisor</h2>
      <div class="card">
        <div class="advisor-header">
          <h3>Recommendations by Category</h3>
          <span class="high-impact-badge" id="advisor-high-badge"></span>
        </div>
        <div class="advisor-cards" id="advisor-grid"></div>
      </div>

      <h2 class="section-title">Findings</h2>
      <div class="bottom-row">
        <div class="card">
          <h3>Top Security Gaps</h3>
          <div id="security-list-ov"></div>
        </div>
        <div class="card">
          <h3>Cost Waste Opportunities</h3>
          <div id="cost-list-ov"></div>
        </div>
      </div>
'@
        }
        'services' {
@"
      <div class="page-header" id="services-header"></div>
      <div class="services">
        <div class="card services-side">
          <div class="table-search"><span class="table-search-icon">$(Get-AerIcon search 14)</span><input type="text" id="services-search" placeholder="Search services..."/></div>
          <nav class="services-list" id="services-list" aria-label="Services"></nav>
        </div>
        <div class="services-table" id="services-table"></div>
      </div>
"@
        }
        'topology' {
@"
      <div class="page-header" id="topo-header"></div>
      <div class="card">
        <div class="tabs" role="tablist" aria-label="Topology">
          <button type="button" role="tab" data-view="network" aria-selected="true">Networks</button>
          <button type="button" role="tab" data-view="balancers" aria-selected="false">Load Balancers</button>
          <button type="button" role="tab" data-view="resources" aria-selected="false">Resources</button>
        </div>
        <div class="graph-toolbar">
          <div class="graph-filters">
            <button class="graph-filter-btn" id="topo-f-sub" type="button">&#9662; Subscription</button>
            <button class="graph-filter-btn" id="topo-f-rg" type="button">&#9662; Resource Group</button>
            <button class="graph-filter-btn" id="topo-f-name" type="button">&#9662; Name</button>
            <select class="field" id="topo-level" aria-label="Level of detail"><option value="networks">Only networks</option><option value="subnets">Networks and subnets</option><option value="resources">Networks, subnets and resources</option></select>
            <select class="field" id="topo-peers" aria-label="Other peerings" style="display:none"><option value="one">Peerings of one network</option><option value="all">All the peerings</option></select>
            <div class="table-search topo-search"><span class="table-search-icon">$(Get-AerIcon search 14)</span><input type="text" id="topo-search" placeholder="Find in the diagram"/></div>
            <span class="cell-muted" id="topo-found" aria-live="polite"></span>
          </div>
          <div class="tree-controls">
            <button class="tree-btn" id="topo-out" type="button" title="Zoom out" aria-label="Zoom out">&#8722;</button>
            <span class="tree-zoom-label" id="topo-zoom">100%</span>
            <button class="tree-btn" id="topo-in" type="button" title="Zoom in" aria-label="Zoom in">&#43;</button>
            <button class="tree-btn" id="topo-fit" type="button">Fit</button>
            <button class="tree-btn" id="topo-png" type="button">&#11015; PNG</button>
            <button class="tree-btn" id="topo-svg" type="button">&#11015; SVG</button>
            <button class="tree-btn" id="topo-drawio" type="button">&#11015; draw.io</button>
          </div>
        </div>
        <div class="graph-wrap topo-wrap" id="topo-graph"></div>
        <div class="graph-legend" id="topo-legend">
          <span class="graph-legend-item"><span class="graph-line" style="border-color:var(--ok)"></span>Connected</span>
          <span class="graph-legend-item"><span class="graph-line gw"></span>Peering with gateway transit</span>
          <span class="graph-legend-item"><span class="graph-line" style="border-color:var(--err);border-top-style:dashed"></span>Not connected</span>
          <span class="graph-legend-item"><span class="graph-line" style="border-color:var(--c2);border-top-style:dashed"></span>Other peerings, such as between two spokes</span>
          <span class="graph-legend-item" id="topo-peers-note" style="display:none"></span>
        </div>
        <div class="graph-legend" id="topo-legend-lb" style="display:none">
          <span class="graph-legend-item"><span class="status-dot ok"></span>Online: the endpoint answers the health check</span>
          <span class="graph-legend-item"><span class="status-dot bad"></span>Degraded, stopped or disabled</span>
          <span class="graph-legend-item"><span class="graph-line"></span>No dot: the report has no health status. Azure gives it here only for Traffic Manager.</span>
        </div>
      </div>
"@
        }
        'servicehealth' {
@"
      <div class="page-header" id="health-header"></div>

      <h2 class="section-title">Summary</h2>
      <div class="stat-tiles" id="health-tiles"></div>

      <h2 class="section-title">Events</h2>
$(Get-AerTableHtml 'events' 'Search events...')

      <h2 class="section-title">Retirements</h2>
$(Get-AerTableHtml 'retire' 'Search resources...')

      <h2 class="section-title">Support Requests</h2>
$(Get-AerTableHtml 'tickets' 'Search requests...')
"@
        }
        'backup' {
@"
      <div class="page-header" id="backup-header"></div>

      <h2 class="section-title">Summary</h2>
      <div class="stat-tiles" id="backup-tiles"></div>

      <h2 class="section-title">Virtual Machines without a Backup</h2>
$(Get-AerTableHtml 'unprot' 'Search machines...')

      <h2 class="section-title">Protected Items</h2>
$(Get-AerTableHtml 'backup' 'Search items...')
"@
        }
        'capacity' {
@"
      <div class="page-header" id="capacity-header"></div>

      <h2 class="section-title">Summary</h2>
      <div class="stat-tiles" id="capacity-tiles"></div>

      <h2 class="section-title">Compute Quotas in Use</h2>
$(Get-AerTableHtml 'quota' 'Search quotas...')

      <h2 class="section-title">Recommended Reservations</h2>
$(Get-AerTableHtml 'offer' 'Search reservations...')

      <h2 class="section-title">Storage Accounts by Size</h2>
$(Get-AerTableHtml 'store' 'Search storage accounts...')
"@
        }
        'score' {
@'
      <div class="page-header" id="score-header"></div>

      <h2 class="section-title">Pillars</h2>
      <div class="pillar-grid" id="score-pillars"></div>

      <h2 class="section-title">Evolution</h2>
      <div class="card"><h3>Overall score in each report</h3><div id="score-history"></div></div>

      <h2 class="section-title">How the score is made</h2>
      <div class="card">
        <p class="card-text">Each pillar is the average of its signals, from 0 to 100, and the overall score is the average of the pillars. A signal that could not be read is left out.</p>
        <div class="table-scroll"><table class="aer-table simple"><thead><tr><th>Pillar</th><th>Signal</th><th>Measured</th><th>Score</th></tr></thead><tbody id="score-signals"></tbody></table></div>
      </div>
'@
        }
        'spend' {
@'
      <div class="page-header" id="spend-header"></div>

      <h2 class="section-title">Summary</h2>
      <div class="stat-tiles" id="spend-tiles"></div>

      <h2 class="section-title">Distribution</h2>
      <div class="charts-row">
        <div class="card"><h3>By Subscription</h3><div id="spend-chart-sub"></div></div>
        <div class="card"><h3>By Service</h3><div id="spend-chart-service"></div></div>
      </div>

      <h2 class="section-title">Subscriptions</h2>
      <div class="card">
        <div class="table-scroll"><table class="aer-table simple"><thead><tr><th>Subscription</th><th>Cost in 30 days</th><th>Share</th></tr></thead><tbody id="spendsub-tbody"></tbody></table></div>
        <div class="pager" id="spendsub-pager"></div>
      </div>

      <h2 class="section-title">Most Expensive Resources</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="spend-global-search" placeholder="Search resources..."/></div>
          <div class="table-active-filters" id="spend-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="spend-table"><colgroup id="spend-colgroup"></colgroup><thead id="spend-thead"></thead><tbody id="spend-tbody"></tbody></table></div>
        <div class="pager" id="spend-pager"></div>
      </div>
'@
        }
        'tags' {
@'
      <div class="page-header" id="tags-header"></div>

      <h2 class="section-title">Summary</h2>
      <div class="stat-tiles" id="tags-tiles"></div>
      <div id="tags-help"></div>

      <h2 class="section-title">Coverage</h2>
      <div class="charts-row">
        <div class="card"><h3>By Subscription</h3><div id="tags-chart-sub"></div></div>
        <div class="card"><h3>Most Used Tags</h3><div id="tags-chart-top"></div></div>
      </div>

      <div id="tags-body">
      <h2 class="section-title">Rules</h2>
      <div class="card">
        <div class="table-scroll"><table class="aer-table simple"><thead><tr><th>Tag</th><th>Accepted values</th><th>Correct</th><th>Missing</th><th>Not accepted</th><th>Compliance</th></tr></thead><tbody id="tags-rules"></tbody></table></div>
      </div>

      <h2 class="section-title">Resources that do not follow the rules</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="tags-global-search" placeholder="Search resources..."/></div>
          <div class="table-active-filters" id="tags-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="tags-table"><colgroup id="tags-colgroup"></colgroup><thead id="tags-thead"></thead><tbody id="tags-tbody"></tbody></table></div>
        <div class="pager" id="tags-pager"></div>
      </div>
      </div>
'@
        }
        'inventory' {
@'
      <div class="page-header" id="inv-header"></div>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search">
            <span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span>
            <input type="text" id="res-global-search" placeholder="Search all resources..."/>
          </div>
          <div class="table-active-filters" id="res-active-filters"></div>
        </div>
        <div class="table-scroll">
          <table class="aer-table" id="res-table">
            <colgroup id="res-colgroup"></colgroup>
            <thead id="res-thead"></thead>
            <tbody id="res-tbody"></tbody>
          </table>
        </div>
        <div class="pager" id="res-pager"></div>
      </div>
'@
        }
        'cloudstructure' {
@'
      <div class="page-header" id="cs-header"></div>
      <div class="cs-grid">
        <div class="card">
          <h3>Management Groups</h3>
          <div class="table-scroll">
            <table class="aer-table simple">
              <thead><tr><th>ID</th><th>Name</th><th>Parent Management Group</th></tr></thead>
              <tbody id="mg-tbody"></tbody>
            </table>
          </div>
          <div class="pager" id="mg-pager"></div>
        </div>
        <div class="card">
          <h3>Subscriptions</h3>
          <div class="table-scroll">
            <table class="aer-table simple">
              <thead><tr><th>ID</th><th>Name</th><th>Management Group</th></tr></thead>
              <tbody id="sub-tbody"></tbody>
            </table>
          </div>
          <div class="pager" id="sub-pager"></div>
        </div>
      </div>

      <h2 class="section-title">Hierarchy Diagram</h2>
      <div class="card">
        <div class="tree-toolbar">
          <div class="tree-legend">
            <span class="tree-legend-item"><span class="tree-dot root"></span>Tenant Root</span>
            <span class="tree-legend-item"><span class="tree-dot mg"></span>Management Group</span>
            <span class="tree-legend-item"><span class="tree-dot sub"></span>Subscription</span>
          </div>
          <div class="tree-controls">
            <button class="tree-btn" id="mg-zoom-out" title="Zoom out">&#8722;</button>
            <span class="tree-zoom-label" id="mg-zoom-label">100%</span>
            <button class="tree-btn" id="mg-zoom-in" title="Zoom in">&#43;</button>
            <button class="tree-btn" id="mg-zoom-reset" title="Reset zoom">Reset</button>
            <button class="tree-btn primary" id="mg-export-png" title="Download as PNG image">&#8681; PNG</button>
            <button class="tree-btn" id="mg-export-svg" title="Download as SVG vector">&#8681; SVG</button>
          </div>
        </div>
        <div class="tree-wrap" id="mg-tree-wrap"></div>
      </div>
'@
        }
        'security' {
@'
      <div class="page-header" id="sec-header"></div>
      <h2 class="section-title">General Findings</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="secf-global-search" placeholder="Search findings..."/></div>
          <div class="table-active-filters" id="secf-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="secf-table"><colgroup id="secf-colgroup"></colgroup><thead id="secf-thead"></thead><tbody id="secf-tbody"></tbody></table></div>
        <div class="pager" id="secf-pager"></div>
      </div>
'@
        }
        'changes' {
@'
      <div class="page-header" id="chg-header"></div>
      <div id="chg-empty"></div>
      <div id="chg-body">
        <div id="chg-scope"></div>
        <h2 class="section-title">Totals</h2>
        <div class="stat-tiles" id="chg-tiles"></div>
        <h2 class="section-title">Findings</h2>
        <div class="card">
          <div class="table-scroll"><table class="aer-table simple"><thead><tr><th>Finding</th><th>Area</th><th>Before</th><th>Now</th><th>Change</th></tr></thead><tbody id="chgf-tbody"></tbody></table></div>
          <div class="pager" id="chgf-pager"></div>
        </div>
        <h2 class="section-title">Resources</h2>
        <div class="card">
          <div class="table-toolbar">
            <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="chg-global-search" placeholder="Search changes..."/></div>
            <div class="table-active-filters" id="chg-active-filters"></div>
          </div>
          <div class="table-scroll"><table class="aer-table" id="chg-table"><colgroup id="chg-colgroup"></colgroup><thead id="chg-thead"></thead><tbody id="chg-tbody"></tbody></table></div>
          <div class="pager" id="chg-pager"></div>
        </div>
      </div>
'@
        }
        'cost' {
@'
      <div class="page-header" id="cost-header"></div>
      <h2 class="section-title">Cost Findings</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="costf-global-search" placeholder="Search findings..."/></div>
          <div class="table-active-filters" id="costf-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="costf-table"><colgroup id="costf-colgroup"></colgroup><thead id="costf-thead"></thead><tbody id="costf-tbody"></tbody></table></div>
        <div class="pager" id="costf-pager"></div>
      </div>
'@
        }
        'obsfindings' {
@'
      <div class="page-header" id="obsf-header"></div>
      <h2 class="section-title">Observability Recommendations</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="obsf-global-search" placeholder="Search recommendations..."/></div>
          <div class="table-active-filters" id="obsf-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="obsf-table"><colgroup id="obsf-colgroup"></colgroup><thead id="obsf-thead"></thead><tbody id="obsf-tbody"></tbody></table></div>
        <div class="pager" id="obsf-pager"></div>
      </div>
'@
        }
        'advisor' {
@'
      <div class="page-header" id="adv-header"></div>
      <div class="card" style="margin-bottom:16px">
        <div class="advisor-header">
          <h3>Recommendations by Category</h3>
          <span class="high-impact-badge" id="advisor-high-badge-pg"></span>
        </div>
        <div class="advisor-cards" id="advisor-grid-pg"></div>
      </div>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search">
            <span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span>
            <input type="text" id="adv-global-search" placeholder="Search all recommendations..."/>
          </div>
          <div class="table-active-filters" id="adv-active-filters"></div>
        </div>
        <div class="table-scroll">
          <table class="aer-table" id="adv-table">
            <colgroup id="adv-colgroup"></colgroup>
            <thead id="adv-thead"></thead>
            <tbody id="adv-tbody"></tbody>
          </table>
        </div>
        <div class="pager" id="adv-pager"></div>
      </div>
'@
        }
        'virtualmachines' {
@'
      <div class="page-header" id="vm-header"></div>

      <h2 class="section-title">Compute Summary</h2>
      <div class="stat-tiles" id="vm-tiles"></div>

      <h2 class="section-title">Virtual Machines</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search">
            <span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span>
            <input type="text" id="vm-global-search" placeholder="Search all VMs..."/>
          </div>
          <div class="table-active-filters" id="vm-active-filters"></div>
        </div>
        <div class="table-scroll">
          <table class="aer-table" id="vm-table">
            <colgroup id="vm-colgroup"></colgroup>
            <thead id="vm-thead"></thead>
            <tbody id="vm-tbody"></tbody>
          </table>
        </div>
        <div class="pager" id="vm-pager"></div>
      </div>
'@
        }
        'vmscalesets' {
@'
      <div class="page-header" id="vmss-header"></div>

      <h2 class="section-title">Compute Summary</h2>
      <div class="stat-tiles" id="vmss-tiles"></div>

      <h2 class="section-title">Virtual Machine Scale Sets</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search">
            <span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span>
            <input type="text" id="vmss-global-search" placeholder="Search all scale sets..."/>
          </div>
          <div class="table-active-filters" id="vmss-active-filters"></div>
        </div>
        <div class="table-scroll">
          <table class="aer-table" id="vmss-table">
            <colgroup id="vmss-colgroup"></colgroup>
            <thead id="vmss-thead"></thead>
            <tbody id="vmss-tbody"></tbody>
          </table>
        </div>
        <div class="pager" id="vmss-pager"></div>
      </div>
'@
        }
        'databases' {
@'
      <div class="page-header" id="db-header"></div>

      <h2 class="section-title">Database Estate</h2>
      <div class="stat-tiles" id="db-tiles"></div>

      <h2 class="section-title">Distribution</h2>
      <div class="charts-row">
        <div class="card"><h3>Services by Category</h3><div id="db-chart-category"></div></div>
        <div class="card"><h3>Top Service Types</h3><div id="db-chart-type"></div></div>
        <div class="card"><h3>Services by Region</h3><div id="db-chart-region"></div></div>
      </div>

      <h2 class="section-title">Families</h2>
      <div class="bottom-row">
        <div class="card"><h3>Cosmos DB by API</h3><div id="db-chart-cosmos"></div></div>
        <div class="card"><h3>Azure Cache for Redis by Tier</h3><div id="db-chart-redis"></div></div>
      </div>
'@
        }
        'relational' {
@'
      <div class="page-header" id="rel-header"></div>

      <h2 class="section-title">Relational Services</h2>
      <div class="stat-tiles" id="rel-tiles"></div>

      <h2 class="section-title">Resources</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search">
            <span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span>
            <input type="text" id="rel-global-search" placeholder="Search relational resources..."/>
          </div>
          <div class="table-active-filters" id="rel-active-filters"></div>
        </div>
        <div class="table-scroll">
          <table class="aer-table" id="rel-table">
            <colgroup id="rel-colgroup"></colgroup>
            <thead id="rel-thead"></thead>
            <tbody id="rel-tbody"></tbody>
          </table>
        </div>
        <div class="pager" id="rel-pager"></div>
      </div>
'@
        }
        'nosql'        { Get-AerServicePageHtml -Prefix 'nosql'     -SearchPlaceholder 'Search NoSQL resources...' }
        'cache'        { Get-AerServicePageHtml -Prefix 'cache'     -SearchPlaceholder 'Search cache resources...' }
        'analytics'    { Get-AerServicePageHtml -Prefix 'analytics' -SearchPlaceholder 'Search analytics resources...' }
        'tablestorage' { Get-AerServicePageHtml -Prefix 'table'     -SearchPlaceholder 'Search storage accounts...' }
        'applications' {
@'
      <div class="page-header" id="app-header"></div>

      <h2 class="section-title">Application Estate</h2>
      <div class="stat-tiles" id="app-tiles"></div>

      <h2 class="section-title">Distribution</h2>
      <div class="charts-row">
        <div class="card"><h3>Services by Category</h3><div id="app-chart-category"></div></div>
        <div class="card"><h3>Top Service Types</h3><div id="app-chart-type"></div></div>
        <div class="card"><h3>Services by Region</h3><div id="app-chart-region"></div></div>
      </div>

      <h2 class="section-title">Families</h2>
      <div class="bottom-row">
        <div class="card"><h3>AKS by Kubernetes Version</h3><div id="app-chart-aks"></div></div>
        <div class="card"><h3>App Service Plans by Tier</h3><div id="app-chart-plans"></div></div>
      </div>
'@
        }
        'webapps'     { Get-AerServicePageHtml -Prefix 'webapps'     -SearchPlaceholder 'Search web / app services...' }
        'functions'   { Get-AerServicePageHtml -Prefix 'functions'   -SearchPlaceholder 'Search functions & logic apps...' }
        'containers'  { Get-AerServicePageHtml -Prefix 'containers'  -SearchPlaceholder 'Search container services...' }
        'integration' { Get-AerServicePageHtml -Prefix 'integration' -SearchPlaceholder 'Search API & integration...' }
        'aks'         { Get-AerServicePageHtml -Prefix 'aks'         -SearchPlaceholder 'Search AKS clusters...' }
        'network' {
@'
      <div class="page-header" id="network-header"></div>

      <h2 class="section-title">Resource Counts</h2>
      <div class="stat-tiles" id="network-tiles"></div>

      <h2 class="section-title">Insights</h2>
      <div class="charts-row">
        <div class="card"><h3>IP Address Utilization</h3><div id="network-chart-ip"></div></div>
        <div class="card"><h3>DNS Zones &#8212; Public vs Private</h3><div id="network-chart-dns"></div></div>
        <div class="card"><h3>Applications per Balancer Type</h3><div id="network-chart-balancers"></div></div>
      </div>
'@
        }
        'vnets' {
@'
      <div class="page-header" id="vnet-header"></div>

      <h2 class="section-title">Virtual Networks</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search">
            <span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span>
            <input type="text" id="vnet-global-search" placeholder="Search virtual networks..."/>
          </div>
          <div class="table-active-filters" id="vnet-active-filters"></div>
        </div>
        <div class="table-scroll">
          <table class="aer-table" id="vnet-table">
            <colgroup id="vnet-colgroup"></colgroup>
            <thead id="vnet-thead"></thead>
            <tbody id="vnet-tbody"></tbody>
          </table>
        </div>
        <div class="pager" id="vnet-pager"></div>
      </div>

      <h2 class="section-title">VNet Peering Diagram</h2>
      <div class="card">
        <div class="graph-toolbar">
          <div class="graph-filters">
            <button class="graph-filter-btn" id="vnet-f-sub" type="button">&#9662; Subscription</button>
            <button class="graph-filter-btn" id="vnet-f-rg" type="button">&#9662; Resource Group</button>
            <button class="graph-filter-btn" id="vnet-f-vnet" type="button">&#9662; VNet</button>
            <span class="table-active-filters" id="vnet-filter-tags"></span>
          </div>
          <div class="tree-controls">
            <button class="tree-btn" id="vnet-zoom-out" title="Zoom out">&#8722;</button>
            <span class="tree-zoom-label" id="vnet-zoom-label">100%</span>
            <button class="tree-btn" id="vnet-zoom-in" title="Zoom in">&#43;</button>
            <button class="tree-btn" id="vnet-zoom-reset" title="Reset zoom">Reset</button>
            <button class="tree-btn" id="vnet-download" title="Download PNG">&#11015; PNG</button>
          </div>
        </div>
        <div class="graph-wrap" id="vnet-peering-graph"></div>
        <div class="graph-legend">
          <span class="graph-legend-item"><span class="graph-line gw"></span>Gateway transit / remote gateways</span>
          <span class="graph-legend-item"><span class="graph-line"></span>Standard peering</span>
        </div>
      </div>
'@
        }
        'loadbalancers' {
@'
      <div class="page-header" id="lb-header"></div>

      <h2 class="section-title">Summary</h2>
      <div class="stat-tiles" id="lb-tiles"></div>

      <h2 class="section-title">Load Balancers</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search">
            <span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span>
            <input type="text" id="lb-global-search" placeholder="Search load balancers..."/>
          </div>
          <div class="table-active-filters" id="lb-active-filters"></div>
        </div>
        <div class="table-scroll">
          <table class="aer-table" id="lb-table">
            <colgroup id="lb-colgroup"></colgroup>
            <thead id="lb-thead"></thead>
            <tbody id="lb-tbody"></tbody>
          </table>
        </div>
        <div class="pager" id="lb-pager"></div>
      </div>
'@
        }
        'observability' {
@'
      <div class="page-header" id="obs-header"></div>

      <h2 class="section-title">Monitoring Coverage</h2>
      <div class="stat-tiles" id="obs-kpis"></div>

      <h2 class="section-title">Coverage Analysis</h2>
      <div class="charts-row">
        <div class="card"><h3>Diagnostic Settings Coverage by Subscription</h3><div id="obs-chart-cov-sub"></div></div>
        <div class="card"><h3>Top Resource Types Without Diagnostic Settings</h3><div id="obs-chart-nodiag"></div></div>
      </div>

      <h2 class="section-title">Resource Counts</h2>
      <div class="stat-tiles" id="obs-tiles"></div>
'@
        }
        'diagsettings' {
@'
      <div class="page-header" id="diag-header"></div>

      <h2 class="section-title">Diagnostic Settings Coverage</h2>
      <div class="stat-tiles" id="diag-cards"></div>

      <h2 class="section-title">Resources</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search">
            <span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span>
            <input type="text" id="diag-global-search" placeholder="Search resources..."/>
          </div>
          <div class="table-active-filters" id="diag-active-filters"></div>
        </div>
        <div class="table-scroll">
          <table class="aer-table" id="diag-table">
            <colgroup id="diag-colgroup"></colgroup>
            <thead id="diag-thead"></thead>
            <tbody id="diag-tbody"></tbody>
          </table>
        </div>
        <div class="pager" id="diag-pager"></div>
      </div>
'@
        }
        'amadcr' {
@'
      <div class="page-header" id="dcr-header"></div>

      <h2 class="section-title">Data Collection</h2>
      <div class="stat-tiles" id="dcr-cards"></div>

      <h2 class="section-title">VM &#8594; DCR &#8594; Destination</h2>
      <div class="card">
        <div class="graph-toolbar">
          <div class="graph-filters">
            <button class="graph-filter-btn" id="dcr-f-sub" type="button">&#9662; Subscription</button>
            <button class="graph-filter-btn" id="dcr-f-rg" type="button">&#9662; Resource Group</button>
            <button class="graph-filter-btn" id="dcr-f-machine" type="button">&#9662; Machine</button>
            <button class="graph-filter-btn" id="dcr-f-dcr" type="button">&#9662; DCR</button>
            <span class="table-active-filters" id="dcr-filter-tags"></span>
          </div>
          <div class="tree-controls">
            <button class="tree-btn" id="dcr-zoom-out" title="Zoom out">&#8722;</button>
            <span class="tree-zoom-label" id="dcr-zoom-label">100%</span>
            <button class="tree-btn" id="dcr-zoom-in" title="Zoom in">&#43;</button>
            <button class="tree-btn" id="dcr-zoom-reset" title="Reset zoom">Reset</button>
            <button class="tree-btn" id="dcr-download" title="Download PNG">&#11015; PNG</button>
          </div>
        </div>
        <div class="graph-wrap" id="dcr-graph"></div>
        <div class="graph-legend">
          <span class="graph-legend-item"><span class="graph-dot" style="background:var(--c1)"></span>VM / Arc machine</span>
          <span class="graph-legend-item"><span class="graph-dot" style="background:var(--c2)"></span>Data Collection Rule</span>
          <span class="graph-legend-item"><span class="graph-dot" style="background:var(--c3)"></span>Destination</span>
        </div>
      </div>

      <h2 class="section-title">Data Collection Rules</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="dcrtab-global-search" placeholder="Search DCRs..."/></div>
          <div class="table-active-filters" id="dcrtab-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="dcrtab-table"><colgroup id="dcrtab-colgroup"></colgroup><thead id="dcrtab-thead"></thead><tbody id="dcrtab-tbody"></tbody></table></div>
        <div class="pager" id="dcrtab-pager"></div>
      </div>

      <h2 class="section-title">Machines &amp; Azure Monitor Agent</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="ama-global-search" placeholder="Search machines..."/></div>
          <div class="table-active-filters" id="ama-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="ama-table"><colgroup id="ama-colgroup"></colgroup><thead id="ama-thead"></thead><tbody id="ama-tbody"></tbody></table></div>
        <div class="pager" id="ama-pager"></div>
      </div>

      <h2 class="section-title">Data Collection Endpoints</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="dce-global-search" placeholder="Search endpoints..."/></div>
          <div class="table-active-filters" id="dce-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="dce-table"><colgroup id="dce-colgroup"></colgroup><thead id="dce-thead"></thead><tbody id="dce-tbody"></tbody></table></div>
        <div class="pager" id="dce-pager"></div>
      </div>
'@
        }
        'obsinventory' {
@'
      <div class="page-header" id="obsinv-header"></div>

      <h2 class="section-title">Log Analytics Workspaces</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="obsinv-global-search" placeholder="Search workspaces..."/></div>
          <div class="table-active-filters" id="obsinv-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="obsinv-table"><colgroup id="obsinv-colgroup"></colgroup><thead id="obsinv-thead"></thead><tbody id="obsinv-tbody"></tbody></table></div>
        <div class="pager" id="obsinv-pager"></div>
      </div>
'@
        }
        'policy' {
@'
      <div class="page-header" id="policy-header"></div>

      <h2 class="section-title">Compliance</h2>
      <div class="stat-tiles" id="policy-cards"></div>

      <h2 class="section-title">Breakdown</h2>
      <div class="charts-row">
        <div class="card"><h3>Resource Compliance</h3><div id="policy-chart-compliance"></div></div>
        <div class="card"><h3>Assignments by Effect</h3><div id="policy-chart-effect"></div></div>
      </div>

      <h2 class="section-title">Assignments</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="policy-global-search" placeholder="Search assignments..."/></div>
          <div class="table-active-filters" id="policy-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="policy-table"><colgroup id="policy-colgroup"></colgroup><thead id="policy-thead"></thead><tbody id="policy-tbody"></tbody></table></div>
        <div class="pager" id="policy-pager"></div>
      </div>
'@
        }
        'policyexemptions' {
@'
      <div class="page-header" id="exempt-header"></div>

      <h2 class="section-title">Exemptions</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="exempt-global-search" placeholder="Search exemptions..."/></div>
          <div class="table-active-filters" id="exempt-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="exempt-table"><colgroup id="exempt-colgroup"></colgroup><thead id="exempt-thead"></thead><tbody id="exempt-tbody"></tbody></table></div>
        <div class="pager" id="exempt-pager"></div>
      </div>
'@
        }
        'policyremediation' {
@'
      <div class="page-header" id="rem-header"></div>

      <h2 class="section-title">Remediation</h2>
      <div class="stat-tiles" id="rem-cards"></div>

      <h2 class="section-title">Policies to Remediate</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="rem-global-search" placeholder="Search policies..."/></div>
          <div class="table-active-filters" id="rem-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="rem-table"><colgroup id="rem-colgroup"></colgroup><thead id="rem-thead"></thead><tbody id="rem-tbody"></tbody></table></div>
        <div class="pager" id="rem-pager"></div>
      </div>

      <h2 class="section-title">Recent Remediation Tasks</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="remtask-global-search" placeholder="Search tasks..."/></div>
          <div class="table-active-filters" id="remtask-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="remtask-table"><colgroup id="remtask-colgroup"></colgroup><thead id="remtask-thead"></thead><tbody id="remtask-tbody"></tbody></table></div>
        <div class="pager" id="remtask-pager"></div>
      </div>
'@
        }
        'securityoverview' {
@'
      <div class="page-header" id="def-header"></div>

      <h2 class="section-title">Security Posture (Defender for Cloud)</h2>
      <div class="stat-tiles" id="def-cards"></div>

      <h2 class="section-title">Defender Plans by Subscription</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="def-global-search" placeholder="Search subscriptions..."/></div>
          <div class="table-active-filters" id="def-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="def-table"><colgroup id="def-colgroup"></colgroup><thead id="def-thead"></thead><tbody id="def-tbody"></tbody></table></div>
        <div class="pager" id="def-pager"></div>
      </div>
'@
        }
        'securityrecommendations' {
@'
      <div class="page-header" id="secrec-header"></div>

      <h2 class="section-title">Recommendations by Risk Level</h2>
      <div class="stat-tiles" id="secrec-cards"></div>

      <h2 class="section-title">Recommendations</h2>
      <div class="card">
        <div class="table-toolbar">
          <div class="table-search"><span class="table-search-icon"><svg class="icon" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true"><path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/></svg></span><input type="text" id="secrec-global-search" placeholder="Search recommendations..."/></div>
          <div class="table-active-filters" id="secrec-active-filters"></div>
        </div>
        <div class="table-scroll"><table class="aer-table" id="secrec-table"><colgroup id="secrec-colgroup"></colgroup><thead id="secrec-thead"></thead><tbody id="secrec-tbody"></tbody></table></div>
        <div class="pager" id="secrec-pager"></div>
      </div>
'@
        }
    }
}

function Get-AerPageDocument {
    param([string] $Page, $Meta)

    $info    = $script:AerPages[$Page]
    $sidebar = Get-AerSidebarHtml -Active $Page
    $content = Get-AerPageContent -Page $Page
    $favicon = 'data:image/svg+xml;base64,' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($script:AerSvgLogo))
    $encode = { param($value) ConvertTo-AerHtmlText $value }
    $header = ''
    if ($Page -eq 'overview') {
        $exportFiles = $null
        $exportProp = $Meta.PSObject.Properties['ExportFiles']
        if ($exportProp) { $exportFiles = $exportProp.Value }
        $xlsxHref = if ($exportFiles -and $exportFiles.PSObject.Properties['Xlsx']) { $exportFiles.Xlsx } else { $null }
        $pdfHref  = if ($exportFiles -and $exportFiles.PSObject.Properties['Pdf']) { $exportFiles.Pdf } else { $null }
        $xlsxButton = if ($xlsxHref) { "<a class=`"btn`" href=`"$xlsxHref`" download title=`"Download Excel workbook`">$(Get-AerIcon download 15)<span>Excel</span></a>" } else { '' }
        $pdfButton  = if ($pdfHref)  { "<a class=`"btn`" href=`"$pdfHref`" download title=`"Download PDF report`">$(Get-AerIcon download 15)<span>PDF</span></a>" } else { '' }
        $header = @"
      <div class="page-header">
        <div><h1 class="page-header-title">Overview</h1>
        <div class="page-header-sub">$(Get-AerText 'Azure resources, findings and recommendations of') $(& $encode $Meta.TenantDomain)</div></div>
        <div class="page-header-actions">$xlsxButton$pdfButton</div>
      </div>
"@
    }

    @"
<!DOCTYPE html>
<html lang="$(if ($Meta.Language -eq 'pt-BR') { 'pt-BR' } else { 'en-US' })">
<head>
  <meta charset="utf-8"/>
  <meta name="viewport" content="width=device-width, initial-scale=1"/>
  <meta name="color-scheme" content="light dark"/>
  <script>$(Get-AerThemeJs)</script>
  <title>Azure Estate Report · $(& $encode (Get-AerText $info.Title))</title>
  <link rel="icon" type="image/svg+xml" href="$favicon"/>
  <link rel="stylesheet" href="assets/style.css"/>
</head>
<body data-page="$Page">

<a class="skip-link" href="#page-content">Skip to the content</a>

<header class="titlebar">
  <div class="titlebar-start">
    <button class="icon-btn" id="sidebar-toggle" type="button" title="Collapse menu" aria-label="Menu" aria-controls="sidebar">$(Get-AerIcon menu 18)</button>
    <a class="brand" href="index.html">
      $($script:AerSvgLogo)
      <span class="brand-name">Azure Estate Report</span>
    </a>
  </div>
  <div class="titlebar-search">
    <span class="titlebar-search-icon">$(Get-AerIcon search 14)</span>
    <input type="text" id="menu-search" placeholder="Search pages" autocomplete="off" role="combobox" aria-label="Search pages" aria-expanded="false" aria-controls="menu-results"/>
    <kbd>Ctrl K</kbd>
    <div class="menu-results" id="menu-results" role="listbox" aria-label="Pages"></div>
  </div>
  <div class="titlebar-end">
    <button class="icon-btn theme-btn" type="button" aria-label="Switch between the light and the dark theme" title="Light or dark theme"><span class="on-light">$(Get-AerIcon moon 18)</span><span class="on-dark">$(Get-AerIcon sun 18)</span></button>
  </div>
</header>

<div class="shell-body">
$sidebar
  <div class="nav-scrim" id="nav-scrim"></div>
  <main class="page-content" id="page-content" tabindex="-1">
    <div class="page">
$header
$content
    </div>
  </main>
</div>

<footer class="statusbar">
  <span class="status-item status-main" title="Tenant"><span>$(& $encode $Meta.TenantDomain)</span></span>
  <span class="status-item status-wide"><span>$(& $encode $Meta.Account)</span></span>
  <span class="status-item status-wide"><span>Read-only, no changes made to your environment</span></span>
  <span class="status-end">
    <span class="status-item"><span>$(Get-AerText 'Generated') $(& $encode $Meta.GeneratedAt)</span></span>
    <span class="status-item status-wide"><span>AER v$(& $encode $Meta.ModuleVersion)</span></span>
  </span>
</footer>

<script src="assets/data.js"></script>
<script src="assets/app.js"></script>
</body>
</html>
"@
}

function New-AerReportSite {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $ReportData,
        [Parameter(Mandatory)] [string] $OutputPath
    )

    $meta      = $ReportData.metadata
    Set-AerLanguage "$($meta.Language)"
    $assetsDir = Join-Path $OutputPath 'assets'
    $null = New-Item -ItemType Directory -Force -Path $OutputPath
    $null = New-Item -ItemType Directory -Force -Path $assetsDir

    # Offline executive exports (download buttons on the Overview page).
    $null = New-AerReportExports -ReportData $ReportData -OutputPath $OutputPath
    $meta = $ReportData.metadata

    # Shared assets
    Write-Progress -Activity 'Generating the report files' -Status 'Data of the pages' -PercentComplete 82
    Copy-Item -Path (Join-Path $PSScriptRoot 'Assets/fonts') -Destination $assetsDir -Recurse -Force
    Get-AerStyleCss | Out-File -FilePath (Join-Path $assetsDir 'style.css') -Encoding utf8 -Force
    Get-AerAppJs    | Out-File -FilePath (Join-Path $assetsDir 'app.js')    -Encoding utf8 -Force
    # The properties of every resource can be large, so they have a file of their own that a page loads only when it needs it.
    $data = $ReportData | Select-Object *
    $details = [ordered]@{ services = $null; topology = $null }
    foreach ($name in @($details.Keys)) {
        if (-not $data.PSObject.Properties[$name] -or -not $data.$name) { continue }
        $details[$name] = $data.$name
        $data.$name = if ($name -eq 'services') { [pscustomobject]@{ Total = $data.services.Total; Types = @($data.services.Services).Count; FailedChecks = @($data.services.FailedChecks) } } else { [pscustomobject]@{ Networks = @($data.topology.Networks).Count } }
    }
    "window.AerServices = $($details | ConvertTo-Json -Depth 20 -Compress);" | Out-File -FilePath (Join-Path $assetsDir 'services.js') -Encoding utf8 -Force
    $dataJson = $data | ConvertTo-Json -Depth 20 -Compress
    "window.AerData = $dataJson;" | Out-File -FilePath (Join-Path $assetsDir 'data.js') -Encoding utf8 -Force

    # One HTML file per menu item
    Write-Progress -Activity 'Generating the report files' -Status 'Pages' -PercentComplete 92
    foreach ($page in $script:AerPages.Keys) {
        $doc  = ConvertTo-AerLocalHtml (Get-AerPageDocument -Page $page -Meta $meta)
        $file = Join-Path $OutputPath $script:AerPages[$page].File
        $doc | Out-File -FilePath $file -Encoding utf8 -Force
    }

    Write-Progress -Activity 'Generating the report files' -Completed
    return (Join-Path $OutputPath 'index.html')
}
