# Runs in the head, before the first paint, so that a saved choice of theme does not flash.
function Get-AerThemeJs {
    return @'
(function () {
  var KEY = 'aer-theme', meta = document.querySelector('meta[name="color-scheme"]'), system = matchMedia('(prefers-color-scheme: dark)');
  function apply(choice) { meta.content = choice === 'light' || choice === 'dark' ? choice : 'light dark'; }
  try { apply(localStorage.getItem(KEY)); } catch (e) {}
  document.addEventListener('click', function (event) {
    if (!event.target.closest('.theme-btn')) return;
    var preferred = system.matches ? 'dark' : 'light', current = meta.content === 'light dark' ? preferred : meta.content;
    var next = current === 'dark' ? 'light' : 'dark', choice = next === preferred ? '' : next;
    apply(choice);
    try { localStorage.setItem(KEY, choice); } catch (e) {}
  });
})();
'@
}

function Get-AerAppJs {
    # The strings of the language of the report, when it is not English
    $strings = if ($script:AerStrings -and $script:AerStrings.Count) { 'window.AerStrings = ' + ($script:AerStrings | ConvertTo-Json -Compress) + ";`n" } else { '' }
    # The icons, for the panel with the details and for the diagrams
    $icons = [ordered]@{}
    foreach ($name in ($script:AerIcons.Keys | Sort-Object)) { $icons[$name] = $script:AerIcons[$name] }
    $strings += 'window.AerIcons = ' + ($icons | ConvertTo-Json -Compress -EscapeHandling Default) + ";`n"
    $script = @'
(function () {
  var d    = window.AerData || {};
  var inv  = d.inventory || {};
  var sec  = d.security  || {};
  var cost = d.cost      || {};
  var adv  = d.advisor   || {};
  var vm   = d.virtualMachines || {};
  var vmss = d.virtualMachineScaleSets || {};
  var db   = d.databases || {};
  var rel  = d.relationalDatabases || {};
  var meta = d.metadata  || {};
  var tenant = meta.TenantDomain || '';
  var portal = meta.PortalUrl || 'https://portal.azure.com';
  var ICONS = window.AerIcons || {};

  /* ── Language ─────────────────────────────────────────────────────── */
  /* Text for people goes inside T(), in English. Renderer/Assets/Strings.ps1 has the translations. */
  var LANG = meta.Language === 'pt-BR' ? 'pt-BR' : 'en-US', STRINGS = window.AerStrings || {};
  function T(text) { return Object.prototype.hasOwnProperty.call(STRINGS, text) ? STRINGS[text] : text; }

  /* ── Helpers ──────────────────────────────────────────────────────── */
  function el(tag, cls, html) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (html !== undefined) e.innerHTML = html;
    return e;
  }
  function fmt(n) { return Number(n || 0).toLocaleString(LANG); }
  /* The cost, in the currency of the report */
  function money(n, digits, currency) {
    var code = currency || (d.spend || {}).Currency || cost.Currency || 'USD';
    if (digits === undefined) digits = 2;
    try { return Number(n || 0).toLocaleString(LANG, { style: 'currency', currency: code, minimumFractionDigits: digits, maximumFractionDigits: digits }); }
    catch (e) { return code + ' ' + Number(n || 0).toFixed(digits); }
  }
  function pct(v, t) { return t > 0 ? Math.round(v / t * 100) : 0; }
  /* ConvertTo-Json unwraps single-element arrays to objects (and [] to null);
     normalise anything we treat as a list back into a real array. */
  function toArr(x) { return Array.isArray(x) ? x : (x == null ? [] : [x]); }
  function esc(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;').replace(/'/g, '&#39;');
  }
  /* The start of the scope of a policy, such as "Subscription: Contoso" */
  function scopeText(s) {
    return s ? String(s).replace(/^(Management Group|Resource Group|Subscription):/, function (all, kind) { return T(kind) + ':'; }) : '—';
  }
  function cssName(s) { return String(s == null ? '' : s).toLowerCase().replace(/[^a-z0-9-]/g, ''); }
  var COLORS = ['var(--c1)','var(--c2)','var(--c3)','var(--c4)','var(--c5)','var(--c6)','var(--c7)','var(--c8)'];

  /* Real color of a CSS variable in the current theme, for a picture that leaves the page */
  function cssColor(name) {
    var probe = el('span'); probe.style.color = 'var(' + name + ')';
    document.body.appendChild(probe);
    var color = getComputedStyle(probe).color;
    probe.remove();
    return color;
  }
  function fixColors(xml) { return xml.replace(/var\((--[\w-]+)\)/g, function (all, name) { return cssColor(name); }); }

  /* ── Sidebar: collapse, groups & menu search ──────────────────────── */
  var sidebarNav = document.getElementById('sidebar-nav');
  /* localStorage can throw on file:// (null origin) — never let it block the UI */
  function lsGet(k) { try { return localStorage.getItem(k); } catch (e) { return null; } }
  function lsSet(k, v) { try { localStorage.setItem(k, v); } catch (e) {} }

  /* The menu is a rail of icons on a wide screen, and a drawer on a narrow one. */
  var narrow = matchMedia('(max-width:900px)');
  var sbCollapsed = lsGet('aer-sidebar-collapsed') === '1';
  var sbToggle = document.getElementById('sidebar-toggle');
  function applySidebar() {
    document.body.classList.toggle('sidebar-collapsed', sbCollapsed && !narrow.matches);
    if (!narrow.matches) document.body.classList.remove('nav-open');
    var open = narrow.matches ? document.body.classList.contains('nav-open') : !sbCollapsed;
    if (sbToggle) { sbToggle.title = open ? T('Collapse menu') : T('Expand menu'); sbToggle.setAttribute('aria-expanded', String(open)); }
  }
  function closeNav() { document.body.classList.remove('nav-open'); applySidebar(); }
  applySidebar();
  narrow.addEventListener('change', applySidebar);
  if (sbToggle) sbToggle.addEventListener('click', function () {
    if (narrow.matches) document.body.classList.toggle('nav-open');
    else { sbCollapsed = !sbCollapsed; lsSet('aer-sidebar-collapsed', sbCollapsed ? '1' : '0'); }
    applySidebar();
  });
  var navScrim = document.getElementById('nav-scrim');
  if (navScrim) navScrim.addEventListener('click', closeNav);
  var activeItem = document.querySelector('.nav-item.active');
  if (activeItem && sidebarNav && activeItem.offsetTop + 40 > sidebarNav.clientHeight) sidebarNav.scrollTop = activeItem.offsetTop - sidebarNav.clientHeight / 2;

  /* collapsible parent groups, persisted per group */
  Array.prototype.slice.call(document.querySelectorAll('.sidebar-nav .nav-group')).forEach(function (g) {
    var key = 'aer-nav-' + g.getAttribute('data-group');
    if (lsGet(key) === '1') g.classList.add('collapsed');
    var sec = g.querySelector('.nav-section');
    if (sec) sec.addEventListener('click', function () {
      if (document.body.classList.contains('sidebar-collapsed')) return;
      g.classList.toggle('collapsed');
      lsSet(key, g.classList.contains('collapsed') ? '1' : '0');
    });
  });

  /* search of pages, in the title bar (Ctrl+K) */
  (function () {
    var input = document.getElementById('menu-search'), list = document.getElementById('menu-results');
    if (!input || !list) return;
    var items = Array.prototype.slice.call(document.querySelectorAll('.sidebar-nav .nav-item')).map(function (a) {
      return { href: a.getAttribute('href'), label: a.querySelector('.nav-label').textContent,
               group: a.closest('.nav-group').querySelector('.nav-section-label').textContent };
    });
    var shown = [], current = 0;
    function paint() {
      var words = input.value.toLowerCase().trim().split(/\s+/);
      shown = items.filter(function (i) { var text = (i.group + ' ' + i.label).toLowerCase(); return words.every(function (w) { return text.indexOf(w) !== -1; }); });
      if (current >= shown.length) current = 0;
      list.innerHTML = shown.length ? shown.map(function (i, n) {
        return '<a class="menu-result' + (n === current ? ' on' : '') + '" role="option" id="menu-result-' + n + '" aria-selected="' + (n === current) + '" href="' + esc(i.href) + '">' +
          '<span>' + esc(i.label) + '</span><span class="menu-result-group">' + esc(i.group) + '</span></a>';
      }).join('') : '<div class="filter-dd-empty">' + T('No page matches.') + '</div>';
      if (shown.length) input.setAttribute('aria-activedescendant', 'menu-result-' + current); else input.removeAttribute('aria-activedescendant');
      var on = list.querySelector('.on'); if (on) on.scrollIntoView({ block: 'nearest' });
    }
    function toggle(open) { list.classList.toggle('open', open); input.setAttribute('aria-expanded', String(open)); if (open) paint(); }
    input.addEventListener('focus', function () { current = 0; toggle(true); });
    input.addEventListener('input', function () { current = 0; toggle(true); });
    input.addEventListener('keydown', function (e) {
      if (e.key === 'Escape') { input.value = ''; toggle(false); input.blur(); }
      else if (e.key === 'Enter' && shown[current]) location.href = shown[current].href;
      else if ((e.key === 'ArrowDown' || e.key === 'ArrowUp') && shown.length) {
        e.preventDefault(); current = (current + (e.key === 'ArrowDown' ? 1 : -1) + shown.length) % shown.length; paint();
      }
    });
    document.addEventListener('click', function (e) { if (!e.target.closest('.titlebar-search')) toggle(false); });
    document.addEventListener('keydown', function (e) {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') { e.preventDefault(); input.focus(); input.select(); }
      if (e.key === 'Escape') { closeNav(); closeMenus(); }
    });
  })();
  /* The menus are fixed on the screen, so they close when the page under them moves. */
  function closeMenus() { document.querySelectorAll('.filter-dropdown.open').forEach(function (m) { m.classList.remove('open'); }); }
  var scroller = document.getElementById('page-content');
  if (scroller) scroller.addEventListener('scroll', closeMenus);

  /* ── Sidebar badges ───────────────────────────────────────────────── */
  function setBadge(page, count, cls) {
    var nb = document.querySelector('.nav-item[data-page="' + page + '"] .nav-badge');
    if (!nb) return;
    nb.className = 'nav-badge ' + (cls || '');
    nb.textContent = count > 999 ? '999+' : String(count);
    nb.style.display = count > 0 ? 'inline' : 'none';
  }
  setBadge('security', sec.TotalGaps || 0, 'bad');
  setBadge('cost', cost.TotalWastedResources || 0, 'warn');

  /* ── Errors of the collection ─────────────────────────────────────── */
  /* A section that failed has no data. Its zeros are not real, so the page says that it was not collected. */
  var errs = toArr(d.collectionErrors);
  function missing(section) { return d[section] == null; }
  var PAGE_SECTION = {
    inventory: 'inventory', cloudstructure: 'structure', advisor: 'advisor', virtualmachines: 'virtualMachines', vmscalesets: 'virtualMachineScaleSets',
    databases: 'databases', relational: 'relationalDatabases', nosql: 'dataServices', cache: 'dataServices', analytics: 'dataServices', tablestorage: 'dataServices',
    applications: 'applications', webapps: 'applicationServices', functions: 'applicationServices', containers: 'applicationServices', integration: 'applicationServices', aks: 'applicationServices',
    network: 'network', vnets: 'vnets', loadbalancers: 'loadBalancers', observability: 'observability', diagsettings: 'diagnosticSettings', amadcr: 'dataCollection', obsinventory: 'obsInventory',
    policy: 'policy', policyexemptions: 'policy', policyremediation: 'policy', securityoverview: 'defender', securityrecommendations: 'defender', security: 'security', cost: 'cost',
    spend: 'spend', score: 'score', tags: 'tagCompliance',
    services: 'services', topology: 'topology', servicehealth: 'serviceHealth', backup: 'backup', capacity: 'capacity'
  };
  var NOT_COLLECTED = '<div class="empty-state">' + T('Not collected. This section failed in this run.') + '</div>';
  function banner(html) {
    var page = document.querySelector('.page');
    var header = page && page.querySelector('.page-header');
    if (page) page.insertBefore(el('div', 'warn-banner', html), header ? header.nextSibling : page.firstChild);
  }
  var pageKey = document.body.getAttribute('data-page');
  function showCollectionState() {
    var section = PAGE_SECTION[pageKey];
    if (section && missing(section)) {
      Array.prototype.slice.call(document.querySelector('.page').children).forEach(function (n) { if (!n.classList.contains('page-header')) n.style.display = 'none'; });
      var chips = document.querySelector('.page-header-chips'); if (chips) chips.innerHTML = '';
      banner('<strong>' + T('This section was not collected.') + '</strong> ' + T('The query failed in this run, so there are no numbers to show.') + errorList(section));
      return;
    }
    var failed = toArr((d[section] || {}).FailedChecks);
    var unread = toArr((d.spend || {}).FailedSubscriptions);
    if (pageKey === 'spend' && unread.length)
      banner('<strong>' + T('The cost of some subscriptions is not here.') + '</strong> ' + T('The totals do not include them.') + '<ul>' + unread.map(function (f) { return '<li><strong>' + esc(f.SubscriptionName) + '</strong>: ' + esc(T(f.Message)) + '</li>'; }).join('') + '</ul>');
    if (pageKey === 'cost' && missing('spend'))
      banner('<strong>' + T('The cost was not read,') + '</strong> ' + T('so the findings have no amounts. The account needs the Cost Management Reader role.') + errorList('spend'));
    if (failed.length) banner('<strong>' + failed.length + (failed.length === 1 ? ' ' + T('check') : ' ' + T('checks')) + ' ' + T('did not run,') + '</strong> ' + T('so the totals are incomplete:') + ' ' + failed.map(function (f) { return esc(T(f)); }).join(', ') + '.');
    if (pageKey === 'obsfindings' && (missing('diagnosticSettings') || missing('dataCollection') || missing('obsInventory')))
      banner('<strong>' + T('Some data was not collected,') + '</strong> ' + T('so this list can be incomplete.') + errorList());
    if (pageKey === 'overview' && errs.length)
      banner('<strong>' + errs.length + (errs.length === 1 ? ' ' + T('section') : ' ' + T('sections')) + ' ' + T('could not be collected.') + '</strong> ' + T('The rest of the report is complete.') + errorList());
  }
  /* names of the collectors that differ from the names of the sections */
  var COLLECTOR = { virtualMachines: 'vm', virtualMachineScaleSets: 'vmss', databases: 'database', relationalDatabases: 'relational', applications: 'application', applicationServices: 'appservices',
    topology: 'services', serviceHealth: 'operations', backup: 'operations', capacity: 'operations' };
  function errorList(section) {
    var name = String(COLLECTOR[section] || section || '').toLowerCase();
    var list = section ? errs.filter(function (e) { return String(e.Collector).toLowerCase() === name; }) : errs;
    return list.length ? '<ul>' + list.map(function (e) { return '<li><strong>' + esc(e.Collector) + '</strong>: ' + esc(e.Message) + '</li>'; }).join('') + '</ul>' : '';
  }

  /* ════════════════════════════ OVERVIEW ════════════════════════════ */

  /* KPI cards */
  var kpiGrid = document.getElementById('kpi-grid');
  if (kpiGrid) {
    [
      { label:T('Management Groups'), value:fmt(inv.ManagementGroups), hint:T('in tenant hierarchy'),          },
      { label:T('Subscriptions'),     value:fmt(inv.Subscriptions),    hint:T('enabled · scanned'),            },
      { label:T('Resource Groups'),   value:fmt(inv.TotalResourceGroups), hint:T('across all subscriptions'),  },
      { label:T('Total Resources'),   value:fmt(inv.TotalResources),   hint:T('across all subscriptions'),     },
      { label:T('Well-Architected Score'), value:(d.score || {}).Overall == null ? '—' : fmt(d.score.Overall), hint:T('from 0 to 100'), own:true },
      { label:T('Cost in 30 days'),   value:missing('spend') ? '—' : money(d.spend.Total, 0), hint:missing('spend') ? T('not collected') : T('what Azure billed'), own:true },
      { label:T('Possible saving per month'), value:cost.MonthlySavings == null ? '—' : money(cost.MonthlySavings, 0), hint:cost.MonthlySavings == null ? T('not collected') : T('from the cost findings'), own:true },
      { label:T('Tag compliance'),    value:(d.tagCompliance || {}).Percent == null ? '—' : d.tagCompliance.Percent + '%', hint:(d.tagCompliance || {}).HasRules ? T('resources that follow the rules') : T('no rules defined'), own:true }
    ].forEach(function (k) {
      if (!k.own && missing('inventory')) { k.value = '—'; k.hint = T('not collected'); }
      kpiGrid.appendChild(el('div', 'kpi-card',
        '<div class="kpi-label">' + k.label + '</div>' +
        '<div class="kpi-value">' + k.value + '</div>' +
        '<div class="kpi-hint">' + k.hint + '</div>'
      ));
    });
  }

  /* Donut: resources by subscription (top N named + aggregated "Others") */
  var donutEl = document.getElementById('chart-by-sub');
  var bySubList = toArr(inv.BySubscription);
  if (donutEl && !bySubList.length) donutEl.innerHTML = missing('inventory') ? NOT_COLLECTED : '<div class="empty-state">' + T('No data available.') + '</div>';
  if (donutEl && bySubList.length) {
    var allSubs = bySubList.slice().sort(function (a, b) { return (b.Count || 0) - (a.Count || 0); });
    var subTotal = allSubs.reduce(function (acc, x) { return acc + (x.Count || 0); }, 0);
    var total = inv.TotalResources || subTotal || 1;
    var TOP = 8;
    var segs = allSubs.slice(0, TOP).map(function (s, i) {
      return { name: s.SubscriptionName || s.SubscriptionId || '—', count: s.Count || 0, color: COLORS[i % COLORS.length] };
    });
    var rest = allSubs.slice(TOP);
    if (rest.length) {
      var othersCount = rest.reduce(function (acc, x) { return acc + (x.Count || 0); }, 0);
      segs.push({
        name: T('Others (') + rest.length + ' ' + T('subscription') + (rest.length > 1 ? 's' : '') + ')',
        count: othersCount, color: 'var(--muted)'
      });
    }
    renderDonut('chart-by-sub', segs, total);
  }

  /* Bar charts */
  function renderBars(id, rows, labelKey, countKey) {
    var wrap = document.getElementById(id);
    if (!wrap) return;
    rows = toArr(rows);
    if (!rows.length) { wrap.innerHTML = '<div class="empty-state">' + T('No data available.') + '</div>'; return; }
    var max = Math.max.apply(null, rows.map(function (r) { return r[countKey] || 0; })) || 1;
    wrap.innerHTML = rows.slice(0, 7).map(function (r) {
      return '<div class="bar-item">' +
        '<span class="bar-label" title="' + esc(r[labelKey] || '—') + '">' + esc(r[labelKey] || '—') + '</span>' +
        '<div class="bar-track"><div class="bar-fill" style="width:' + ((r[countKey] || 0) / max * 100) + '%;background:var(--c1)"></div></div>' +
        '<span class="bar-count">' + fmt(r[countKey]) + '</span></div>';
    }).join('');
  }
  /* The same bars, for amounts of money and for percentages */
  function renderBarsAs(id, rows, labelKey, valueKey, text, color, max) {
    var wrap = document.getElementById(id);
    if (!wrap) return;
    rows = toArr(rows);
    if (!rows.length) { wrap.innerHTML = '<div class="empty-state">' + T('No data available.') + '</div>'; return; }
    var top = max || Math.max.apply(null, rows.map(function (r) { return r[valueKey] || 0; })) || 1;
    wrap.innerHTML = rows.slice(0, 8).map(function (r) {
      var v = Math.max(0, r[valueKey] || 0);
      return '<div class="bar-item">' +
        '<span class="bar-label" title="' + esc(r[labelKey]) + '">' + esc(r[labelKey]) + '</span>' +
        '<div class="bar-track"><div class="bar-fill" style="width:' + Math.min(100, v / top * 100) + '%;background:' + (color ? color(v) : 'var(--c1)') + '"></div></div>' +
        '<span class="bar-count' + (max ? '' : ' wide') + '">' + text(r[valueKey]) + '</span></div>';
    }).join('');
  }
  function levelColor(v) { return v >= 80 ? 'var(--good)' : (v >= 60 ? 'var(--warn)' : 'var(--bad)'); }
  function renderDonut(elId, segs, total, centerText) {
    var elx = document.getElementById(elId);
    if (!elx) return;
    segs = toArr(segs).filter(function (s) { return (s.count || 0) > 0; });
    if (!segs.length) { elx.innerHTML = '<div class="empty-state">' + T('No data available.') + '</div>'; return; }
    total = total || segs.reduce(function (a, s) { return a + (s.count || 0); }, 0) || 1;
    var offset = 25;
    var circles = segs.map(function (s, i) {
      var p = Math.min(100, s.count / total * 100); var o = offset; offset -= p;   /* not rounded: small slices would vanish */
      var color = s.color || COLORS[i % COLORS.length];
      return '<circle cx="18" cy="18" r="15.9" pathLength="100" fill="none" stroke="' + color +
        '" stroke-width="4" stroke-dasharray="' + p + ' ' + (100 - p) + '" stroke-dashoffset="' + o + '"/>';
    });
    var legend = segs.map(function (s, i) {
      var color = s.color || COLORS[i % COLORS.length];
      return '<div class="legend-item"><span class="legend-dot" style="background:' + color + '"></span>' +
        '<span class="legend-label" title="' + esc(s.name) + '">' + esc(s.name) + '</span>' +
        '<span class="legend-val">' + fmt(s.count) + '</span></div>';
    }).join('');
    elx.innerHTML = '<div class="donut-wrap"><svg class="donut" viewBox="0 0 36 36" aria-hidden="true">' +
      '<circle cx="18" cy="18" r="15.9" fill="none" stroke="var(--bg2)" stroke-width="4"/>' + circles.join('') +
      '<text x="18" y="20" text-anchor="middle" fill="var(--text)" font-size="5" font-weight="600">' + (centerText || fmt(total)) + '</text>' +
      '</svg><div style="flex:1;min-width:0">' + legend + '</div></div>';
  }
  renderBars('chart-by-type',   toArr(inv.ByType),   'Type',   'Count');
  renderBars('chart-by-region', toArr(inv.ByRegion), 'Region', 'Count');
  if (missing('inventory')) ['chart-by-type', 'chart-by-region'].forEach(function (id) { var c = document.getElementById(id); if (c) c.innerHTML = NOT_COLLECTED; });

  /* Advisor (shared renderer for overview + advisor page) */
  function renderAdvisor(gridId, badgeId) {
    var grid = document.getElementById(gridId);
    var badge = document.getElementById(badgeId);
    if (badge) badge.textContent = fmt(adv.HighImpactCount || 0) + ' ' + T('High Impact');
    if (!grid) return;
    if (missing('advisor')) { grid.innerHTML = NOT_COLLECTED; if (badge) badge.style.display = 'none'; return; }
    var labels = { OperationalExcellence: T('Operational Excellence') };
    grid.innerHTML = '';
    var cats = toArr(adv.ByCategory).filter(function (cat) { return (cat.Count || 0) > 0; });
    if (!cats.length) { grid.innerHTML = '<div class="empty-state">' + T('✓ No recommendations.') + '</div>'; return; }
    cats.forEach(function (cat) {
      grid.appendChild(el('div', 'advisor-cat',
        '<div><div class="advisor-cat-count">' + fmt(cat.Count) + '</div>' +
        '<div class="advisor-cat-label">' + esc(labels[cat.Category] || T(cat.Category)) + '</div>' +
        '<div class="advisor-cat-sub">' + T('recommendations') + '</div></div>'
      ));
    });
  }
  renderAdvisor('advisor-grid', 'advisor-high-badge');
  renderAdvisor('advisor-grid-pg', 'advisor-high-badge-pg');

  /* Overview issue lists (full, as original index.html) */
  function issueHtml(item, kind) {
    if (kind === 'security') {
      return '<span class="badge ' + cssName(item.Severity) + '">' + esc(T(item.Severity)) + '</span>' +
        '<div class="issue-text"><div class="issue-title">' + esc(T(item.Title)) + '</div>' +
        '<div class="issue-sub">' + esc(item.ResourceType) + '</div></div>' +
        '<span class="issue-count">' + fmt(item.Count) + '</span>';
    }
    return '<span class="badge waste">' + T('waste') + '</span>' +
      '<div class="issue-text"><div class="issue-title">' + esc(T(item.Title)) + '</div>' +
      '<div class="issue-sub">' + esc(T(item.Note)) + '</div></div>' +
      (item.MonthlySavings ? '<span class="issue-saving">' + money(item.MonthlySavings, 0) + ' ' + T('per month') + '</span>' : '') +
      '<span class="issue-count">' + fmt(item.Count) + '</span>';
  }
  function renderListFull(containerId, items, kind) {
    var c = document.getElementById(containerId);
    if (!c) return;
    if (missing(kind)) { c.innerHTML = NOT_COLLECTED; return; }
    var rows = (items || []).filter(function (it) { return (it.Count || 0) > 0; });
    if (!rows.length) { c.innerHTML = '<div class="empty-state">' + T('✓ No affected resources found.') + '</div>'; return; }
    c.innerHTML = rows.map(function (it) { return '<div class="issue-item">' + issueHtml(it, kind) + '</div>'; }).join('');
  }
  renderListFull('security-list-ov', toArr(sec.Items), 'security');
  renderListFull('cost-list-ov', toArr(cost.Items), 'cost');

  /* ════════════════════════════ HEADERS ═════════════════════════════ */
  function setHeader(id, title, subtitle, chipsHtml) {
    var h = document.getElementById(id);
    if (!h) return;
    h.innerHTML =
      '<div><h1 class="page-header-title">' + title + '</h1>' +
      '<div class="page-header-sub">' + subtitle + '</div></div>' +
      '<div class="page-header-chips">' + (chipsHtml || '') + '</div>';
  }
  setHeader('inv-header', T('Resource Inventory'),
    T('Complete list of resources across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(inv.TotalResources) + ' ' + T('resources') + '</span>' +
    '<span class="chip">' + fmt(inv.TotalResourceGroups) + ' ' + T('resource groups') + '</span>');
  setHeader('sec-header', T('General Findings'),
    T('Security, governance and configuration gaps detected across your environment'),
    '<span class="chip bad">' + fmt(sec.TotalGaps) + ' ' + T('findings') + '</span>');
  setHeader('cost-header', T('Cost Optimization'),
    T('Orphaned or idle resources that may be incurring unnecessary costs'),
    '<span class="chip warn">' + fmt(cost.TotalWastedResources) + ' ' + T('resources to review') + '</span>' +
    (cost.MonthlySavings ? '<span class="chip good">' + money(cost.MonthlySavings) + ' ' + T('per month') + '</span>' : ''));
  setHeader('adv-header', T('Azure Advisor'),
    T('Microsoft recommendations for reliability, security, cost and performance'),
    '<span class="chip blue">' + fmt(adv.TotalRecommendations) + ' ' + T('total') + '</span>');
  var struct = d.structure || {};
  var mgRows = toArr(struct.ManagementGroups);
  var subRows = toArr(struct.Subscriptions);
  setHeader('cs-header', T('Cloud Structure'),
    T('Management group hierarchy and subscription placement across the tenant'),
    '<span class="chip blue">' + fmt(mgRows.length) + ' ' + T('management groups') + '</span>' +
    '<span class="chip">' + fmt(subRows.length) + ' ' + T('subscriptions') + '</span>');

  setHeader('vm-header', T('Virtual Machines'),
    T('Compute inventory across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(vm.TotalVMs || 0) + ' ' + T('VMs') + '</span>');

  /* Virtual Machines — summary tiles */
  var vmTiles = document.getElementById('vm-tiles');
  if (vmTiles) {
    [
      { label: T('Total VMs'),    value: fmt(vm.TotalVMs || 0) },
      { label: T('Linux VMs'),    value: fmt(vm.LinuxVMs || 0) },
      { label: T('Windows VMs'),  value: fmt(vm.WindowsVMs || 0) },
      { label: T('Total vCores'), value: fmt(vm.TotalvCores || 0) },
      { label: T('Total Memory'), value: fmt(vm.TotalMemoryGB || 0), unit: 'GB' },
      { label: T('Total Disk'),   value: fmt(vm.TotalDiskGB || 0), unit: 'GB' }
    ].forEach(function (t) {
      vmTiles.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + (t.unit ? '<span class="stat-tile-unit">' + t.unit + '</span>' : '') + '</div>'));
    });
  }

  /* ════════════ FINDINGS TABLES (Security / Cost / Observability) ════════ */
  /* The commands that fix a finding. Core/Remediation.ps1 has the templates and the same rules for the values. */
  var FIXES = {};
  toArr(d.remediation).forEach(function (f) { FIXES[f.Title] = f; });
  var RISKS = {
    Deletes:      { cls: 'bad',  label: T('Deletes resources') },
    Irreversible: { cls: 'bad',  label: T('Cannot be undone') },
    Review:       { cls: 'warn', label: T('Can stop access or add cost') },
    Low:          { cls: 'good', label: T('Low risk') }
  };
  function shellValue(v) {
    v = String(v == null ? '' : v);
    return /^[\p{L}\p{N} _./()@:+,=#-]+$/u.test(v) && v.trim() && v[0] !== '-' ? "'" + v + "'" : null;
  }
  function fixCommands(fix, x) {
    var template = fix.CommandArc && /\/Microsoft\.HybridCompute\//i.test(x.Id || '') ? fix.CommandArc : fix.Command;
    var details = template.indexOf('{detail}') === -1 ? [''] : toArr(x.Details).filter(Boolean);
    var sub = /\/subscriptions\/([^/]+)/i.exec(x.Id || '');
    return details.map(function (detail) {
      var values = { id: x.Id, name: x.Name, group: x.ResourceGroup, detail: detail, subscription: sub ? sub[1] : '' }, safe = true;
      var text = template.replace(/\{(id|name|group|detail|subscription)\}/g, function (all, key) { var v = shellValue(values[key]); if (!v) safe = false; return v; });
      if (safe && text.indexOf('{tags}') !== -1) {
        var tags = toArr(x.MissingTags).concat(toArr(x.InvalidTags).map(function (i) { return i.TagName; })).map(shellValue);
        if (!tags.length || tags.indexOf(null) !== -1) safe = false;
        text = text.replace('{tags}', function () { return tags.map(function (n) { return n + '=<value>'; }).join(' '); });
      }
      return safe ? text : '';
    }).filter(Boolean);
  }
  function fixHtml(title, commands) {
    var fix = FIXES[title];
    if (!fix || !commands.length) return '';
    var risk = RISKS[fix.Risk] || RISKS.Review, text = commands.join('\n');
    return '<div class="res-detail-section"><div class="res-detail-label">' + T('How to fix it, with the Azure CLI') + '</div>' +
      '<div class="fix-note"><span class="chip ' + risk.cls + '">' + esc(risk.label) + '</span><span>' + esc(T(fix.Note)) + ' <a href="' + esc(fix.HelpUrl) + '" target="_blank" rel="noopener">' + T('Documentation') + '</a></span></div>' +
      '<div class="fix-code"><button class="copy-btn" data-copy="' + esc(text) + '">' + T('Copy') + '</button><pre>' + esc(text) + '</pre></div>' +
      '<div class="cell-muted fix-hint">' + T('This report runs nothing. Review each command before you run it.') + '</div></div>';
  }
  function findingFix(row) {
    var fix = FIXES[row.title], commands = [];
    if (fix) toArr(row.resources).forEach(function (x) { commands = commands.concat(fixCommands(fix, x)); });
    return fixHtml(row.title, commands);
  }
  function findingResourcesDetail(row) {
    var res = toArr(row.resources);
    if (!res.length) return '<div class="res-detail"><span class="tags-empty">' + T('No affected resources captured.') + '</span></div>';
    var priced = res.some(function (x) { return x.MonthlyCost != null; });
    var body = res.map(function (x) {
      return '<tr><td>' + esc(x.Name || '—') + '</td><td>' + monoCell(x.Type || '—') + '</td><td>' + esc(x.ResourceGroup || '—') + '</td><td>' + esc(x.SubscriptionName || '—') + '</td>' +
        (priced ? '<td>' + (x.MonthlyCost == null ? '—' : money(x.MonthlyCost)) + '</td>' : '') + '<td>' + portalLink(x.Id) + '</td></tr>';
    }).join('');
    var more = (row.count > res.length) ? '<div class="cell-muted" style="margin-top:6px">' + T('Showing first') + ' ' + res.length + ' ' + T('of') + ' ' + fmt(row.count) + '.</div>' : '';
    return '<div class="res-detail"><div class="res-detail-section">' +
      '<div class="res-detail-label">' + T('Affected resources (') + fmt(row.count) + ')</div>' +
      '<div class="table-scroll"><table class="aer-table simple"><thead><tr><th>' + T('Resource') + '</th><th>' + T('Type') + '</th><th>' + T('Resource group') + '</th><th>' + T('Subscription') + '</th>' + (priced ? '<th>' + T('Cost per month') + '</th>' : '') + '<th></th></tr></thead><tbody>' +
      body + '</tbody></table></div>' + more + '</div>' + findingFix(row) + '</div>';
  }
  function sevBadge(s) { return '<span class="badge ' + cssName(s || 'info') + '">' + esc(T(s || '—')) + '</span>'; }

  initDataTable({
    ids: { thead:'secf-thead', tbody:'secf-tbody', colgroup:'secf-colgroup', pager:'secf-pager', tags:'secf-active-filters', search:'secf-global-search' },
    pageSize: 15, emptyText: T('✓ No security findings.'),
    data: toArr(sec.Items).filter(function (it) { return (it.Count || 0) > 0; }).map(function (r) {
      return { severity: r.Severity || 'Info', title: r.Title || '—', restype: r.ResourceType || '—', count: (r.Count || 0), resources: toArr(r.Resources) };
    }),
    columns: [
      { key:'severity', label:T('Severity'),           width:110, tr:true, render:function (r) { return sevBadge(r.severity); } },
      { key:'title',    label:T('Finding'),            width:360, tr:true },
      { key:'restype',  label:T('Affected Type'),      width:240, render:function (r) { return monoCell(r.restype); } },
      { key:'count',    label:T('Affected Resources'), width:160, render:function (r) { return fmt(r.count); } }
    ],
    detail: findingResourcesDetail
  });

  initDataTable({
    ids: { thead:'costf-thead', tbody:'costf-tbody', colgroup:'costf-colgroup', pager:'costf-pager', tags:'costf-active-filters', search:'costf-global-search' },
    pageSize: 15, emptyText: T('✓ No cost findings.'),
    data: toArr(cost.Items).filter(function (it) { return (it.Count || 0) > 0; }).map(function (r) {
      return { title: r.Title || '—', restype: r.ResourceType || '—', note: r.Note || '', count: (r.Count || 0), saving: r.MonthlySavings, partial: r.SavingsPartial, resources: toArr(r.Resources) };
    }),
    columns: [
      { key:'title',   label:T('Finding'),            width:280, tr:true },
      { key:'restype', label:T('Affected Type'),      width:230, render:function (r) { return monoCell(r.restype); } },
      { key:'note',    label:T('Reason'),             width:280, tr:true },
      { key:'count',   label:T('Affected Resources'), width:160, render:function (r) { return fmt(r.count); } },
      { key:'saving',  label:T('Saving per Month'),   width:160, noFilter:true, render:function (r) { return r.saving == null ? '<span class="cell-muted">—</span>' : (r.partial ? T('at least') + ' ' : '') + money(r.saving); } }
    ],
    detail: findingResourcesDetail
  });

  /* ════════════════════ WELL-ARCHITECTED SCORE ══════════════════════ */
  (function () {
    var score = d.score || {}, history = toArr(score.History), LABELS = { OperationalExcellence: T('Operational Excellence') };
    function pillarName(p) { return LABELS[p] || T(p); }
    function changeHtml(n) {
      if (n == null) return '';
      if (!n) return '<span class="chip">' + T('No change') + '</span>';
      return '<span class="chip ' + (n > 0 ? 'good' : 'bad') + '">' + (n > 0 ? '+' : '−') + Math.abs(n) + '</span>';
    }
    setHeader('score-header', T('Well-Architected Score'), T('How the estate is in each pillar of the Azure Well-Architected Framework'),
      score.Overall == null ? '' : '<span class="chip blue">' + fmt(score.Overall) + ' ' + T('of 100') + '</span>' + changeHtml(score.Change));
    var grid = document.getElementById('score-pillars');
    if (!grid) return;
    function day(p) { return String(p.GeneratedAt || '').slice(0, 10); }
    /* small line with no axis: the number beside it gives the value */
    function spark(key) {
      var pts = history.filter(function (p) { return p[key] != null; });
      if (pts.length < 2) return '';
      var low = Math.min.apply(null, pts.map(function (p) { return p[key]; })), span = Math.max(20, Math.max.apply(null, pts.map(function (p) { return p[key]; })) - low);
      return '<svg class="spark" viewBox="0 0 100 28" preserveAspectRatio="none" aria-hidden="true"><polyline fill="none" stroke="var(--c1)" stroke-width="2" vector-effect="non-scaling-stroke" points="' +
        pts.map(function (p, i) { return (i / (pts.length - 1) * 100).toFixed(1) + ',' + (26 - (p[key] - low) / span * 24).toFixed(1); }).join(' ') + '"/></svg>';
    }
    grid.innerHTML = toArr(score.Pillars).map(function (p) {
      var none = p.Score == null;
      return '<div class="card pillar"><div class="pillar-name">' + esc(pillarName(p.Pillar)) + '</div>' +
        '<div class="pillar-value">' + (none ? '—' : fmt(p.Score)) + changeHtml(p.Change) + '</div>' +
        (none ? '<div class="cell-muted">' + T('Not evaluated') + '</div>'
              : '<div class="bar-track"><div class="bar-fill" style="width:' + p.Score + '%;background:' + levelColor(p.Score) + '"></div></div>' + spark(p.Pillar)) + '</div>';
    }).join('');

    var points = history.filter(function (p) { return p.Overall != null; }), chart = document.getElementById('score-history');
    if (points.length < 2) {
      chart.innerHTML = '<div class="empty-state">' + T('There is only one report so far. Run') + ' <code>' + 'Invoke-AerReport -CompareWith &lt;folder of an earlier report&gt;' + '</code> ' + T('each time to see the evolution here.') + '</div>';
    } else {
      var W = 1080, H = 210, L = 34, R = 34, U = 22, B = 26;
      var x = function (i) { return L + i / (points.length - 1) * (W - L - R); }, y = function (v) { return U + (100 - v) / 100 * (H - U - B); };
      var each = Math.ceil(points.length / 8);
      chart.innerHTML = '<div class="table-scroll"><svg class="line-chart" viewBox="0 0 ' + W + ' ' + H + '" role="img" aria-label="' + T('Overall score in each report') + '">' +
        [0, 50, 100].map(function (v) { return '<line x1="' + L + '" x2="' + (W - R) + '" y1="' + y(v) + '" y2="' + y(v) + '" stroke="var(--ln)"/><text x="' + (L - 8) + '" y="' + (y(v) + 4) + '" text-anchor="end">' + v + '</text>'; }).join('') +
        '<polyline fill="none" stroke="var(--c1)" stroke-width="2" points="' + points.map(function (p, i) { return x(i) + ',' + y(p.Overall); }).join(' ') + '"/>' +
        points.map(function (p, i) {
          var shown = (points.length - 1 - i) % each === 0;
          return '<circle cx="' + x(i) + '" cy="' + y(p.Overall) + '" r="4" fill="var(--c1)" stroke="var(--s1)" stroke-width="2"><title>' + esc(day(p)) + ': ' + p.Overall + '</title></circle>' +
            (shown ? '<text class="strong" x="' + x(i) + '" y="' + (y(p.Overall) - 10) + '" text-anchor="middle">' + p.Overall + '</text><text x="' + x(i) + '" y="' + (H - 6) + '" text-anchor="middle">' + esc(day(p)) + '</text>' : '');
        }).join('') + '</svg></div>';
    }

    var order = toArr(score.Pillars).map(function (p) { return p.Pillar; });
    var signals = toArr(score.Signals).slice().sort(function (a, b) { return order.indexOf(a.Pillar) - order.indexOf(b.Pillar); });
    document.getElementById('score-signals').innerHTML = signals.map(function (s) {
      var isMoney = s.Label === 'Cost without waste';
      var measured = s.Whole == null ? T('Given by Azure') : (isMoney ? money(s.Part, 0) : fmt(s.Part)) + ' ' + T('of') + ' ' + (isMoney ? money(s.Whole, 0) : fmt(s.Whole));
      return '<tr><td>' + esc(pillarName(s.Pillar)) + '</td><td>' + esc(T(s.Label)) + '</td><td>' + measured + '</td><td>' + fmt(s.Value) + '</td></tr>';
    }).join('') || '<tr><td colspan="4"><div class="empty-state">' + T('No signal could be read.') + '</div></td></tr>';
  })();

  /* ════════════════════════ COST BY SUBSCRIPTION ════════════════════ */
  (function () {
    var spend = d.spend || {}, tiles = document.getElementById('spend-tiles');
    setHeader('spend-header', T('Cost by Subscription'),
      spend.PeriodStart ? T('What Azure billed from') + ' ' + esc(spend.PeriodStart) + ' ' + T('to') + ' ' + esc(spend.PeriodEnd) : T('What Azure billed in the last 30 days'),
      '<span class="chip blue">' + money(spend.Total) + '</span>' + (spend.Converted ? '<span class="chip">' + T('Converted by Azure to US dollars') + '</span>' : ''));
    if (!tiles) return;
    var subs = toArr(spend.Subscriptions);
    [
      { label: T('Cost in 30 days'), value: money(spend.Total, 0), sub: fmt(subs.length) + ' ' + T('subscriptions') },
      { label: T('Daily average'), value: money((spend.Total || 0) / 30, 0), sub: T('in the period') },
      { label: T('Possible saving per month'), value: cost.MonthlySavings == null ? '—' : (cost.SavingsPartial ? T('at least') + ' ' : '') + money(cost.MonthlySavings, 0), sub: T('from the cost findings') },
      { label: T('Resources with cost'), value: fmt(spend.ResourceCount), sub: T('in the period') }
    ].forEach(function (t) {
      tiles.appendChild(el('div', 'stat-tile', '<div class="stat-tile-label">' + t.label + '</div><div class="stat-tile-value">' + t.value + '</div><div class="stat-tile-sub">' + t.sub + '</div>'));
    });
    var whole = function (v) { return money(v, 0); };
    renderBarsAs('spend-chart-sub', subs, 'SubscriptionName', 'Cost', whole);
    renderBarsAs('spend-chart-service', toArr(spend.Services), 'Service', 'Cost', whole);
    initSimpleTable({
      tbodyId: 'spendsub-tbody', pagerId: 'spendsub-pager', colspan: 3, emptyText: T('No cost in the period.'), rows: subs,
      renderCells: function (r) { return [esc(r.SubscriptionName), money(r.Cost), fmt(r.Percent) + '%']; }
    });
    initDataTable({
      ids: { thead:'spend-thead', tbody:'spend-tbody', colgroup:'spend-colgroup', pager:'spend-pager', tags:'spend-active-filters', search:'spend-global-search' },
      pageSize: 15, emptyText: T('No cost in the period.'),
      data: toArr(spend.Resources).map(function (r) {
        return { name: r.Name, type: r.Type, service: r.Service, rg: r.ResourceGroup, sub: r.SubscriptionName, cost: r.Cost, id: r.Id };
      }),
      columns: [
        { key:'name',    label:T('Name'),            width:220 },
        { key:'service', label:T('Service'),         width:190 },
        { key:'cost',    label:T('Cost in 30 days'), width:150, noFilter:true, render:function (r) { return money(r.cost); } },
        { key:'type',    label:T('Type'),            width:240, render:function (r) { return monoCell(r.type); } },
        { key:'rg',      label:T('Resource group'),  width:160 },
        { key:'sub',     label:T('Subscription'),    width:180 },
        { key:'portal',  label:'', width:100, noFilter:true, render:function (r) { return portalLink(r.id); } }
      ]
    });
  })();

  /* ═════════════════════════ TAG COMPLIANCE ═════════════════════════ */
  (function () {
    var tags = d.tagCompliance || {}, tiles = document.getElementById('tags-tiles'), FIX = 'Resources that do not follow the tag rules';
    setHeader('tags-header', T('Tag Compliance'), tags.HasRules ? T('Resources checked against the tag rules that you defined') : T('Tags in use across the scanned subscriptions'),
      tags.HasRules ? '<span class="chip ' + (tags.Percent >= 80 ? 'good' : 'warn') + '">' + fmt(tags.Percent) + T('% compliant') + '</span>' : '<span class="chip">' + T('No rules defined') + '</span>');
    if (!tiles) return;
    [
      { label: T('Resources checked'), value: fmt(tags.Evaluated), sub: tags.Excluded ? fmt(tags.Excluded) + ' ' + T('left out by the rules') : T('all resources') },
      { label: T('Resources with tags'), value: (tags.TaggedPercent == null ? '—' : tags.TaggedPercent + '%'), sub: fmt(tags.Tagged) + ' ' + T('resources') }
    ].concat(tags.HasRules ? [
      { label: T('Follow all the rules'), value: (tags.Percent == null ? '—' : tags.Percent + '%'), sub: fmt(tags.Compliant) + ' ' + T('resources') },
      { label: T('Do not follow the rules'), value: fmt(tags.NonCompliant), sub: T('missing tag or value not accepted') }
    ] : []).forEach(function (t) {
      tiles.appendChild(el('div', 'stat-tile', '<div class="stat-tile-label">' + t.label + '</div><div class="stat-tile-value">' + t.value + '</div><div class="stat-tile-sub">' + t.sub + '</div>'));
    });
    var percent = function (v) { return (v == null ? 0 : v) + '%'; };
    renderBarsAs('tags-chart-sub', tags.BySubscription, 'SubscriptionName', 'Percent', percent, levelColor, 100);
    renderBarsAs('tags-chart-top', tags.TopTags, 'TagName', 'Percent', percent, null, 100);
    if (!tags.HasRules) {
      document.getElementById('tags-body').style.display = 'none';
      document.getElementById('tags-help').innerHTML = '<div class="card tags-help"><h3>' + T('Define your rules') + '</h3>' +
        '<p class="card-text">' + T('Write the tags that every resource must have in a file, and give its path with') + ' <code>' + 'Invoke-AerReport -TagRules .\\tag-rules.json' + '</code>' + T('. A rule can have only the name of the tag, the accepted values, or a pattern.') + '</p>' +
        '<div class="fix-code"><pre>' + esc('{\n  "required": [\n    { "name": "owner" },\n    { "name": "environment", "allowed": ["prod", "test", "dev"] },\n    { "name": "costCenter", "pattern": "^cc-[0-9]{4}$" }\n  ],\n  "excludeTypes": ["microsoft.insights/*"]\n}') + '</pre></div></div>';
      return;
    }
    document.getElementById('tags-rules').innerHTML = toArr(tags.Rules).map(function (r) {
      var values = toArr(r.Allowed), accepted = values.length ? values.map(function (v) { return '<span class="pill">' + esc(v) + '</span>'; }).join(' ') : (r.Pattern ? monoCell(r.Pattern) : T('Any value'));
      return '<tr><td>' + monoCell(r.TagName) + '</td><td><div class="pill-row">' + accepted + '</div></td><td>' + fmt(r.Compliant) + '</td><td>' + fmt(r.Missing) + '</td><td>' + fmt(r.Invalid) + '</td><td>' + (r.Percent == null ? '—' : r.Percent + '%') + '</td></tr>';
    }).join('');
    initDataTable({
      ids: { thead:'tags-thead', tbody:'tags-tbody', colgroup:'tags-colgroup', pager:'tags-pager', tags:'tags-active-filters', search:'tags-global-search' },
      pageSize: 15, emptyText: T('✓ Every resource follows the rules.'),
      data: toArr(tags.Resources).map(function (r) {
        return {
          name: r.Name, type: r.Type, rg: r.ResourceGroup, sub: r.SubscriptionName, id: r.Id,
          missing: toArr(r.MissingTags).join(', '), invalid: toArr(r.InvalidTags).map(function (i) { return i.TagName + ' = ' + i.TagValue; }).join(', '), raw: r
        };
      }),
      columns: [
        { key:'name',    label:T('Name'),           width:200 },
        { key:'missing', label:T('Missing tags'),   width:200 },
        { key:'invalid', label:T('Values not accepted'), width:220 },
        { key:'type',    label:T('Type'),           width:240, render:function (r) { return monoCell(r.type); } },
        { key:'rg',      label:T('Resource group'), width:150 },
        { key:'sub',     label:T('Subscription'),   width:170 },
        { key:'portal',  label:'', width:100, noFilter:true, render:function (r) { return portalLink(r.id); } }
      ],
      detail: function (row) {
        return '<div class="res-detail"><div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
          fixHtml(FIX, FIXES[FIX] ? fixCommands(FIXES[FIX], row.raw) : []) + '</div>';
      }
    });
  })();

  /* ════════════════ CHANGES SINCE AN EARLIER REPORT ════════════════ */
  (function () {
    var body = document.getElementById('chg-body');
    if (!body) return;
    var chg = d.changes;
    if (!chg) {
      setHeader('chg-header', T('Changes'), T('What is different since an earlier report'), '');
      body.style.display = 'none';
      document.getElementById('chg-empty').innerHTML = '<div class="card"><div class="empty-state">' + T('This report was not compared with another one.') + ' ' +
        T('Run') + ' <code>' + 'Invoke-AerReport -CompareWith &lt;folder of an earlier report&gt;' + '</code> ' + T('to see the changes here.') + '</div></div>';
      return;
    }
    function metricName(m) { return String(m).replace(/^(Cost in 30 days)|^.*$/, function (all) { return T(all); }); }
    function difference(s) { return s ? s.split('. ').map(function (p) { return p.replace(/^Size: (.+) to (.+)$/, function (all, a, b) { return T('Size') + ': ' + a + ' → ' + b; }); }).map(T).join('. ') : ''; }
    function signed(n) { return n > 0 ? '+' + fmt(n) : n < 0 ? '−' + fmt(-n) : T('No change'); }
    setHeader('chg-header', T('Changes'), T('Since the report of') + ' ' + esc(chg.PreviousGeneratedAt),
      '<span class="chip good">' + fmt(chg.Added) + ' ' + T('added') + '</span><span class="chip bad">' + fmt(chg.Removed) + ' ' + T('removed') + '</span>' +
      '<span class="chip warn">' + fmt(chg.Changed) + ' ' + T('changed') + '</span>');
    var scope = [];
    if (toArr(chg.AddedSubscriptions).length) scope.push(T('Only in this report:') + ' ' + toArr(chg.AddedSubscriptions).map(esc).join(', ') + '.');
    if (toArr(chg.RemovedSubscriptions).length) scope.push(T('Only in the earlier report:') + ' ' + toArr(chg.RemovedSubscriptions).map(esc).join(', ') + '.');
    if (scope.length) document.getElementById('chg-scope').innerHTML = '<div class="warn-banner">' + T('The two reports do not have the same subscriptions, so the totals are not directly comparable.') + ' ' + scope.join(' ') + ' ' + T('The list of resources has only the subscriptions in both.') + '</div>';
    document.getElementById('chg-tiles').innerHTML = toArr(chg.Metrics).map(function (m) {
      return '<div class="stat-tile"><div class="stat-tile-label">' + esc(metricName(m.Metric)) + '</div><div class="stat-tile-value">' + fmt(m.Current) + '</div><div class="stat-tile-sub">' + signed(m.Change) + '</div></div>';
    }).join('');
    initSimpleTable({
      tbodyId: 'chgf-tbody', pagerId: 'chgf-pager', colspan: 5, emptyText: T('No finding changed.'), rows: toArr(chg.Findings),
      renderCells: function (r) { return [esc(T(r.Title)), esc(T(r.Area)), fmt(r.Previous), fmt(r.Current), signed(r.Change)]; }
    });
    var kinds = { Added: 'good', Removed: 'bad', Changed: 'warn' };
    initDataTable({
      ids: { thead:'chg-thead', tbody:'chg-tbody', colgroup:'chg-colgroup', pager:'chg-pager', tags:'chg-active-filters', search:'chg-global-search' },
      pageSize: 15, emptyText: T('No resource was added, removed or changed.'),
      data: toArr(chg.Resources).map(function (r) {
        return { change: r.Change, name: r.Name, type: r.Type, rg: r.ResourceGroup, sub: r.SubscriptionName, loc: r.Location, diff: difference(r.Difference), id: r.Id };
      }),
      columns: [
        { key:'change', label:T('Change'),         width:110, tr:true, render:function (r) { return '<span class="chip ' + kinds[r.change] + '">' + esc(T(r.change)) + '</span>'; } },
        { key:'name',   label:T('Name'),           width:200 },
        { key:'type',   label:T('Type'),           width:250, render:function (r) { return monoCell(r.type); } },
        { key:'diff',   label:T('What changed'),   width:250 },
        { key:'rg',     label:T('Resource group'), width:150 },
        { key:'sub',    label:T('Subscription'),   width:170 },
        { key:'loc',    label:T('Region'),         width:110 },
        { key:'portal', label:'', width:100, noFilter:true, render:function (r) { return r.change === 'Removed' ? '' : portalLink(r.id); } }
      ]
    });
  })();

  /* Observability recommendations — derived client-side from collected data */
  var obsFindings = [];
  (function () {
    function pushF(sev, title, restype, list) {
      list = toArr(list);
      if (list.length) obsFindings.push({ severity: sev, title: title, restype: restype, count: list.length, resources: list });
    }
    pushF('Medium', 'Resources without diagnostic settings', 'diagnosable resources',
      toArr((d.diagnosticSettings || {}).Resources).filter(function (r) { return !r.Enabled; })
        .map(function (r) { return { Name: r.Name, Type: r.Type, ResourceGroup: r.ResourceGroup, SubscriptionName: r.SubscriptionName, Id: r.Id }; }));
    pushF('Medium', 'VM / Arc machines without Azure Monitor Agent', 'machines',
      toArr((d.dataCollection || {}).Machines).filter(function (m) { return !m.AmaInstalled; })
        .map(function (m) { return { Name: m.Name, Type: m.Kind, ResourceGroup: m.ResourceGroup, SubscriptionName: m.SubscriptionName, Id: m.Id, Details: m.Os ? ['AzureMonitor' + m.Os + 'Agent'] : [] }; }));
    pushF('Low', 'Log Analytics workspaces with retention under 30 days', 'workspaces',
      toArr((d.obsInventory || {}).Workspaces).filter(function (w) { return w.Retention && w.Retention < 30; })
        .map(function (w) { return { Name: w.Name, Type: 'log analytics', ResourceGroup: w.ResourceGroup, SubscriptionName: w.SubscriptionName, Id: w.Id }; }));
    pushF('Info', 'Log Analytics workspaces without data export to storage', 'workspaces',
      toArr((d.obsInventory || {}).Workspaces).filter(function (w) { return !w.ExportToStorage; })
        .map(function (w) { return { Name: w.Name, Type: 'log analytics', ResourceGroup: w.ResourceGroup, SubscriptionName: w.SubscriptionName, Id: w.Id }; }));
  })();
  var obsSevOrder = { Critical: 0, High: 1, Medium: 2, Low: 3, Info: 4 };
  setBadge('obsfindings', obsFindings.length, 'warn');
  setHeader('obsf-header', T('Observability Recommendations'),
    T('Monitoring coverage gaps detected across the scanned environment'),
    '<span class="chip warn">' + fmt(obsFindings.reduce(function (a, f) { return a + f.count; }, 0)) + ' ' + T('resources to review') + '</span>');
  initDataTable({
    ids: { thead:'obsf-thead', tbody:'obsf-tbody', colgroup:'obsf-colgroup', pager:'obsf-pager', tags:'obsf-active-filters', search:'obsf-global-search' },
    pageSize: 15, emptyText: T('✓ No observability gaps detected.'),
    data: obsFindings.map(function (r) {
      return { severity: r.severity, title: r.title, restype: r.restype, count: r.count, resources: r.resources };
    }).sort(function (a, b) { return (obsSevOrder[a.severity] != null ? obsSevOrder[a.severity] : 9) - (obsSevOrder[b.severity] != null ? obsSevOrder[b.severity] : 9); }),
    columns: [
      { key:'severity', label:T('Severity'),           width:110, tr:true, render:function (r) { return sevBadge(r.severity); } },
      { key:'title',    label:T('Recommendation'),     width:360, tr:true },
      { key:'restype',  label:T('Affected Type'),      width:200, tr:true, render:function (r) { return monoCell(T(r.restype)); } },
      { key:'count',    label:T('Affected Resources'), width:160, render:function (r) { return fmt(r.count); } }
    ],
    detail: findingResourcesDetail
  });

  /* ════════════════════════ SHARED PAGER ════════════════════════════ */
  function renderPager(pager, page, totalPages, totalItems, pageSize, onGo) {
    if (!pager) return;
    pager.style.display = 'flex';
    var from = totalItems === 0 ? 0 : page * pageSize + 1;
    var to = Math.min((page + 1) * pageSize, totalItems);
    var info = el('div', 'pager-info', T('Showing') + ' ' + from + '–' + to + ' ' + T('of') + ' ' + fmt(totalItems));
    var ctrl = el('div', 'pager-controls');

    function mkBtn(label, targetPage, opts) {
      opts = opts || {};
      var b = el('button', 'pager-btn' + (opts.active ? ' active' : ''), label);
      if (opts.disabled) b.disabled = true;
      else b.addEventListener('click', function () { onGo(targetPage); });
      return b;
    }
    ctrl.appendChild(mkBtn('‹', page - 1, { disabled: page === 0 }));

    // numbered window
    var pages = [];
    for (var i = 0; i < totalPages; i++) {
      if (i === 0 || i === totalPages - 1 || Math.abs(i - page) <= 1) pages.push(i);
      else if (pages[pages.length - 1] !== '…') pages.push('…');
    }
    pages.forEach(function (p) {
      if (p === '…') ctrl.appendChild(el('span', 'pager-ellipsis', '…'));
      else ctrl.appendChild(mkBtn(String(p + 1), p, { active: p === page }));
    });

    ctrl.appendChild(mkBtn('›', page + 1, { disabled: page >= totalPages - 1 }));
    pager.innerHTML = '';
    pager.appendChild(info);
    pager.appendChild(ctrl);
  }

  /* ════════════════ SIMPLE PAGINATED TABLE (Cloud Structure) ═════════ */
  function initSimpleTable(cfg) {
    var tbody = document.getElementById(cfg.tbodyId);
    var pager = document.getElementById(cfg.pagerId);
    if (!tbody) return;
    var rows = cfg.rows || [];
    var page = 0, PAGE_SIZE = 5, slice = [];

    function render() {
      var totalPages = Math.max(1, Math.ceil(rows.length / PAGE_SIZE));
      if (page >= totalPages) page = totalPages - 1;
      if (page < 0) page = 0;
      slice = rows.slice(page * PAGE_SIZE, (page + 1) * PAGE_SIZE);
      if (!slice.length) {
        tbody.innerHTML = '<tr><td colspan="' + cfg.colspan + '"><div class="empty-state">' + cfg.emptyText + '</div></td></tr>';
      } else {
        tbody.innerHTML = slice.map(function (row, idx) {
          var cells = cfg.renderCells(row).slice();
          if (cfg.detail) cells[0] = rowToggle(cfg) + cells[0];
          var attr = cfg.detail ? ' class="data-row" tabindex="0" data-idx="' + idx + '"' : '';
          return '<tr' + attr + '>' + cells.map(function (c) { return '<td>' + c + '</td>'; }).join('') + '</tr>';
        }).join('');
      }
      renderPager(pager, page, totalPages, rows.length, PAGE_SIZE, function (p) { page = p; render(); });
    }

    if (cfg.detail) {
      var labels = Array.prototype.map.call(tbody.parentNode.querySelectorAll('thead th'), function (th) { return th.textContent; });
      bindRows(tbody, {
        colspan: cfg.colspan, detail: cfg.detail,
        rowAt: function (tr) { return slice[+tr.getAttribute('data-idx')]; },
        entry: function (row) {
          return { title: row.Name, id: '', html: cfg.detail(row), summary: cfg.renderCells(row).map(function (html, i) { return { label: labels[i], html: html }; }) };
        }
      });
    }
    render();
  }

  initSimpleTable({
    tbodyId: 'mg-tbody', pagerId: 'mg-pager', colspan: 3,
    rows: toArr((d.structure || {}).ManagementGroups),
    emptyText: T('No management groups found.'),
    renderCells: function (r) {
      return [monoCell(r.Id), esc(r.Name || '—'), esc(r.Parent || '—')];
    },
    detail: function (r) {
      var groups = toArr(r.ChildGroups);
      var subs = toArr(r.Subscriptions);
      var html = '<div class="res-detail">';
      if (groups.length) {
        html += '<div class="res-detail-section">' +
          '<div class="res-detail-label">' + T('Child management groups (') + groups.length + ')</div>' +
          '<div class="pill-row">' + groups.map(function (g) {
            return '<span class="pill">' + esc(g) + '</span>';
          }).join('') + '</div></div>';
      }
      var subBody = subs.length
        ? '<div class="pill-row">' + subs.map(function (s) {
            return '<span class="pill">' + esc(s) + '</span>';
          }).join('') + '</div>'
        : '<span class="tags-empty">' + T('No subscriptions directly under this management group') + '</span>';
      html += '<div class="res-detail-section">' +
        '<div class="res-detail-label">' + T('Subscriptions (') + subs.length + ')</div>' + subBody +
        '</div></div>';
      return html;
    }
  });

  initSimpleTable({
    tbodyId: 'sub-tbody', pagerId: 'sub-pager', colspan: 3,
    rows: toArr((d.structure || {}).Subscriptions),
    emptyText: T('No subscriptions found.'),
    renderCells: function (r) {
      return [monoCell(r.Id), esc(r.Name || '—'), esc(r.ManagementGroup || '—')];
    },
    detail: function (r) {
      return '<div class="res-detail"><div class="res-detail-section">' +
        '<div class="res-detail-label">' + T('Contents') + '</div><div class="pill-row">' +
          '<span class="pill">' + fmt(r.ResourceGroupCount || 0) + ' ' + T('resource groups') + '</span>' +
          '<span class="pill">' + fmt(r.ResourceCount || 0) + ' ' + T('resources') + '</span>' +
        '</div></div></div>';
    }
  });

  /* ── Management group hierarchy diagram (inline SVG org-chart) ── */
  (function renderMgTree() {
    var wrap = document.getElementById('mg-tree-wrap');
    if (!wrap) return;
    var ctrls = ['mg-zoom-in', 'mg-zoom-out', 'mg-zoom-reset', 'mg-export-png', 'mg-export-svg'];
    function setControls(on) {
      ctrls.forEach(function (id) { var b = document.getElementById(id); if (b) b.disabled = !on; });
    }

    var mgList = toArr((d.structure || {}).ManagementGroups);
    if (!mgList.length) {
      wrap.innerHTML = '<div class="empty-state">' + T('No management group hierarchy available.') + '</div>';
      setControls(false);
      return;
    }

    var byName = {};
    mgList.forEach(function (m) { byName[m.Name] = m; });
    var childNames = {};
    mgList.forEach(function (m) { toArr(m.ChildGroups).forEach(function (c) { childNames[c] = true; }); });
    var roots = mgList.filter(function (m) { return !childNames[m.Name]; });
    if (!roots.length) roots = [mgList[0]];

    /* Build an in-memory node tree (mg → child mgs → subscriptions) */
    var seen = {};
    function build(mg, type) {
      if (seen[mg.Name]) return null;
      seen[mg.Name] = true;
      var n = { label: mg.Name, type: type, children: [] };
      toArr(mg.ChildGroups).forEach(function (cn) {
        var cm = byName[cn] || { Name: cn, ChildGroups: [], Subscriptions: [] };
        var c = build(cm, 'mg');
        if (c) n.children.push(c);
      });
      toArr(mg.Subscriptions).forEach(function (s) {
        n.children.push({ label: s, type: 'sub', children: [] });
      });
      return n;
    }
    var forest = roots.map(function (r) { return build(r, 'root'); }).filter(Boolean);
    var treeRoot = forest.length === 1
      ? forest[0]
      : { label: tenant || T('Tenant Root'), type: 'root', children: forest };

    /* Tidy-tree layout: leaves get sequential slots, parents centre over kids */
    var NODE_W = 178, NODE_H = 48, H_GAP = 24, V_GAP = 58, PAD = 22;
    var nextX = 0;
    (function layout(n, depth) {
      n.y = PAD + depth * (NODE_H + V_GAP);
      if (!n.children.length) { n.x = PAD + nextX * (NODE_W + H_GAP); nextX++; }
      else {
        n.children.forEach(function (c) { layout(c, depth + 1); });
        n.x = (n.children[0].x + n.children[n.children.length - 1].x) / 2;
      }
    })(treeRoot, 0);

    var maxX = 0, maxY = 0;
    (function bounds(n) {
      maxX = Math.max(maxX, n.x + NODE_W); maxY = Math.max(maxY, n.y + NODE_H);
      n.children.forEach(bounds);
    })(treeRoot);
    var W = Math.round(maxX + PAD), H = Math.round(maxY + PAD);

    /* Inline-styled SVG so the raster/vector export matches without external CSS */
    var palette = {
      root: { fill: 'var(--c1-bg)', stroke: 'var(--c1)', text: 'var(--text)' },
      mg:   { fill: 'var(--c2-bg)', stroke: 'var(--c2)', text: 'var(--text)' },
      sub:  { fill: 'var(--c4-bg)', stroke: 'var(--warn)', text: 'var(--text)' }
    };
    /* Wrap a label into up to maxLines lines of ~maxChars, ellipsis if it overflows */
    function wrapLabel(text, maxChars, maxLines) {
      var words = String(text == null ? '' : text).split(/\s+/), lines = [], cur = '';
      words.forEach(function (w) {
        var t = cur ? cur + ' ' + w : w;
        if (!cur || t.length <= maxChars) cur = t;
        else { lines.push(cur); cur = w; }
      });
      if (cur) lines.push(cur);
      if (lines.length > maxLines) {
        lines = lines.slice(0, maxLines);
        lines[maxLines - 1] = lines[maxLines - 1].slice(0, maxChars - 1) + '…';
      }
      return lines.map(function (l) { return l.length > maxChars ? l.slice(0, maxChars - 1) + '…' : l; });
    }
    var edges = '', nodes = '';
    (function draw(n) {
      n.children.forEach(function (c) {
        var x1 = n.x + NODE_W / 2, y1 = n.y + NODE_H, x2 = c.x + NODE_W / 2, y2 = c.y, my = (y1 + y2) / 2;
        edges += '<path d="M' + x1 + ' ' + y1 + ' V' + my + ' H' + x2 + ' V' + y2 +
          '" fill="none" stroke="var(--line)" stroke-width="1.5"/>';
        draw(c);
      });
      var s = palette[n.type] || palette.mg;
      var lines = wrapLabel(n.label, 23, 2);
      var lineH = 14;
      var cy = n.y + NODE_H / 2 - ((lines.length - 1) * lineH) / 2 + 4;
      var txt = lines.map(function (ln, li) {
        return '<text x="' + (n.x + NODE_W / 2) + '" y="' + (cy + li * lineH) +
          '" text-anchor="middle" font-family="Poppins, Segoe UI, system-ui, sans-serif" font-size="12.5" ' +
          'font-weight="600" fill="' + s.text + '">' + esc(ln) + '</text>';
      }).join('');
      nodes += '<g>' +
        '<rect x="' + n.x + '" y="' + n.y + '" width="' + NODE_W + '" height="' + NODE_H +
          '" rx="10" fill="' + s.fill + '" stroke="' + s.stroke + '" stroke-width="1.5"/>' +
        txt +
        '<title>' + esc(n.label) + '</title>' +
      '</g>';
    })(treeRoot);

    wrap.innerHTML = '<svg id="mg-svg" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' + W + ' ' + H +
      '" width="' + W + '" height="' + H + '">' + edges + nodes + '</svg>';

    /* ── Zoom (scales rendered size; viewBox fixed) ── */
    var svgEl = document.getElementById('mg-svg');
    var scale = 1;
    function applyZoom() {
      svgEl.setAttribute('width', Math.round(W * scale));
      svgEl.setAttribute('height', Math.round(H * scale));
      var lbl = document.getElementById('mg-zoom-label');
      if (lbl) lbl.textContent = Math.round(scale * 100) + '%';
    }
    function bind(id, fn) { var b = document.getElementById(id); if (b) b.onclick = fn; }
    bind('mg-zoom-in',    function () { scale = Math.min(2.5, +(scale + 0.2).toFixed(2)); applyZoom(); });
    bind('mg-zoom-out',   function () { scale = Math.max(0.4, +(scale - 0.2).toFixed(2)); applyZoom(); });
    bind('mg-zoom-reset', function () { scale = 1; applyZoom(); });

    /* ── Export (PNG via canvas raster, or raw SVG) — fully offline ── */
    function dl(href, name) {
      var a = document.createElement('a');
      a.href = href; a.download = name;
      document.body.appendChild(a); a.click();
      setTimeout(function () { a.remove(); }, 120);
    }
    function exportTree(type) {
      var clone = svgEl.cloneNode(true);
      clone.setAttribute('width', W); clone.setAttribute('height', H);
      var xml = fixColors(new XMLSerializer().serializeToString(clone));
      if (!/xmlns=/.test(xml)) xml = xml.replace('<svg', '<svg xmlns="http://www.w3.org/2000/svg"');
      if (type === 'svg') {
        dl('data:image/svg+xml;charset=utf-8,' + encodeURIComponent(xml), 'cloud-structure.svg');
        return;
      }
      var bg = cssColor('--surface');
      var img = new Image();
      img.onload = function () {
        var s = 2, c = document.createElement('canvas');
        c.width = W * s; c.height = H * s;
        var ctx = c.getContext('2d');
        ctx.fillStyle = bg; ctx.fillRect(0, 0, c.width, c.height);
        ctx.scale(s, s); ctx.drawImage(img, 0, 0);
        try { dl(c.toDataURL('image/png'), 'cloud-structure.png'); }
        catch (e) { alert(T('PNG export failed:') + ' ' + e.message); }
      };
      img.onerror = function () { alert(T('Could not render the diagram for export.')); };
      img.src = 'data:image/svg+xml;base64,' + btoa(unescape(encodeURIComponent(xml)));
    }
    bind('mg-export-png', function () { exportTree('png'); });
    bind('mg-export-svg', function () { exportTree('svg'); });

    /* ── Drag-to-pan (grab / grabbing) for large diagrams ── */
    (function () {
      var down = false, sx, sy, sl, st;
      wrap.addEventListener('mousedown', function (e) {
        if (e.button !== 0) return;
        down = true; wrap.classList.add('panning');
        sx = e.clientX; sy = e.clientY; sl = wrap.scrollLeft; st = wrap.scrollTop;
        e.preventDefault();
      });
      window.addEventListener('mousemove', function (e) {
        if (!down) return;
        wrap.scrollLeft = sl - (e.clientX - sx);
        wrap.scrollTop  = st - (e.clientY - sy);
      });
      window.addEventListener('mouseup', function () {
        if (!down) return;
        down = false; wrap.classList.remove('panning');
      });
    })();

    setControls(true);
    applyZoom();
  })();

  /* ════════════════════════ SHARED CELL HELPERS ═════════════════════ */
  var subMap = inv.SubscriptionMap || {};
  function subName(id) {
    if (!id) return '—';
    return subMap[String(id).toLowerCase()] || id;
  }
  function statusPill(s) {
    if (!s) return '<span class="cell-muted">—</span>';
    var cls = '', low = s.toLowerCase();
    if (low === 'succeeded') cls = 'ok';
    else if (low === 'failed' || low === 'canceled') cls = 'bad';
    else if (low === 'updating' || low === 'creating' || low === 'deleting') cls = 'warn';
    return '<span class="status-pill"><span class="status-dot ' + cls + '"></span>' + esc(T(s)) + '</span>';
  }
  function portalLink(id) {
    if (!id || meta.Anonymized) return '<span class="cell-muted">—</span>';
    var url = portal + '/#@' + encodeURIComponent(tenant) + '/resource' + id + '/overview';
    return '<a class="portal-btn" href="' + esc(url) + '" target="_blank" rel="noopener">' + T('↗ Portal') + '</a>';
  }
  function impactBadge(v) {
    if (!v) return '<span class="cell-muted">—</span>';
    var low = v.toLowerCase();
    var cls = low === 'high' ? 'high' : (low === 'medium' ? 'medium' : 'info');
    return '<span class="badge ' + cls + '">' + esc(T(v)) + '</span>';
  }
  function monoCell(v) { return '<span class="cell-mono">' + esc(v || '—') + '</span>'; }
  function osPill(os) {
    var low = (os || '').toLowerCase();
    var color = low === 'windows' ? 'var(--accent2)' : (low === 'linux' ? 'var(--good)' : 'var(--muted)');
    return '<span class="status-pill"><span class="status-dot" style="background:' + color + '"></span>' + esc(os || T('Other')) + '</span>';
  }
  function boolPill(v) {
    var on = String(v) === 'true';
    return '<span class="status-pill"><span class="status-dot ' + (on ? 'ok' : 'bad') + '"></span>' + (on ? T('true') : T('false')) + '</span>';
  }
  function healthPill(s) {
    if (!s) return '<span class="cell-muted">—</span>';
    var low = String(s).toLowerCase(), cls = '';
    if (low.indexOf('online') !== -1 || low.indexOf('healthy') !== -1) cls = 'ok';
    else if (low.indexOf('degraded') !== -1) cls = 'warn';
    else if (low.indexOf('inactive') !== -1 || low.indexOf('stopped') !== -1 || low.indexOf('disabled') !== -1 || low.indexOf('unhealthy') !== -1) cls = 'bad';
    return '<span class="status-pill"><span class="status-dot ' + cls + '"></span>' + esc(T(s)) + '</span>';
  }
  function powerPill(s) {
    if (!s) return '<span class="cell-muted">—</span>';
    var low = String(s).toLowerCase(), cls = '';
    if (low === 'running') cls = 'ok';
    else if (low === 'stopped') cls = 'bad';
    else if (low === 'starting' || low === 'stopping' || low === 'deallocating') cls = 'warn';
    /* 'deallocated' and anything else use the neutral grey dot */
    return '<span class="status-pill"><span class="status-dot ' + cls + '"></span>' + esc(T(s)) + '</span>';
  }
  function vmssStatus(row) {
    var nodes = row.nodes || [];
    var known = nodes.filter(function (n) { return n.PowerState; });
    if (known.length) {
      var running = known.filter(function (n) { return String(n.PowerState).toLowerCase() === 'running'; }).length;
      var cls = running === nodes.length ? 'ok' : (running === 0 ? 'bad' : 'warn');
      return '<span class="status-pill"><span class="status-dot ' + cls + '"></span>' + running + '/' + nodes.length + ' ' + T('running') + '</span>';
    }
    return statusPill(row.provisioningState);
  }
  function tagsHtml(tags) {
    if (!tags || typeof tags !== 'object') return '<span class="tags-empty">' + T('No tags') + '</span>';
    var keys = Object.keys(tags);
    if (!keys.length) return '<span class="tags-empty">' + T('No tags') + '</span>';
    return keys.map(function (k) {
      return '<span class="tag-pill"><span class="tag-key">' + esc(k) + '</span>' +
        '<span class="tag-val">' + esc(tags[k]) + '</span></span>';
    }).join('');
  }
  function idBlock(id) {
    return id
      ? '<div class="res-detail-id"><span style="flex:1">' + esc(id) + '</span>' +
        '<button class="copy-btn" data-copy="' + esc(id) + '">' + T('Copy') + '</button></div>'
      : '<span class="cell-muted">—</span>';
  }
  /* key/value grid for contextual row details */
  function kvGrid(pairs) {
    var items = (pairs || []).filter(function (p) { return p && p.value != null && p.value !== '' && p.value !== '—'; });
    if (!items.length) return '';
    return '<div class="kv-grid">' + items.map(function (p) {
      return '<div class="kv"><span class="kv-k">' + esc(T(p.label)) + '</span><span class="kv-v">' + esc(p.value) + '</span></div>';
    }).join('') + '</div>';
  }
  /* Rasterize an <svg> element to a PNG download — fully offline. W/H are the
     intrinsic (unscaled) diagram dimensions; the current SVG content is exported
     as-is, so any active filters are reflected. */
  function aerDownloadPng(svgEl, W, H, name) {
    if (!svgEl) return;
    var clone = svgEl.cloneNode(true);
    clone.setAttribute('width', W); clone.setAttribute('height', H);
    var xml = fixColors(new XMLSerializer().serializeToString(clone));
    if (!/xmlns=/.test(xml)) xml = xml.replace('<svg', '<svg xmlns="http://www.w3.org/2000/svg"');
    var bg = cssColor('--surface');
    var img = new Image();
    img.onload = function () {
      /* a canvas has a limit of size */
      var s = Math.min(2, 16000 / Math.max(W, H)), c = document.createElement('canvas');
      c.width = W * s; c.height = H * s;
      var ctx = c.getContext('2d');
      ctx.fillStyle = bg; ctx.fillRect(0, 0, c.width, c.height);
      ctx.scale(s, s); ctx.drawImage(img, 0, 0);
      try {
        var a = document.createElement('a');
        a.href = c.toDataURL('image/png'); a.download = name;
        document.body.appendChild(a); a.click();
        setTimeout(function () { a.remove(); }, 120);
      } catch (e) { alert(T('PNG export failed:') + ' ' + e.message); }
    };
    img.onerror = function () { alert(T('Could not render the diagram for export.')); };
    img.src = 'data:image/svg+xml;base64,' + btoa(unescape(encodeURIComponent(xml)));
  }

  /* navigator.clipboard does not exist in some browsers for a page opened from the disk */
  function copyText(text) {
    if (navigator.clipboard) { navigator.clipboard.writeText(text).catch(function () { copyOld(text); }); return; }
    copyOld(text);
  }
  function copyOld(text) {
    var area = el('textarea'); area.value = text; area.style.position = 'fixed'; area.style.opacity = '0';
    document.body.appendChild(area); area.select();
    try { document.execCommand('copy'); } catch (e) {}
    area.remove();
  }

  /* ════════════════════════ GENERIC DATA TABLE ══════════════════════ */
  function initDataTable(cfg) {
    var thead    = document.getElementById(cfg.ids.thead);
    var tbody    = document.getElementById(cfg.ids.tbody);
    var colgroup = document.getElementById(cfg.ids.colgroup);
    var pager    = document.getElementById(cfg.ids.pager);
    var tagsEl   = document.getElementById(cfg.ids.tags);
    var globalSearch = document.getElementById(cfg.ids.search);
    if (!thead || !tbody) return;

    var COLS = cfg.columns;
    var DATA = cfg.data;
    function wordOf(c, v) { return c.tr ? T(v) : v; }      /* tr: the values are words of this report, and not names */
    var PAGE_SIZE = cfg.pageSize || 15;
    var searchCols = COLS.filter(function (c) { return !c.noFilter; });
    var clearAllId = cfg.ids.tags + '-clear-all';

    var filters = {}, gQuery = '', page = 0, currentSlice = [];

    // distinct values per filterable column
    var distinct = {};
    COLS.forEach(function (c) {
      if (c.noFilter) return;
      var counts = {};
      DATA.forEach(function (row) {
        var v = row[c.key] == null || row[c.key] === '' ? '—' : row[c.key];
        counts[v] = (counts[v] || 0) + 1;
      });
      var keys = Object.keys(counts), numeric = keys.every(function (k) { return k === '—' || !isNaN(k); });
      distinct[c.key] = keys.sort(numeric ? function (a, b) { return (a === '—' ? -1 : +a) - (b === '—' ? -1 : +b); } : undefined).map(function (v) {
        return { value: v, count: counts[v] };
      });
    });

    colgroup.innerHTML = COLS.map(function (c) { return '<col data-col="' + c.key + '" style="width:' + c.width + 'px">'; }).join('');

    thead.innerHTML = '<tr>' + COLS.map(function (c) {
      var filterBtn = c.noFilter ? '' :
        '<button class="th-filter-btn" type="button" data-col="' + c.key + '" title="' + T('Filter') + '" aria-label="' + T('Filter') + ' ' + esc(c.label) + '">&#9662;</button>';
      return '<th data-col="' + c.key + '"><div class="th-inner">' +
        '<span class="th-label">' + esc(c.label) + '</span>' + filterBtn + '</div>' +
        '<span class="col-resizer" data-col="' + c.key + '"></span></th>';
    }).join('') + '</tr>';

    function passesFilters(row) {
      for (var key in filters) {
        if (filters[key] && filters[key].size > 0) {
          var v = row[key] == null || row[key] === '' ? '—' : row[key];
          if (!filters[key].has(String(v))) return false;
        }
      }
      if (gQuery) {
        var hay = searchCols.map(function (c) { return wordOf(c, row[c.key]); }).join(' ').toLowerCase();
        if (hay.indexOf(gQuery) === -1) return false;
      }
      return true;
    }

    function render() {
      var rows = DATA.filter(passesFilters);
      var totalPages = Math.max(1, Math.ceil(rows.length / PAGE_SIZE));
      if (page >= totalPages) page = totalPages - 1;
      if (page < 0) page = 0;
      currentSlice = rows.slice(page * PAGE_SIZE, (page + 1) * PAGE_SIZE);

      if (!currentSlice.length) {
        tbody.innerHTML = '<tr><td colspan="' + COLS.length + '"><div class="empty-state">' +
          (cfg.emptyText || T('No items match the current filters.')) + '</div></td></tr>';
      } else {
        tbody.innerHTML = currentSlice.map(function (row, idx) {
          return '<tr class="data-row" tabindex="0" data-idx="' + idx + '">' + COLS.map(function (c, ci) {
            var inner = c.render ? c.render(row) : esc(row[c.key] == null || row[c.key] === '' ? '—' : wordOf(c, row[c.key]));
            var chevron = ci === 0 ? rowToggle(cfg) : '';
            var titleAttr = c.render ? '' : ' title="' + esc(wordOf(c, row[c.key])) + '"';
            return '<td data-col="' + c.key + '"' + titleAttr + '>' + chevron + inner + '</td>';
          }).join('') + '</tr>';
        }).join('');
      }
      renderPager(pager, page, totalPages, rows.length, PAGE_SIZE, function (p) { page = p; render(); });
      renderTags();
      COLS.forEach(function (c) {
        if (c.noFilter) return;
        var b = thead.querySelector('.th-filter-btn[data-col="' + c.key + '"]');
        if (b) b.classList.toggle('has-filter', !!(filters[c.key] && filters[c.key].size > 0));
      });
    }

    function renderTags() {
      if (!tagsEl) return;
      var keys = Object.keys(filters).filter(function (k) { return filters[k] && filters[k].size > 0; });
      if (!keys.length) { tagsEl.innerHTML = ''; return; }
      var html = keys.map(function (k) {
        var col = COLS.filter(function (c) { return c.key === k; })[0];
        return '<span class="filter-tag">' + esc(col.label) + ': ' + filters[k].size +
          ' ' + T('selected') + ' <span class="filter-tag-x" data-clear="' + k + '">&times;</span></span>';
      }).join('');
      html += '<button class="filter-clear-all" id="' + clearAllId + '">' + T('Clear all') + '</button>';
      tagsEl.innerHTML = html;
      tagsEl.querySelectorAll('.filter-tag-x').forEach(function (x) {
        x.addEventListener('click', function () { delete filters[x.getAttribute('data-clear')]; page = 0; render(); });
      });
      var clearAll = document.getElementById(clearAllId);
      if (clearAll) clearAll.addEventListener('click', function () { filters = {}; page = 0; render(); });
    }

    /* the panel at the side, and the details under the row */
    bindRows(tbody, {
      colspan: COLS.length, detail: cfg.detail,
      rowAt: function (tr) { return currentSlice[+tr.getAttribute('data-idx')]; },
      entry: function (row) {
        var id = row.id || row.resourceId || '', title = row.name || row.resource || row.title || row.problem || row.assignment || row.machine || row[COLS[0].key];
        return {
          title: title, id: id, html: cfg.detail ? cfg.detail(row) : '',
          summary: COLS.filter(function (c) { return c.label && !(row[c.key] == null || row[c.key] === '' || row[c.key] === '—'); }).map(function (c) { return { label: c.label, html: c.render ? c.render(row) : esc(wordOf(c, row[c.key])) }; })
        };
      }
    });

    /* filter dropdown (multi-select + search) */
    var dropdown = el('div', 'filter-dropdown');
    document.body.appendChild(dropdown);
    var activeCol = null;

    function openDropdown(colKey, anchor) {
      activeCol = colKey;
      var values = distinct[colKey] || [], column = COLS.filter(function (c) { return c.key === colKey; })[0];
      var selected = filters[colKey] || new Set();
      dropdown.innerHTML =
        '<div class="filter-dd-search"><input type="text" placeholder="' + T('Search values...') + '" id="dd-search"/></div>' +
        '<div class="filter-dd-actions"><button class="filter-dd-action" id="dd-all">' + T('Select all') + '</button>' +
        '<button class="filter-dd-action" id="dd-clear">' + T('Clear') + '</button></div>' +
        '<div class="filter-dd-list" id="dd-list"></div>';
      var list = dropdown.querySelector('#dd-list');
      function paintList(q) {
        q = (q || '').toLowerCase();
        var shown = values.filter(function (v) { return String(wordOf(column, v.value)).toLowerCase().indexOf(q) !== -1; });
        if (!shown.length) { list.innerHTML = '<div class="filter-dd-empty">' + T('No matches') + '</div>'; return; }
        list.innerHTML = shown.map(function (v) {
          return '<label class="filter-dd-item">' +
            '<input type="checkbox" value="' + esc(v.value) + '" ' + (selected.has(v.value) ? 'checked' : '') + '/>' +
            '<span class="filter-dd-item-label" title="' + esc(wordOf(column, v.value)) + '">' + esc(wordOf(column, v.value)) + '</span>' +
            '<span class="filter-dd-item-count">' + v.count + '</span></label>';
        }).join('');
        list.querySelectorAll('input[type=checkbox]').forEach(function (cb) {
          cb.addEventListener('change', function () {
            if (cb.checked) selected.add(cb.value); else selected.delete(cb.value);
            if (selected.size > 0) filters[colKey] = selected; else delete filters[colKey];
            page = 0; render();
          });
        });
      }
      paintList('');
      dropdown.querySelector('#dd-search').addEventListener('input', function (e) { paintList(e.target.value); });
      dropdown.querySelector('#dd-all').addEventListener('click', function () {
        var q = dropdown.querySelector('#dd-search').value;
        values.forEach(function (v) { if (String(wordOf(column, v.value)).toLowerCase().indexOf(q.toLowerCase()) !== -1) selected.add(v.value); });
        if (selected.size > 0) filters[colKey] = selected;
        page = 0; render();
        paintList(q);
      });
      dropdown.querySelector('#dd-clear').addEventListener('click', function () {
        selected.clear(); delete filters[colKey]; page = 0; render();
        paintList(dropdown.querySelector('#dd-search').value);
      });
      var r = anchor.getBoundingClientRect();
      dropdown.style.top = (r.bottom + 4) + 'px';
      var left = r.left;
      if (left + 240 > window.innerWidth) left = window.innerWidth - 250;
      dropdown.style.left = Math.max(8, left) + 'px';
      dropdown.classList.add('open');
      var srch = dropdown.querySelector('#dd-search');
      if (srch) srch.focus();
    }
    function closeDropdown() { dropdown.classList.remove('open'); activeCol = null; }

    thead.querySelectorAll('.th-filter-btn').forEach(function (b) {
      b.addEventListener('click', function (e) {
        e.stopPropagation();
        var colKey = b.getAttribute('data-col');
        if (activeCol === colKey && dropdown.classList.contains('open')) { closeDropdown(); return; }
        openDropdown(colKey, b);
      });
    });
    document.addEventListener('click', function (e) {
      if (dropdown.classList.contains('open') && !dropdown.contains(e.target) &&
          !e.target.classList.contains('th-filter-btn')) closeDropdown();
    });

    /* column resize */
    var cols = colgroup.querySelectorAll('col');
    thead.querySelectorAll('.col-resizer').forEach(function (rz, idx) {
      rz.addEventListener('mousedown', function (e) {
        e.preventDefault(); e.stopPropagation();
        var startX = e.pageX, startW = cols[idx].offsetWidth;
        rz.classList.add('resizing');
        function onMove(ev) { cols[idx].style.width = Math.max(60, startW + (ev.pageX - startX)) + 'px'; }
        function onUp() {
          rz.classList.remove('resizing');
          document.removeEventListener('mousemove', onMove);
          document.removeEventListener('mouseup', onUp);
        }
        document.addEventListener('mousemove', onMove);
        document.addEventListener('mouseup', onUp);
      });
    });

    /* ── Column show/hide (generic for every initDataTable) ── */
    var tableEl  = thead.closest('table');
    var tableSel = tableEl && tableEl.id ? '#' + tableEl.id : '';
    var colStyle = document.createElement('style');
    document.head.appendChild(colStyle);
    var hiddenCols = new Set();
    (function () {
      var saved = lsGet('aer-cols-' + cfg.ids.tbody);
      if (saved) { try { JSON.parse(saved).forEach(function (k) { hiddenCols.add(k); }); } catch (e) {} }
      else { COLS.forEach(function (c) { if (c.hidden) hiddenCols.add(c.key); }); }  /* per-column default-hidden */
    })();
    function applyColVis() {
      colStyle.textContent = (tableSel ? Array.from(hiddenCols).map(function (k) {
        return tableSel + ' [data-col="' + k + '"]{display:none}';
      }).join('') : '');
    }
    applyColVis();
    var colsCard = thead.closest('.card');
    var colsToolbar = colsCard ? colsCard.querySelector('.table-toolbar') : null;
    if (colsToolbar) {
      var colsBtn = el('button', 'table-cols-btn', T('&#8862; Columns'));
      colsBtn.type = 'button';
      colsToolbar.appendChild(colsBtn);
      var colsDd = el('div', 'filter-dropdown');
      document.body.appendChild(colsDd);
      var paintCols = function () {
        colsDd.innerHTML =
          '<div class="filter-dd-actions"><button class="filter-dd-action" data-cols-act="all">' + T('Show all') + '</button></div>' +
          '<div class="filter-dd-list">' + COLS.filter(function (c) { return c.label; }).map(function (c) {
            return '<label class="filter-dd-item">' +
              '<input type="checkbox" data-col="' + c.key + '" ' + (hiddenCols.has(c.key) ? '' : 'checked') + '/>' +
              '<span class="filter-dd-item-label">' + esc(c.label) + '</span></label>';
          }).join('') + '</div>';
        colsDd.querySelectorAll('input[data-col]').forEach(function (cb) {
          cb.addEventListener('change', function () {
            var k = cb.getAttribute('data-col');
            if (cb.checked) hiddenCols.delete(k); else hiddenCols.add(k);
            lsSet('aer-cols-' + cfg.ids.tbody, JSON.stringify(Array.from(hiddenCols)));
            applyColVis();
          });
        });
        var allBtn = colsDd.querySelector('[data-cols-act="all"]');
        if (allBtn) allBtn.addEventListener('click', function () {
          hiddenCols.clear(); lsSet('aer-cols-' + cfg.ids.tbody, '[]'); applyColVis(); paintCols();
        });
      };
      colsBtn.addEventListener('click', function (e) {
        e.stopPropagation();
        if (colsDd.classList.contains('open')) { colsDd.classList.remove('open'); return; }
        paintCols();
        var r = colsBtn.getBoundingClientRect();
        colsDd.style.top = (r.bottom + 4) + 'px';
        var left = r.right - 240; if (left < 8) left = 8;
        colsDd.style.left = left + 'px';
        colsDd.classList.add('open');
      });
      document.addEventListener('click', function (e) {
        if (colsDd.classList.contains('open') && !colsDd.contains(e.target) && e.target !== colsBtn) colsDd.classList.remove('open');
      });
    }

    /* global search */
    if (globalSearch) {
      globalSearch.addEventListener('input', function (e) { gQuery = e.target.value.toLowerCase().trim(); page = 0; render(); });
    }

    render();
  }

  /* ── Inventory table ── */
  initDataTable({
    ids: { thead:'res-thead', tbody:'res-tbody', colgroup:'res-colgroup',
           pager:'res-pager', tags:'res-active-filters', search:'res-global-search' },
    pageSize: 15,
    emptyText: T('No resources match the current filters.'),
    data: toArr(inv.ResourceList).map(function (r) {
      return {
        subscription:  subName(r.subscriptionId),
        resourceGroup: r.resourceGroup || '—',
        name:          r.name || '—',
        type:          r.type || '—',
        location:      r.location || '—',
        status:        r.provisioningState || '',
        id:            r.id || '',
        tags:          r.tags || null
      };
    }),
    columns: [
      { key:'subscription',  label:T('Subscription'),   width:160 },
      { key:'resourceGroup', label:T('Resource Group'), width:150 },
      { key:'name',          label:T('Resource'),       width:170 },
      { key:'type',          label:T('Resource Type'),  width:210, render:function (r) { return monoCell(r.type); } },
      { key:'location',      label:T('Region'),         width:100 },
      { key:'status',        label:T('Status'),         width:120, tr:true, render:function (r) { return statusPill(r.status); } },
      { key:'_actions',      label:'',               width:120, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div>' +
        '<div class="res-tags">' + tagsHtml(row.tags) + '</div></div></div>';
    }
  });

  /* ── Advisor recommendations table ── */
  initDataTable({
    ids: { thead:'adv-thead', tbody:'adv-tbody', colgroup:'adv-colgroup',
           pager:'adv-pager', tags:'adv-active-filters', search:'adv-global-search' },
    pageSize: 15,
    emptyText: T('No recommendations match the current filters.'),
    data: toArr(adv.Recommendations).map(function (r) {
      return {
        category:     r.Category || '—',
        impact:       r.Impact || '—',
        problem:      r.Problem || '—',
        resource:     r.Resource || '—',
        resourceType: r.ResourceType || '—',
        subscription: subName(r.SubscriptionId),
        resourceId:   r.ResourceId || '',
        solution:     r.Solution || '',
        saving:       r.MonthlySavings ? money(r.MonthlySavings, 2, r.Currency) : ''
      };
    }),
    columns: [
      { key:'category',     label:T('Category'),       width:130, tr:true },
      { key:'impact',       label:T('Impact'),         width:100, tr:true, render:function (r) { return impactBadge(r.impact); } },
      { key:'problem',      label:T('Recommendation'), width:280 },
      { key:'resource',     label:T('Resource'),       width:160 },
      { key:'resourceType', label:T('Resource Type'),  width:200, render:function (r) { return monoCell(r.resourceType); } },
      { key:'subscription', label:T('Subscription'),   width:160 },
      { key:'_actions',     label:'',               width:120, noFilter:true, render:function (r) { return portalLink(r.resourceId); } }
    ],
    detail: function (row) {
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Problem') + '</div>' +
          '<div class="res-detail-text">' + esc(row.problem || '—') + '</div></div>' +
        (row.saving ? '<div class="res-detail-section"><div class="res-detail-label">' + T('Saving per Month') + '</div><div class="res-detail-text">' + esc(row.saving) + '</div></div>' : '') +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Recommended action') + '</div>' +
          '<div class="res-detail-text">' + esc(row.solution || '—') + '</div></div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.resourceId) + '</div></div>';
    }
  });

  /* ── Virtual machines table ── */
  initDataTable({
    ids: { thead:'vm-thead', tbody:'vm-tbody', colgroup:'vm-colgroup',
           pager:'vm-pager', tags:'vm-active-filters', search:'vm-global-search' },
    pageSize: 15,
    emptyText: T('No virtual machines match the current filters.'),
    data: toArr(vm.VirtualMachines).map(function (r) {
      return {
        name:         r.Name || '—',
        subscription: r.SubscriptionName || '—',
        rg:           r.ResourceGroup || '—',
        os:           r.Os || T('Other'),
        region:       r.Location || '—',
        status:       r.Status || '',
        sku:          r.Sku || '—',
        image:        r.Image || '—',
        ip:           r.PrivateIp || '—',
        publicIp:     r.PublicIp || '—',
        vnet:         r.Vnet || '',
        subnet:       r.Subnet || '',
        boot:         r.BootDiagnostics ? 'true' : 'false',
        created:      r.TimeCreated ? String(r.TimeCreated).slice(0, 10) : '—',
        id:           r.Id || '',
        tags:         r.Tags || null,
        vcores:       r.VCores || 0,
        memory:       r.MemoryGB || 0,
        disk:         r.DiskGB || 0
      };
    }),
    columns: [
      { key:'name',         label:T('Name'),             width:170 },
      { key:'subscription', label:T('Subscription'),     width:150 },
      { key:'rg',           label:T('Resource Group'),   width:150 },
      { key:'os',           label:T('OS'),               width:90,  render:function (r) { return osPill(r.os); } },
      { key:'region',       label:T('Region'),           width:110 },
      { key:'status',       label:T('Status'),           width:120, tr:true, render:function (r) { return powerPill(r.status); } },
      { key:'sku',          label:T('SKU'),              width:150, render:function (r) { return monoCell(r.sku); } },
      { key:'image',        label:T('Image'),            width:210, hidden:true, render:function (r) { return monoCell(r.image); } },
      { key:'ip',           label:T('IP Address'),       width:120, hidden:true, render:function (r) { return monoCell(r.ip); } },
      { key:'publicIp',     label:T('Public IP'),        width:120, hidden:true, render:function (r) { return r.publicIp && r.publicIp !== '—' ? monoCell(r.publicIp) : '<span class="cell-muted">—</span>'; } },
      { key:'boot',         label:T('Boot Diagnostics'), width:130, hidden:true, render:function (r) { return boolPill(r.boot); } },
      { key:'created',      label:T('Created'),          width:110 },
      { key:'_actions',     label:'',                 width:110, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var net = kvGrid([
        { label:T('Virtual network'), value: row.vnet },
        { label:T('Subnet'),          value: row.subnet },
        { label:T('Private IP'),      value: (row.ip && row.ip !== '—') ? row.ip : '' },
        { label:T('Public IP'),       value: (row.publicIp && row.publicIp !== '—') ? row.publicIp : '' }
      ]) || '<span class="cell-muted">' + T('No network association found.') + '</span>';
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Size') + '</div><div class="pill-row">' +
          '<span class="pill">' + fmt(row.vcores) + ' ' + T('vCores') + '</span>' +
          '<span class="pill">' + fmt(row.memory) + ' ' + T('GB RAM') + '</span>' +
          '<span class="pill">' + fmt(row.disk) + ' ' + T('GB disk') + '</span>' +
        '</div></div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Network') + '</div>' + net + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div>' +
          '<div class="res-tags">' + tagsHtml(row.tags) + '</div></div>' +
      '</div>';
    }
  });

  /* ════════════════════════ VM SCALE SETS ═══════════════════════════ */
  setHeader('vmss-header', T('Virtual Machine Scale Sets'),
    T('Scale set inventory across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(vmss.TotalVMSS || 0) + ' ' + T('scale sets') + '</span>');

  var vmssTiles = document.getElementById('vmss-tiles');
  if (vmssTiles) {
    [
      { label: T('Total VMSS'),      value: fmt(vmss.TotalVMSS || 0) },
      { label: T('Linux'),           value: fmt(vmss.LinuxVMSS || 0) },
      { label: T('Windows'),         value: fmt(vmss.WindowsVMSS || 0) },
      { label: T('Uniform'),         value: fmt(vmss.UniformVMSS || 0) },
      { label: T('Flexible'),        value: fmt(vmss.FlexibleVMSS || 0) },
      { label: T('Total Instances'), value: fmt(vmss.TotalInstances || 0) }
    ].forEach(function (t) {
      vmssTiles.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + (t.unit ? '<span class="stat-tile-unit">' + t.unit + '</span>' : '') + '</div>'));
    });
  }

  /* ── Virtual machine scale sets table ── */
  initDataTable({
    ids: { thead:'vmss-thead', tbody:'vmss-tbody', colgroup:'vmss-colgroup',
           pager:'vmss-pager', tags:'vmss-active-filters', search:'vmss-global-search' },
    pageSize: 15,
    emptyText: T('No scale sets match the current filters.'),
    data: toArr(vmss.ScaleSets).map(function (r) {
      return {
        name:          r.Name || '—',
        subscription:  r.SubscriptionName || '—',
        rg:            r.ResourceGroup || '—',
        os:            r.Os || T('Other'),
        region:        r.Location || '—',
        sku:           r.Sku || '—',
        orchestration: r.OrchestrationMode || '—',
        capacity:      (r.Capacity != null ? r.Capacity : 0),
        image:         r.Image || '—',
        vnet:          r.Vnet || '',
        subnet:        r.Subnet || '',
        created:       r.TimeCreated ? String(r.TimeCreated).slice(0, 10) : '—',
        id:            r.Id || '',
        tags:          r.Tags || null,
        nodes:         toArr(r.Nodes),
        provisioningState: r.ProvisioningState || '—'
      };
    }),
    columns: [
      { key:'name',          label:T('Name'),           width:170 },
      { key:'subscription',  label:T('Subscription'),   width:140 },
      { key:'rg',            label:T('Resource Group'), width:140 },
      { key:'os',            label:T('OS'),             width:85,  render:function (r) { return osPill(r.os); } },
      { key:'region',        label:T('Region'),         width:100 },
      { key:'sku',           label:T('VM Size'),        width:140, render:function (r) { return monoCell(r.sku); } },
      { key:'orchestration', label:T('Orchestration'),  width:115 },
      { key:'capacity',      label:T('Instances'),      width:90 },
      { key:'status',        label:T('Status'),         width:130, noFilter:true, render:function (r) { return vmssStatus(r); } },
      { key:'image',         label:T('Image'),          width:200, hidden:true, render:function (r) { return monoCell(r.image); } },
      { key:'created',       label:T('Created'),        width:110, hidden:true },
      { key:'_actions',      label:'',               width:100, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var nodes = row.nodes || [];
      var nodesHtml = nodes.length
        ? '<div class="table-scroll"><table class="aer-table simple node-table">' +
            '<thead><tr><th>' + T('Instance') + '</th><th>' + T('Computer name') + '</th><th>' + T('Size') + '</th><th>' + T('Power state') + '</th></tr></thead><tbody>' +
            nodes.map(function (n) {
              return '<tr><td>' + esc(n.Name || '—') + '</td><td>' + esc(n.ComputerName || '—') + '</td><td>' +
                monoCell(n.Size) + '</td><td>' + powerPill(n.PowerState) + '</td></tr>';
            }).join('') + '</tbody></table></div>'
        : '<span class="tags-empty">' + T('No instance data available') + '</span>';
      var net = kvGrid([
        { label:T('Virtual network'), value: row.vnet },
        { label:T('Subnet'),          value: row.subnet }
      ]) || '<span class="cell-muted">' + T('No network association found.') + '</span>';
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Network') + '</div>' + net + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Instances (') + nodes.length + ')</div>' + nodesHtml + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div>' +
          '<div class="res-tags">' + tagsHtml(row.tags) + '</div></div>' +
      '</div>';
    }
  });

  /* ════════════════════════════ DATABASES ═══════════════════════════ */
  setHeader('db-header', T('Database Services'),
    T('Managed database, cache and analytics services across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(db.TotalServices || 0) + ' ' + T('services') + '</span>' +
    '<span class="chip">' + fmt(db.DistinctTypes || 0) + ' ' + T('service types') + '</span>');

  var dbTiles = document.getElementById('db-tiles');
  if (dbTiles) {
    [
      { label: T('Total Services'), value: fmt(db.TotalServices || 0) },
      { label: T('Relational'),     value: fmt(db.Relational || 0) },
      { label: T('NoSQL'),          value: fmt(db.NoSQL || 0) },
      { label: T('Cache'),          value: fmt(db.Cache || 0) },
      { label: T('Analytics'),      value: fmt(db.Analytics || 0) },
      { label: T('Table Storage'),  value: fmt(db.TableStorage || 0) }
    ].forEach(function (t) {
      dbTiles.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + '</div>'));
    });
  }

  var dbCatColors = { Relational: 'var(--c1)', NoSQL: 'var(--c2)', Cache: 'var(--warn)', Analytics: 'var(--c5)' };
  renderDonut('db-chart-category', toArr(db.ByCategory).map(function (c) {
    return { name: T(c.Category), count: c.Count || 0, color: dbCatColors[c.Category] };
  }));
  renderBars('db-chart-type',   toArr(db.ByType),         'Label',  'Count');
  renderBars('db-chart-region', toArr(db.ByLocation),     'Region', 'Count');
  renderBars('db-chart-cosmos', toArr(db.CosmosFamilies), 'Api',    'Count');
  renderBars('db-chart-redis',  toArr(db.RedisFamilies),  'Tier',   'Count');

  /* ════════════════════════ RELATIONAL DATABASES ════════════════════ */
  setHeader('rel-header', T('Relational Databases'),
    T('Relational database services across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(rel.TotalRelational || 0) + ' ' + T('resources') + '</span>');

  var relCounts = rel.Counts || {};
  var relTiles = document.getElementById('rel-tiles');
  if (relTiles) {
    [
      { label: T('SQL Database'),          value: fmt(relCounts.SqlDatabase || 0) },
      { label: T('SQL Managed Instance'),  value: fmt(relCounts.SqlManagedInstance || 0) },
      { label: T('SQL on VM'),             value: fmt(relCounts.SqlOnVm || 0) },
      { label: T('PostgreSQL Flexible'),   value: fmt(relCounts.PostgresFlexible || 0) },
      { label: T('MySQL Flexible'),        value: fmt(relCounts.MysqlFlexible || 0) },
      { label: T('Cosmos for PostgreSQL'), value: fmt(relCounts.CosmosPostgres || 0) }
    ].forEach(function (t) {
      relTiles.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + '</div>'));
    });
  }

  initDataTable({
    ids: { thead:'rel-thead', tbody:'rel-tbody', colgroup:'rel-colgroup',
           pager:'rel-pager', tags:'rel-active-filters', search:'rel-global-search' },
    pageSize: 15,
    emptyText: T('No relational resources match the current filters.'),
    data: toArr(rel.Services).map(function (r) {
      return {
        subscription: r.SubscriptionName || '—',
        rg:           r.ResourceGroup || '—',
        name:         r.Name || '—',
        type:         r.Type || '—',
        id:           r.Id || '',
        status:       r.Status || '',
        pricingTier:  r.PricingTier || '',
        maxStorageGB: r.MaxStorageGB || 0,
        storageGB:    r.StorageGB || 0,
        adminLogin:   r.AdminLogin || '',
        version:      r.Version || '',
        elasticPool:  r.ElasticPool || '',
        server:       r.Server || '',
        vcores:       r.VCores || 0,
        databaseCount: (r.DatabaseCount != null ? r.DatabaseCount : null),
        databases:    toArr(r.Databases),
        haMode:       r.HaMode || '',
        backupRetentionDays: (r.BackupRetentionDays != null ? r.BackupRetentionDays : null),
        nodeCount:    (r.NodeCount != null ? r.NodeCount : null),
        image:        r.Image || '',
        os:           r.Os || '',
        vmSize:       r.VmSize || '',
        sqlEdition:   r.SqlEdition || '',
        licenseType:  r.LicenseType || '',
        managementMode: r.ManagementMode || '',
        vnetIntegration: r.VnetIntegration || '',
        tags:         r.Tags || null
      };
    }),
    columns: [
      { key:'subscription', label:T('Subscription'),   width:200 },
      { key:'rg',           label:T('Resource Group'), width:180 },
      { key:'name',         label:T('Resource'),       width:210 },
      { key:'type',         label:T('Type'),           width:210 },
      { key:'_actions',     label:'',               width:110, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var t = row.type || '', pairs;
      if (t.indexOf('Managed Instance') !== -1) {
        pairs = [
          { label: T('Status'),       value: row.status },
          { label: T('Pricing tier'), value: row.pricingTier },
          { label: T('vCores'),       value: row.vcores ? fmt(row.vcores) : '' },
          { label: T('Databases'),    value: (row.databaseCount != null ? fmt(row.databaseCount) : '') },
          { label: T('Max storage'),  value: row.maxStorageGB ? fmt(row.maxStorageGB) + ' GB' : '' },
          { label: T('MI admin'),     value: row.adminLogin }
        ];
      } else if (t.indexOf('on Azure VM') !== -1) {
        pairs = [
          { label: T('Status (power)'), value: row.status },
          { label: T('OS'),             value: row.os },
          { label: T('VM size'),        value: row.vmSize },
          { label: T('SQL edition'),    value: row.sqlEdition },
          { label: T('License'),        value: row.licenseType },
          { label: T('Management'),     value: row.managementMode },
          { label: T('Image'),          value: row.image }
        ];
      } else if (t.indexOf('SQL Database') !== -1) {
        pairs = [
          { label: T('Status'),       value: row.status },
          { label: T('Pricing tier'), value: row.pricingTier },
          { label: T('Elastic pool'), value: row.elasticPool },
          { label: T('Server'),       value: row.server },
          { label: T('Max storage'),  value: row.maxStorageGB ? fmt(row.maxStorageGB) + ' GB' : '' }
        ];
      } else if (t.indexOf('PostgreSQL Flexible') !== -1) {
        pairs = [
          { label: T('Status'),            value: row.status },
          { label: T('Version'),           value: row.version },
          { label: T('Pricing tier'),      value: row.pricingTier },
          { label: T('Storage'),           value: row.storageGB ? fmt(row.storageGB) + ' GB' : '' },
          { label: T('Admin'),             value: row.adminLogin },
          { label: T('High availability'), value: row.haMode },
          { label: T('Backup retention'),  value: (row.backupRetentionDays != null ? row.backupRetentionDays + ' ' + T('days') : '') }
        ];
      } else if (t.indexOf('MySQL Flexible') !== -1) {
        pairs = [
          { label: T('Status'),       value: row.status },
          { label: T('Version'),      value: row.version },
          { label: T('Pricing tier'), value: row.pricingTier },
          { label: T('Storage'),      value: row.storageGB ? fmt(row.storageGB) + ' GB' : '' },
          { label: T('Admin'),        value: row.adminLogin }
        ];
      } else {  /* Cosmos DB for PostgreSQL */
        pairs = [
          { label: T('Status'),  value: row.status },
          { label: T('Version'), value: row.version },
          { label: T('Nodes'),   value: (row.nodeCount != null ? fmt(row.nodeCount) : '') }
        ];
      }
      if (row.vnetIntegration) pairs.push({ label: T('VNet integration'), value: row.vnetIntegration });
      var html = '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Details') + '</div>' +
          (kvGrid(pairs) || '<span class="tags-empty">' + T('No details available') + '</span>') + '</div>';
      if (t.indexOf('Managed Instance') !== -1) {
        var dbs = toArr(row.databases);
        var body = dbs.length
          ? '<div class="pill-row">' + dbs.map(function (dn) { return '<span class="pill">' + esc(dn) + '</span>'; }).join('') + '</div>'
          : '<span class="tags-empty">' + T('No databases') + '</span>';
        html += '<div class="res-detail-section"><div class="res-detail-label">' + T('Databases (') + dbs.length + ')</div>' + body + '</div>';
      }
      html += '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div><div class="res-tags">' + tagsHtml(row.tags) + '</div></div>' +
      '</div>';
      return html;
    }
  });

  /* ════════════════ NoSQL / CACHE / ANALYTICS / TABLE STORAGE ════════ */
  var ds = d.dataServices || {};
  function renderServicePage(cfg) {
    var data = cfg.data || {};
    setHeader(cfg.prefix + '-header', cfg.title, cfg.subtitle,
      '<span class="chip blue">' + fmt(data.Total || 0) + ' ' + T('resources') + '</span>');
    var tilesEl = document.getElementById(cfg.prefix + '-tiles');
    if (tilesEl) {
      (cfg.tiles || []).forEach(function (t) {
        tilesEl.appendChild(el('div', 'stat-tile',
          '<div class="stat-tile-label">' + t.label + '</div>' +
          '<div class="stat-tile-value">' + fmt(t.value || 0) + '</div>'));
      });
    }
    initDataTable({
      ids: { thead: cfg.prefix + '-thead', tbody: cfg.prefix + '-tbody', colgroup: cfg.prefix + '-colgroup',
             pager: cfg.prefix + '-pager', tags: cfg.prefix + '-active-filters', search: cfg.prefix + '-global-search' },
      pageSize: 15,
      emptyText: T('No resources match the current filters.'),
      data: toArr(data.Services).map(function (r) {
        return {
          subscription: r.SubscriptionName || '—',
          rg:           r.ResourceGroup || '—',
          name:         r.Name || '—',
          type:         r.Type || '—',
          id:           r.Id || '',
          details:      toArr(r.Details),
          tags:         r.Tags || null
        };
      }),
      columns: [
        { key:'subscription', label:T('Subscription'),   width:200 },
        { key:'rg',           label:T('Resource Group'), width:180 },
        { key:'name',         label:T('Resource'),       width:210 },
        { key:'type',         label:T('Type'),           width:210 },
        { key:'_actions',     label:'',               width:110, noFilter:true, render:function (r) { return portalLink(r.id); } }
      ],
      detail: function (row) {
        return '<div class="res-detail">' +
          '<div class="res-detail-section"><div class="res-detail-label">' + T('Details') + '</div>' +
            (kvGrid(toArr(row.details)) || '<span class="tags-empty">' + T('No details available') + '</span>') + '</div>' +
          '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
          '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div><div class="res-tags">' + tagsHtml(row.tags) + '</div></div>' +
        '</div>';
      }
    });
  }

  var nosqlC = (ds.NoSQL || {}).Counts || {};
  renderServicePage({ prefix: 'nosql', title: T('NoSQL Databases'),
    subtitle: T('NoSQL database services across all scanned subscriptions'), data: ds.NoSQL,
    tiles: [
      { label: T('Cosmos DB'),   value: nosqlC.CosmosDb || 0 },
      { label: T('Total NoSQL'), value: (ds.NoSQL || {}).Total || 0 }
    ] });

  var cacheC = (ds.Cache || {}).Counts || {};
  renderServicePage({ prefix: 'cache', title: T('Cache'),
    subtitle: T('In-memory cache services across all scanned subscriptions'), data: ds.Cache,
    tiles: [
      { label: T('Cache for Redis'),            value: cacheC.Redis || 0 },
      { label: T('Managed Redis (Enterprise)'), value: cacheC.RedisEnterprise || 0 },
      { label: T('Total Cache'),                value: (ds.Cache || {}).Total || 0 }
    ] });

  var anC = (ds.Analytics || {}).Counts || {};
  renderServicePage({ prefix: 'analytics', title: T('Analytics'),
    subtitle: T('Analytics and big-data services across all scanned subscriptions'), data: ds.Analytics,
    tiles: [
      { label: T('Synapse'),           value: anC.Synapse || 0 },
      { label: T('Data Explorer'),     value: anC.DataExplorer || 0 },
      { label: T('Databricks'),        value: anC.Databricks || 0 },
      { label: T('Analysis Services'), value: anC.AnalysisServices || 0 },
      { label: T('HDInsight'),         value: anC.HDInsight || 0 },
      { label: T('Total Analytics'),   value: (ds.Analytics || {}).Total || 0 }
    ] });

  renderServicePage({ prefix: 'table', title: T('Table Storage'),
    subtitle: T('Table-capable storage accounts across all scanned subscriptions'), data: ds.TableStorage,
    tiles: [
      { label: T('Table Storage accounts'), value: (ds.TableStorage || {}).Total || 0 }
    ] });

  /* ════════════════════════════ APPLICATIONS ════════════════════════ */
  var app = d.applications || {};
  setHeader('app-header', T('Application Services'),
    T('Application, container and integration services across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(app.TotalServices || 0) + ' ' + T('services') + '</span>' +
    '<span class="chip">' + fmt(app.DistinctTypes || 0) + ' ' + T('service types') + '</span>');

  var appTiles = document.getElementById('app-tiles');
  if (appTiles) {
    [
      { label: T('Total Services'),    value: fmt(app.TotalServices || 0) },
      { label: T('Web / App Service'), value: fmt(app.Web || 0) },
      { label: T('Functions & Logic'), value: fmt(app.Functions || 0) },
      { label: T('Containers'),        value: fmt(app.Containers || 0) },
      { label: T('API & Integration'), value: fmt(app.Integration || 0) },
      { label: T('AKS clusters'),      value: fmt(app.Aks || 0) }
    ].forEach(function (t) {
      appTiles.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + '</div>'));
    });
  }

  var appCatColors = { 'Web / App Service': 'var(--c1)', 'Functions & Logic': 'var(--c2)', 'Containers': 'var(--c5)', 'API & Integration': 'var(--warn)' };
  renderDonut('app-chart-category', toArr(app.ByCategory).map(function (c) {
    return { name: T(c.Category), count: c.Count || 0, color: appCatColors[c.Category] };
  }));
  renderBars('app-chart-type',   toArr(app.ByType),       'Label',   'Count');
  renderBars('app-chart-region', toArr(app.ByLocation),   'Region',  'Count');
  renderBars('app-chart-aks',    toArr(app.AksByVersion), 'Version', 'Count');
  renderBars('app-chart-plans',  toArr(app.PlansByTier),  'Tier',    'Count');

  /* ════════════════ APPLICATION SERVICES — per-category pages ════════ */
  var apps = d.applicationServices || {};
  var wC = (apps.Web || {}).Counts || {};
  renderServicePage({ prefix: 'webapps', title: T('Web / App Services'),
    subtitle: T('Web apps, plans and hosting across all scanned subscriptions'), data: apps.Web,
    tiles: [
      { label: T('Web App'),                value: wC.WebApp || 0 },
      { label: T('Web App for Containers'),  value: wC.WebAppContainers || 0 },
      { label: T('App Service Plan'),        value: wC.AppServicePlan || 0 },
      { label: T('App Service Env'),         value: wC.Ase || 0 },
      { label: T('Static Web App'),          value: wC.StaticWebApp || 0 },
      { label: T('Total'),                   value: (apps.Web || {}).Total || 0 }
    ] });

  var fC = (apps.Functions || {}).Counts || {};
  renderServicePage({ prefix: 'functions', title: T('Functions & Logic Apps'),
    subtitle: T('Function apps and logic apps across all scanned subscriptions'), data: apps.Functions,
    tiles: [
      { label: T('Function App'),            value: fC.FunctionApp || 0 },
      { label: T('Logic App (Standard)'),    value: fC.LogicStandard || 0 },
      { label: T('Logic App (Consumption)'), value: fC.LogicConsumption || 0 },
      { label: T('Total'),                   value: (apps.Functions || {}).Total || 0 }
    ] });

  var cC = (apps.Containers || {}).Counts || {};
  renderServicePage({ prefix: 'containers', title: T('Containers'),
    subtitle: T('Container services (excluding AKS) across all scanned subscriptions'), data: apps.Containers,
    tiles: [
      { label: T('Container Apps'),        value: cC.ContainerApps || 0 },
      { label: T('Container Apps Env'),    value: cC.ContainerAppsEnv || 0 },
      { label: T('Container Instances'),   value: cC.ContainerInstances || 0 },
      { label: T('Container Registry'),    value: cC.ContainerRegistry || 0 },
      { label: T('Service Fabric'),        value: cC.ServiceFabric || 0 },
      { label: T('Total'),                 value: (apps.Containers || {}).Total || 0 }
    ] });

  var iC = (apps.Integration || {}).Counts || {};
  renderServicePage({ prefix: 'integration', title: T('API & Integration'),
    subtitle: T('API and integration services across all scanned subscriptions'), data: apps.Integration,
    tiles: [
      { label: T('API Management'), value: iC.ApiManagement || 0 },
      { label: T('Total'),          value: (apps.Integration || {}).Total || 0 }
    ] });

  renderServicePage({ prefix: 'aks', title: T('AKS Clusters'),
    subtitle: T('Azure Kubernetes Service clusters across all scanned subscriptions'), data: apps.Aks,
    tiles: [
      { label: T('AKS clusters'), value: (apps.Aks || {}).Total || 0 }
    ] });

  /* ════════ NETWORK / OBSERVABILITY / GOVERNANCE / SECURITY overviews ═ */
  function renderOverviewPage(cfg) {
    var data = cfg.data || {};
    var cats = toArr(data.Categories);
    setHeader(cfg.prefix + '-header', cfg.title, cfg.subtitle,
      '<span class="chip blue">' + fmt(data.Total || 0) + ' ' + T('resources') + '</span>' +
      '<span class="chip">' + fmt(data.DistinctTypes || 0) + ' ' + T('types') + '</span>');
    var tilesEl = document.getElementById(cfg.prefix + '-tiles');
    if (tilesEl) {
      tilesEl.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + T('Total') + '</div><div class="stat-tile-value">' + fmt(data.Total || 0) + '</div>'));
      cats.forEach(function (c) {
        var ic = (cfg.icons && cfg.icons[c.Category]) || '•';
        tilesEl.appendChild(el('div', 'stat-tile',
          '<div class="stat-tile-label">' + ic + ' ' + esc(c.Category) + '</div><div class="stat-tile-value">' + fmt(c.Count || 0) + '</div>'));
      });
    }
    renderDonut(cfg.prefix + '-chart-category', cats.map(function (c) {
      return { name: T(c.Category), count: c.Count || 0, color: (cfg.colors && cfg.colors[c.Category]) };
    }));
    renderBars(cfg.prefix + '-chart-type',   toArr(data.ByType),     'Label',  'Count');
    renderBars(cfg.prefix + '-chart-region', toArr(data.ByLocation), 'Region', 'Count');
  }

  /* Network — custom overview (counts + IP usage + DNS + balancers) */
  var net = d.network || {};
  var nc = net.Counts || {};
  setHeader('network-header', T('Network'),
    T('Networking resources across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(nc.Vnet || 0) + ' ' + T('VNets') + '</span>' +
    '<span class="chip">' + fmt(nc.Subnets || 0) + ' ' + T('subnets') + '</span>');
  var netTilesEl = document.getElementById('network-tiles');
  if (netTilesEl) {
    [
      { label: T('VNets'),               value: nc.Vnet },
      { label: T('Subnets'),             value: nc.Subnets },
      { label: T('Peerings'),            value: nc.Peerings },
      { label: T('Gateways'),            value: nc.Gateways },
      { label: T('ExpressRoute'),        value: nc.ExpressRoute },
      { label: T('Private Endpoints'),   value: nc.PrivateEndpoints },
      { label: T('Application Gateway'),  value: nc.AppGateway },
      { label: T('Front Door'),          value: nc.FrontDoor },
      { label: T('Traffic Manager'),     value: nc.TrafficManager },
      { label: T('Load Balancer'),       value: nc.LoadBalancer },
      { label: T('Azure Firewall'),      value: nc.AzureFirewall },
      { label: T('NSG'),                 value: nc.Nsg },
      { label: T('Public IP'),           value: nc.PublicIp },
      { label: T('Route Tables'),        value: nc.RouteTables },
      { label: T('DDoS Protection'),     value: nc.DdosPlans }
    ].forEach(function (t) {
      netTilesEl.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + fmt(t.value || 0) + '</div>'));
    });
  }
  var ipu = net.IpUsage || {};
  renderDonut('network-chart-ip', [
    { name: T('Occupied (used + reserved)'), count: ipu.Occupied || 0, color: 'var(--warn)' },
    { name: T('Free'), count: ipu.Free || 0, color: 'var(--good)' }
  ], null, (ipu.PercentUsed != null ? ipu.PercentUsed : 0) + '%');
  var ndns = net.Dns || {};
  renderDonut('network-chart-dns', [
    { name: T('Public zones'),  count: ndns.Public || 0,  color: 'var(--c1)' },
    { name: T('Private zones'), count: ndns.Private || 0, color: 'var(--c2)' }
  ]);
  renderBars('network-chart-balancers', toArr(net.Balancers), 'Type', 'Count');

  /* Observability — monitoring coverage dashboard (coverage sourced from d.diagnosticSettings) */
  var obs = d.observability || {};
  var oCounts = obs.Counts || {};
  var diag = d.diagnosticSettings || {};
  var dc = diag.Summary || {}, amaC = obs.AmaCoverage || {}, aiC = obs.AppInsightsCoverage || {};
  function pctTxt(v) { return (v === null || v === undefined) ? '—' : v + '%'; }
  setHeader('obs-header', T('Observability'),
    T('Monitoring, logging and alerting coverage across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(obs.Total || 0) + ' ' + T('resources') + '</span>');

  var obsKpis = document.getElementById('obs-kpis');
  if (obsKpis) {
    [
      { label: T('Diag Settings Coverage'), value: pctTxt(dc.Percent), sub: fmt(dc.Enabled || 0) + ' / ' + fmt(dc.Evaluated || 0) + ' ' + T('resources') },
      { label: T('Subscriptions Evaluated'), value: fmt(obs.SubscriptionsEvaluated || 0), sub: T('in this report') },
      { label: T('Log Analytics Workspaces'), value: fmt(obs.Workspaces || 0), sub: T('log destinations') },
      { label: T('VM / Arc with AMA'), value: pctTxt(amaC.Percent), sub: fmt(amaC.WithAma || 0) + ' / ' + fmt(amaC.Machines || 0) + ' ' + T('machines') },
      { label: T('App Insights Coverage'), value: pctTxt(aiC.Percent), sub: fmt(aiC.Covered || 0) + ' / ' + fmt(aiC.Apps || 0) + ' ' + T('apps') }
    ].forEach(function (t) {
      obsKpis.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + '</div>' +
        '<div class="stat-tile-sub">' + t.sub + '</div>'));
    });
  }

  /* Coverage by subscription — custom % bars with threshold colors */
  (function () {
    var wrap = document.getElementById('obs-chart-cov-sub');
    if (!wrap) return;
    var rows = toArr(diag.CoverageBySubscription).slice(0, 8);
    if (!rows.length) { wrap.innerHTML = '<div class="empty-state">' + T('No diagnosable resources found.') + '</div>'; return; }
    wrap.innerHTML = rows.map(function (r) {
      var p = (r.Percent === null || r.Percent === undefined) ? 0 : r.Percent;
      var color = p >= 80 ? 'var(--good)' : (p >= 50 ? 'var(--warn)' : 'var(--bad)');
      return '<div class="bar-item">' +
        '<span class="bar-label" title="' + esc(r.Subscription) + '">' + esc(r.Subscription) + '</span>' +
        '<div class="bar-track"><div class="bar-fill" style="width:' + p + '%;background:' + color + '"></div></div>' +
        '<span class="bar-count">' + p + '%</span></div>';
    }).join('');
  })();

  renderBars('obs-chart-nodiag', toArr(diag.TopTypesWithoutDiag), 'Type', 'Count');

  var obsTiles = document.getElementById('obs-tiles');
  if (obsTiles) {
    [
      { label: T('Application Insights'), value: oCounts.AppInsights },
      { label: T('Data Collection Rules'), value: oCounts.DataCollectionRules },
      { label: T('Data Collection Endpoints'), value: oCounts.DataCollectionEndpoints },
      { label: T('Action Groups'), value: oCounts.ActionGroups },
      { label: T('Alert Rules'), value: oCounts.AlertRules },
      { label: T('Workbooks'), value: oCounts.Workbooks },
      { label: T('Dashboards'), value: oCounts.Dashboards },
      { label: T('Managed Grafana'), value: oCounts.Grafana },
      { label: T('Automation Accounts'), value: oCounts.AutomationAccounts }
    ].forEach(function (t) {
      obsTiles.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + fmt(t.value || 0) + '</div>'));
    });
  }

  /* ════════════════════════ DIAGNOSTIC SETTINGS ═════════════════════ */
  var diagSum = diag.Summary || {};
  setHeader('diag-header', T('Diagnostic Settings'),
    T('Per-resource diagnostic settings, destinations and log/metric categories'),
    '<span class="chip blue">' + fmt(diagSum.Evaluated || 0) + ' ' + T('evaluated') + '</span>' +
    '<span class="chip good">' + fmt(diagSum.Enabled || 0) + ' ' + T('enabled') + '</span>');
  var diagCards = document.getElementById('diag-cards');
  if (diagCards) {
    var diagCov = (diagSum.Percent === null || diagSum.Percent === undefined) ? '—' : diagSum.Percent + '%';
    [
      { label: T('Total Azure Resources'),  value: fmt(diagSum.TotalResources || 0), sub: T('all resource types') },
      { label: T('Diagnosable Resources'),  value: fmt(diagSum.Evaluated || 0),      sub: T('support diag settings') },
      { label: T('With Diagnostic Settings'), value: fmt(diagSum.Enabled || 0),       sub: T('forwarding logs/metrics') },
      { label: T('Coverage'),               value: diagCov,                          sub: fmt(diagSum.Enabled || 0) + ' / ' + fmt(diagSum.Evaluated || 0) }
    ].forEach(function (t) {
      diagCards.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + '</div>' +
        '<div class="stat-tile-sub">' + t.sub + '</div>'));
    });
  }
  function diagPill(v) {
    var on = v === 'Enabled';
    return '<span class="status-pill"><span class="status-dot ' + (on ? 'ok' : 'bad') + '"></span>' + esc(v) + '</span>';
  }
  function catPills(arr, on) {
    arr = toArr(arr);
    if (!arr.length) return '';
    return arr.map(function (c) { return '<span class="cat-pill ' + (on ? 'on' : 'off') + '">' + esc(c) + '</span>'; }).join('');
  }
  initDataTable({
    ids: { thead:'diag-thead', tbody:'diag-tbody', colgroup:'diag-colgroup',
           pager:'diag-pager', tags:'diag-active-filters', search:'diag-global-search' },
    pageSize: 15,
    emptyText: T('No resources match the current filters.'),
    data: toArr(diag.Resources).map(function (r) {
      return {
        subscription: r.SubscriptionName || '—',
        rg:           r.ResourceGroup || '—',
        name:         r.Name || '—',
        type:         r.Type || '—',
        enabled:      r.Enabled ? T('Enabled') : T('Not configured'),
        destinations: toArr(r.Destinations).join(', ') || '—',
        id:           r.Id || '',
        tags:         r.Tags || null,
        settings:     toArr(r.Settings)
      };
    }),
    columns: [
      { key:'subscription', label:T('Subscription'),   width:170 },
      { key:'rg',           label:T('Resource Group'), width:160 },
      { key:'name',         label:T('Resource'),       width:190 },
      { key:'type',         label:T('Type'),           width:170, render:function (r) { return monoCell(r.type); } },
      { key:'enabled',      label:T('Diag Settings'),  width:140, render:function (r) { return diagPill(r.enabled); } },
      { key:'destinations', label:T('Destinations'),   width:180 },
      { key:'_actions',     label:'',               width:104, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var settings = toArr(row.settings);
      var setHtml = settings.length
        ? settings.map(function (s) {
            var dests = [];
            if (s.LogAnalytics) dests.push('<div class="kv"><span class="kv-k">' + T('Log Analytics') + '</span><span class="kv-v">' + esc(s.LogAnalytics) + '</span></div>');
            if (s.Storage)      dests.push('<div class="kv"><span class="kv-k">' + T('Storage') + '</span><span class="kv-v">' + esc(s.Storage) + '</span></div>');
            if (s.EventHub)     dests.push('<div class="kv"><span class="kv-k">' + T('Event Hub') + '</span><span class="kv-v">' + esc(s.EventHub) + '</span></div>');
            if (s.ThirdParty)   dests.push('<div class="kv"><span class="kv-k">' + T('Third-party') + '</span><span class="kv-v">' + esc(s.ThirdParty) + '</span></div>');
            var destHtml = dests.length ? '<div class="kv-grid">' + dests.join('') + '</div>' : '<span class="cell-muted">' + T('No destination') + '</span>';
            var logsHtml = (catPills(s.LogsEnabled, true) + catPills(s.LogsDisabled, false)) || '<span class="cell-muted">—</span>';
            var metHtml  = (catPills(s.MetricsEnabled, true) + catPills(s.MetricsDisabled, false)) || '<span class="cell-muted">—</span>';
            return '<div class="diag-setting">' +
              '<div class="diag-setting-name">&#9881; ' + esc(s.Name) + '</div>' + destHtml +
              '<div class="diag-cats"><span class="diag-cats-label">' + T('Logs') + '</span><span>' + logsHtml + '</span></div>' +
              '<div class="diag-cats"><span class="diag-cats-label">' + T('Metrics') + '</span><span>' + metHtml + '</span></div>' +
            '</div>';
          }).join('')
        : '<span class="tags-empty">' + T('No diagnostic settings configured for this resource.') + '</span>';
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Diagnostic settings (') + settings.length + ')</div>' + setHtml + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div><div class="res-tags">' + tagsHtml(row.tags) + '</div></div>' +
      '</div>';
    }
  });

  /* ════════════════════ AMA & DATA COLLECTION (DCR/DCE) ══════════════ */
  var dcData = d.dataCollection || {};
  var dcCounts = dcData.Counts || {};
  setHeader('dcr-header', T('AMA & Data Collection'),
    T('Azure Monitor Agent, Data Collection Rules, associations and endpoints'),
    '<span class="chip blue">' + fmt(dcCounts.Dcr || 0) + ' ' + T('DCRs') + '</span>' +
    '<span class="chip good">' + fmt(dcCounts.MachinesWithAma || 0) + ' / ' + fmt(dcCounts.Machines || 0) + ' ' + T('with AMA') + '</span>');
  var dcCards = document.getElementById('dcr-cards');
  if (dcCards) {
    [
      { label: T('Data Collection Rules'),     value: fmt(dcCounts.Dcr || 0),             sub: T('DCRs') },
      { label: T('Data Collection Endpoints'), value: fmt(dcCounts.Dce || 0),             sub: T('DCEs') },
      { label: T('Machines'),                  value: fmt(dcCounts.Machines || 0),        sub: T('VM + Arc') },
      { label: T('Machines with AMA'),         value: fmt(dcCounts.MachinesWithAma || 0), sub: T('agent installed') },
      { label: T('DCR Associations'),          value: fmt(dcCounts.Associations || 0),    sub: T('machine ↔ DCR') }
    ].forEach(function (t) {
      dcCards.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + '</div>' +
        '<div class="stat-tile-sub">' + t.sub + '</div>'));
    });
  }

  /* VM | DCR | Destination flow diagram — filterable, zoomable, pannable */
  (function () {
    var wrap = document.getElementById('dcr-graph');
    if (!wrap) return;
    var g = dcData.Graph || {};
    var vms = toArr(g.Vms), dcrs = toArr(g.Dcrs), dests = toArr(g.Dests);
    var vmDcr = toArr(g.VmDcrEdges), dcrDest = toArr(g.DcrDestEdges);
    if (!dcrs.length) { wrap.innerHTML = '<div class="empty-state">' + T('No Data Collection Rules to display.') + '</div>'; return; }

    var selSub = new Set(), selRg = new Set(), selMachine = new Set(), selDcr = new Set(), scale = 1;
    function distVm(key) { var s = {}; vms.forEach(function (n) { s[n[key] || '—'] = true; }); return Object.keys(s).sort(); }
    function distDcr() { var s = {}; dcrs.forEach(function (n) { s[n.name] = true; }); return Object.keys(s).sort(); }
    /* Subscription / Resource Group / Machine narrow the VM column; the DCR
       filter narrows the DCR column. DCRs are no longer filtered by VM sub/RG
       (they often live in a central monitoring RG). */
    function passVm(n) {
      if (selSub.size && !selSub.has(n.sub || '—')) return false;
      if (selRg.size && !selRg.has(n.rg || '—')) return false;
      if (selMachine.size && !selMachine.has(n.name)) return false;
      return true;
    }
    function link(x1, y1, x2, y2, color) {
      var mx = (x1 + x2) / 2;
      return '<path d="M' + x1 + ' ' + y1 + ' C' + mx + ' ' + y1 + ' ' + mx + ' ' + y2 + ' ' + x2 + ' ' + y2 + '" fill="none" stroke="' + color + '" stroke-width="1.3"/>';
    }
    function applyZoom() {
      var svg = document.getElementById('dcr-graph-svg'); if (!svg) return;
      var w = +svg.getAttribute('data-w'), h = +svg.getAttribute('data-h');
      svg.setAttribute('width', Math.round(w * scale)); svg.setAttribute('height', Math.round(h * scale));
      var lbl = document.getElementById('dcr-zoom-label'); if (lbl) lbl.textContent = Math.round(scale * 100) + '%';
    }
    function draw() {
      var anyVmFilter = selSub.size || selRg.size || selMachine.size;
      var vmCand = vms.filter(passVm);
      var vmCandSet = {}; vmCand.forEach(function (n) { vmCandSet[n.id] = true; });
      var dcrCand = selDcr.size ? dcrs.filter(function (n) { return selDcr.has(n.name); }) : dcrs;
      var dcrCandSet = {}; dcrCand.forEach(function (n) { dcrCandSet[n.id] = true; });
      var e1c = vmDcr.filter(function (e) { return vmCandSet[e.From] && dcrCandSet[e.To]; });
      var dcrConn = {}; e1c.forEach(function (e) { dcrConn[e.To] = true; });
      /* when narrowing by VM, show only DCRs tied to the chosen machines;
         otherwise show all candidate DCRs (incl. orphans, to expose DCR→Dest) */
      var dcrShown = anyVmFilter ? dcrCand.filter(function (n) { return dcrConn[n.id]; }) : dcrCand;
      var dcrIdx = {}; dcrShown.forEach(function (n) { dcrIdx[n.id] = true; });
      var e1 = e1c.filter(function (e) { return dcrIdx[e.To]; });
      var vmKeep = {}; e1.forEach(function (e) { vmKeep[e.From] = true; });
      var vmShown = vmCand.filter(function (n) { return vmKeep[n.id]; });
      var e2 = dcrDest.filter(function (e) { return dcrIdx[e.From]; });
      var destKeep = {}; e2.forEach(function (e) { destKeep[e.To] = true; });
      var destShown = dests.filter(function (n) { return destKeep[n.id]; });

      if (!dcrShown.length) { wrap.innerHTML = '<div class="empty-state">' + T('No DCRs match the current filters.') + '</div>'; return; }

      var NODE_W = 210, NODE_H = 34, GAPY = 14, COLGAP = 130, TOP = 34;
      var col1 = 12, col2 = col1 + NODE_W + COLGAP, col3 = col2 + NODE_W + COLGAP;
      var rows = Math.max(vmShown.length, dcrShown.length, destShown.length, 1);
      var H = TOP + rows * (NODE_H + GAPY) + 12, W = col3 + NODE_W + 12;
      function colY(i) { return TOP + i * (NODE_H + GAPY); }
      var posV = {}, posD = {}, posT = {};
      vmShown.forEach(function (n, i) { n._y = colY(i); posV[n.id] = n; });
      dcrShown.forEach(function (n, i) { n._y = colY(i); posD[n.id] = n; });
      destShown.forEach(function (n, i) { n._y = colY(i); posT[n.id] = n; });

      var edgeSvg = e1.map(function (e) { var a = posV[e.From], b = posD[e.To]; return (a && b) ? link(col1 + NODE_W, a._y + NODE_H / 2, col2, b._y + NODE_H / 2, 'var(--line)') : ''; }).join('')
        + e2.filter(function (e) { return posT[e.To]; }).map(function (e) { var a = posD[e.From], b = posT[e.To]; return (a && b) ? link(col2 + NODE_W, a._y + NODE_H / 2, col3, b._y + NODE_H / 2, 'var(--line)') : ''; }).join('');
      function node(n, x, fill, stroke) {
        var nm = n.name.length > 27 ? n.name.slice(0, 26) + '…' : n.name;
        return '<g><rect x="' + x + '" y="' + n._y + '" width="' + NODE_W + '" height="' + NODE_H + '" rx="8" fill="' + fill + '" stroke="' + stroke + '" stroke-width="1.3"/>' +
          '<text x="' + (x + 12) + '" y="' + (n._y + NODE_H / 2 + 4) + '" font-family="Poppins, Segoe UI, system-ui, sans-serif" font-size="11.5" fill="var(--text)">' + esc(nm) + '</text>' +
          '<title>' + esc(n.name) + '</title></g>';
      }
      var nodeSvg = vmShown.map(function (n) { return node(n, col1, 'var(--c1-bg)', 'var(--c1)'); }).join('')
        + dcrShown.map(function (n) { return node(n, col2, 'var(--c2-bg)', 'var(--c2)'); }).join('')
        + destShown.map(function (n) { return node(n, col3, 'var(--c3-bg)', 'var(--good)'); }).join('');
      var heads = '<text x="' + col1 + '" y="18" font-size="11" font-weight="700" fill="var(--c1)">' + T('VM / Machine') + '</text>' +
        '<text x="' + col2 + '" y="18" font-size="11" font-weight="700" fill="var(--c2)">' + T('Data Collection Rule') + '</text>' +
        '<text x="' + col3 + '" y="18" font-size="11" font-weight="700" fill="var(--good)">' + T('Destination') + '</text>';
      wrap.innerHTML = '<svg id="dcr-graph-svg" data-w="' + W + '" data-h="' + H + '" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' + W + ' ' + H + '" width="' + W + '" height="' + H + '">' + heads + edgeSvg + nodeSvg + '</svg>';
      applyZoom();
    }
    function bind(id, fn) { var b = document.getElementById(id); if (b) b.onclick = fn; }
    bind('dcr-zoom-in', function () { scale = Math.min(3, +(scale + 0.2).toFixed(2)); applyZoom(); });
    bind('dcr-zoom-out', function () { scale = Math.max(0.3, +(scale - 0.2).toFixed(2)); applyZoom(); });
    bind('dcr-zoom-reset', function () { scale = 1; applyZoom(); });
    bind('dcr-download', function () { var svg = document.getElementById('dcr-graph-svg'); if (svg) aerDownloadPng(svg, +svg.getAttribute('data-w'), +svg.getAttribute('data-h'), 'ama-dcr-diagram.png'); });

    (function () {
      var down = false, sx, sy, sl, st;
      wrap.addEventListener('mousedown', function (e) { if (e.button !== 0) return; down = true; wrap.classList.add('panning'); sx = e.clientX; sy = e.clientY; sl = wrap.scrollLeft; st = wrap.scrollTop; e.preventDefault(); });
      window.addEventListener('mousemove', function (e) { if (!down) return; wrap.scrollLeft = sl - (e.clientX - sx); wrap.scrollTop = st - (e.clientY - sy); });
      window.addEventListener('mouseup', function () { if (down) { down = false; wrap.classList.remove('panning'); } });
    })();

    function renderTags() {
      var tagsEl = document.getElementById('dcr-filter-tags'); if (!tagsEl) return;
      var parts = [];
      if (selSub.size) parts.push('Sub: ' + selSub.size);
      if (selRg.size) parts.push('RG: ' + selRg.size);
      if (selMachine.size) parts.push('Machine: ' + selMachine.size);
      if (selDcr.size) parts.push('DCR: ' + selDcr.size);
      tagsEl.innerHTML = parts.length
        ? parts.map(function (p) { return '<span class="filter-tag">' + esc(p) + '</span>'; }).join('') + '<button class="filter-clear-all" id="dcr-clear-all">' + T('Clear all') + '</button>'
        : '';
      var c = document.getElementById('dcr-clear-all');
      if (c) c.addEventListener('click', function () {
        selSub.clear(); selRg.clear(); selMachine.clear(); selDcr.clear();
        ['dcr-f-sub', 'dcr-f-rg', 'dcr-f-machine', 'dcr-f-dcr'].forEach(function (id) { var b = document.getElementById(id); if (b) b.classList.remove('active'); });
        renderTags(); draw();
      });
    }
    function setupFilter(btnId, values, sel) {
      var btn = document.getElementById(btnId); if (!btn) return;
      var dd = el('div', 'filter-dropdown'); document.body.appendChild(dd);
      /* Build the shell ONCE; only the list is repainted on input so the search
         box keeps focus (rebuilding innerHTML on each keystroke dropped focus). */
      dd.innerHTML = '<div class="filter-dd-search"><input type="text" placeholder="' + T('Search...') + '" class="gq"/></div>' +
        '<div class="filter-dd-actions"><button class="filter-dd-action" data-a="all">' + T('Select all') + '</button><button class="filter-dd-action" data-a="clear">' + T('Clear') + '</button></div>' +
        '<div class="filter-dd-list"></div>';
      var listEl = dd.querySelector('.filter-dd-list');
      var sq = dd.querySelector('.gq');
      function paintList() {
        var q = (sq.value || '').toLowerCase();
        var shown = values.filter(function (v) { return v.toLowerCase().indexOf(q) !== -1; });
        listEl.innerHTML = shown.length ? shown.map(function (v) {
          return '<label class="filter-dd-item"><input type="checkbox" value="' + esc(v) + '" ' + (sel.has(v) ? 'checked' : '') + '/>' +
            '<span class="filter-dd-item-label" title="' + esc(v) + '">' + esc(v) + '</span></label>';
        }).join('') : '<div class="filter-dd-empty">' + T('No matches') + '</div>';
        listEl.querySelectorAll('input[type=checkbox]').forEach(function (cb) {
          cb.addEventListener('change', function () { if (cb.checked) sel.add(cb.value); else sel.delete(cb.value); btn.classList.toggle('active', sel.size > 0); renderTags(); draw(); });
        });
      }
      sq.addEventListener('input', paintList);
      dd.querySelector('[data-a=all]').addEventListener('click', function () {
        var q = (sq.value || '').toLowerCase();
        values.filter(function (v) { return v.toLowerCase().indexOf(q) !== -1; }).forEach(function (v) { sel.add(v); });
        btn.classList.toggle('active', sel.size > 0); renderTags(); draw(); paintList();
      });
      dd.querySelector('[data-a=clear]').addEventListener('click', function () { sel.clear(); btn.classList.remove('active'); renderTags(); draw(); paintList(); });
      btn.addEventListener('click', function (e) {
        e.stopPropagation();
        if (dd.classList.contains('open')) { dd.classList.remove('open'); return; }
        paintList();
        var r = btn.getBoundingClientRect();
        dd.style.top = (r.bottom + 4) + 'px'; dd.style.left = (r.left) + 'px';
        dd.classList.add('open'); sq.focus();
      });
      document.addEventListener('click', function (e) { if (dd.classList.contains('open') && !dd.contains(e.target) && e.target !== btn) dd.classList.remove('open'); });
    }
    setupFilter('dcr-f-sub', distVm('sub'), selSub);
    setupFilter('dcr-f-rg', distVm('rg'), selRg);
    setupFilter('dcr-f-machine', distVm('name'), selMachine);
    setupFilter('dcr-f-dcr', distDcr(), selDcr);
    draw();
  })();

  /* DCR table */
  function destPills(arr) {
    arr = toArr(arr);
    if (!arr.length) return '<span class="cell-muted">—</span>';
    return arr.map(function (dst) { return '<span class="cat-pill on">' + esc(dst.Type) + ': ' + esc(dst.Name) + '</span>'; }).join('');
  }
  initDataTable({
    ids: { thead:'dcrtab-thead', tbody:'dcrtab-tbody', colgroup:'dcrtab-colgroup', pager:'dcrtab-pager', tags:'dcrtab-active-filters', search:'dcrtab-global-search' },
    pageSize: 15, emptyText: T('No Data Collection Rules match the current filters.'),
    data: toArr(dcData.Dcrs).map(function (r) {
      return {
        subscription: r.SubscriptionName || '—', rg: r.ResourceGroup || '—', name: r.Name || '—',
        kind: r.Kind || '—', region: r.Location || '—',
        destinations: toArr(r.Destinations).map(function (x) { return x.Type; }).filter(function (v, i, a) { return a.indexOf(v) === i; }).join(', ') || '—',
        machines: (r.MachineCount != null ? r.MachineCount : 0),
        id: r.Id || '', tags: r.Tags || null,
        destObjs: toArr(r.Destinations), streams: toArr(r.Streams), dsKinds: toArr(r.DataSourceKinds)
      };
    }),
    columns: [
      { key:'subscription', label:T('Subscription'),   width:170 },
      { key:'rg',           label:T('Resource Group'), width:160 },
      { key:'name',         label:T('Resource'),       width:200 },
      { key:'kind',         label:T('Kind'),           width:90 },
      { key:'destinations', label:T('Destinations'),   width:170 },
      { key:'machines',     label:T('Machines'),       width:90, render:function (r) { return fmt(r.machines); } },
      { key:'_actions',     label:'',               width:104, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var streams = toArr(row.streams), dsk = toArr(row.dsKinds);
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Destinations') + '</div>' + destPills(row.destObjs) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Data sources') + '</div>' + (dsk.length ? dsk.map(function (k) { return '<span class="cat-pill off">' + esc(k) + '</span>'; }).join('') : '<span class="cell-muted">—</span>') + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Streams') + '</div>' + (streams.length ? streams.map(function (s) { return '<span class="cat-pill off">' + esc(s) + '</span>'; }).join('') : '<span class="cell-muted">—</span>') + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div><div class="res-tags">' + tagsHtml(row.tags) + '</div></div>' +
      '</div>';
    }
  });

  /* Machines & AMA table */
  function amaPill(installed, ver) {
    return '<span class="status-pill"><span class="status-dot ' + (installed ? 'ok' : 'bad') + '"></span>' + (installed ? (T('Installed') + (ver ? ' ' + esc(ver) : '')) : T('Not installed')) + '</span>';
  }
  initDataTable({
    ids: { thead:'ama-thead', tbody:'ama-tbody', colgroup:'ama-colgroup', pager:'ama-pager', tags:'ama-active-filters', search:'ama-global-search' },
    pageSize: 15, emptyText: T('No machines match the current filters.'),
    data: toArr(dcData.Machines).map(function (r) {
      return {
        name: r.Name || '—', kind: r.Kind || '—', subscription: r.SubscriptionName || '—', rg: r.ResourceGroup || '—',
        region: r.Location || '—', ama: r.AmaInstalled ? T('Installed') : T('Not installed'), amaVer: r.AmaVersion || '',
        dcrs: toArr(r.Dcrs).join(', ') || '—', dces: toArr(r.Dces).join(', ') || '—',
        id: r.Id || '', dcrList: toArr(r.Dcrs), dceList: toArr(r.Dces), amaInstalled: !!r.AmaInstalled
      };
    }),
    columns: [
      { key:'name',         label:T('Machine'),        width:180 },
      { key:'kind',         label:T('Type'),           width:80 },
      { key:'subscription', label:T('Subscription'),   width:160 },
      { key:'rg',           label:T('Resource Group'), width:150 },
      { key:'region',       label:T('Region'),         width:100, hidden:true },
      { key:'ama',          label:T('AMA'),            width:150, render:function (r) { return amaPill(r.amaInstalled, r.amaVer); } },
      { key:'dcrs',         label:T('DCRs'),           width:180 },
      { key:'_actions',     label:'',               width:104, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var dcrs = toArr(row.dcrList), dces = toArr(row.dceList);
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Associated DCRs (') + dcrs.length + ')</div>' + (dcrs.length ? dcrs.map(function (n) { return '<span class="cat-pill on">' + esc(n) + '</span>'; }).join('') : '<span class="cell-muted">' + T('None') + '</span>') + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Associated DCEs (') + dces.length + ')</div>' + (dces.length ? dces.map(function (n) { return '<span class="cat-pill off">' + esc(n) + '</span>'; }).join('') : '<span class="cell-muted">' + T('None') + '</span>') + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Azure Monitor Agent') + '</div>' + amaPill(row.amaInstalled, row.amaVer) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
      '</div>';
    }
  });

  /* DCE table */
  initDataTable({
    ids: { thead:'dce-thead', tbody:'dce-tbody', colgroup:'dce-colgroup', pager:'dce-pager', tags:'dce-active-filters', search:'dce-global-search' },
    pageSize: 10, emptyText: T('No Data Collection Endpoints found.'),
    data: toArr(dcData.Dces).map(function (r) {
      return { subscription: r.SubscriptionName || '—', rg: r.ResourceGroup || '—', name: r.Name || '—', region: r.Location || '—', id: r.Id || '', tags: r.Tags || null };
    }),
    columns: [
      { key:'subscription', label:T('Subscription'),   width:200 },
      { key:'rg',           label:T('Resource Group'), width:180 },
      { key:'name',         label:T('Resource'),       width:220 },
      { key:'region',       label:T('Region'),         width:120 },
      { key:'_actions',     label:'',               width:104, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div><div class="res-tags">' + tagsHtml(row.tags) + '</div></div>' +
      '</div>';
    }
  });

  /* ════════════════════ OBSERVABILITY INVENTORY ═════════════════════ */
  var obsInv = d.obsInventory || {};
  var obsInvC = obsInv.Counts || {};
  setHeader('obsinv-header', T('Observability Inventory'),
    T('Log Analytics workspaces and Application Insights across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(obsInvC.AppInsights || 0) + ' ' + T('App Insights') + '</span>' +
    '<span class="chip">' + fmt(obsInvC.Workspaces || 0) + ' ' + T('Log Analytics workspaces') + '</span>');
  function ynPill(v) {
    return '<span class="status-pill"><span class="status-dot ' + (v ? 'ok' : '') + '"></span>' + (v ? T('Yes') : T('No')) + '</span>';
  }
  initDataTable({
    ids: { thead:'obsinv-thead', tbody:'obsinv-tbody', colgroup:'obsinv-colgroup', pager:'obsinv-pager', tags:'obsinv-active-filters', search:'obsinv-global-search' },
    pageSize: 15, emptyText: T('No Log Analytics workspaces match the current filters.'),
    data: toArr(obsInv.Workspaces).map(function (r) {
      return {
        subscription: r.SubscriptionName || '—', rg: r.ResourceGroup || '—', name: r.Name || '—',
        usedByAi: r.UsedByAppInsights ? T('Yes') : T('No'), retention: (r.Retention != null ? r.Retention : 0),
        sku: r.Sku || '—', quota: (r.DailyQuotaGb != null ? r.DailyQuotaGb : null),
        exportStorage: r.ExportToStorage ? T('Yes') : T('No'), region: r.Location || '—',
        ingestion: r.IngestionAccess || '', id: r.Id || '', tags: r.Tags || null,
        usedByAiB: !!r.UsedByAppInsights, exportB: !!r.ExportToStorage
      };
    }),
    columns: [
      { key:'subscription', label:T('Subscription'),      width:170 },
      { key:'rg',           label:T('Resource Group'),    width:160 },
      { key:'name',         label:T('Workspace'),         width:190 },
      { key:'usedByAi',     label:T('Used by App Insights'), width:150, render:function (r) { return ynPill(r.usedByAiB); } },
      { key:'retention',    label:T('Retention'),         width:110, render:function (r) { return r.retention ? fmt(r.retention) + ' ' + T('days') : '<span class="cell-muted">—</span>'; } },
      { key:'exportStorage',label:T('Export to Storage'), width:140, render:function (r) { return ynPill(r.exportB); } },
      { key:'sku',          label:T('SKU'),               width:130, hidden:true, render:function (r) { return monoCell(r.sku); } },
      { key:'quota',        label:T('Daily quota'),       width:120, hidden:true, render:function (r) { return r.quota != null ? fmt(r.quota) + ' GB' : T('Unlimited'); } },
      { key:'_actions',     label:'',                  width:104, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var pairs = [
        { label:T('SKU'),                value: row.sku },
        { label:T('Retention'),          value: row.retention ? row.retention + ' ' + T('days') : '' },
        { label:T('Daily quota'),        value: (row.quota != null ? row.quota + ' GB' : T('Unlimited')) },
        { label:T('Used by App Insights'), value: row.usedByAi },
        { label:T('Export to storage'),  value: row.exportStorage },
        { label:T('Ingestion access'),   value: row.ingestion },
        { label:T('Region'),             value: row.region }
      ];
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Details') + '</div>' + (kvGrid(pairs) || '<span class="tags-empty">' + T('No details') + '</span>') + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div><div class="res-tags">' + tagsHtml(row.tags) + '</div></div>' +
      '</div>';
    }
  });

  /* ════════════════════════════ POLICY ══════════════════════════════ */
  var pol = d.policy || {};
  var polC = pol.Compliance || {}, polA = pol.Assignments || {};
  var polPct = (polC.OverallPercent == null) ? '—' : polC.OverallPercent + '%';
  setHeader('policy-header', T('Policy'),
    T('Azure Policy compliance and assignments across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(polA.Total || 0) + ' ' + T('assignments') + '</span>' +
    '<span class="chip ' + ((polC.OverallPercent != null && polC.OverallPercent >= 80) ? 'good' : 'warn') + '">' + polPct + ' ' + T('compliant') + '</span>');
  var polCards = document.getElementById('policy-cards');
  if (polCards) {
    [
      { label: T('Overall Compliance'),     value: polPct,                           sub: fmt(polC.Compliant || 0) + ' / ' + fmt(polC.Evaluated || 0) + ' ' + T('evaluated') },
      { label: T('Compliant'),              value: fmt(polC.Compliant || 0),         sub: T('policy states') },
      { label: T('Non-compliant'),          value: fmt(polC.NonCompliant || 0),      sub: T('policy states') },
      { label: T('Initiative Assignments'), value: fmt(polA.Initiative || 0),        sub: T('policy sets') },
      { label: T('Policy Assignments'),     value: fmt(polA.Policy || 0),            sub: T('single policies') },
      { label: T('Pending Remediation'),    value: fmt(pol.PendingRemediation || 0), sub: T('DINE / Modify') }
    ].forEach(function (t) {
      polCards.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + '</div>' +
        '<div class="stat-tile-sub">' + t.sub + '</div>'));
    });
  }
  renderDonut('policy-chart-compliance', [
    { name: T('Compliant'),     count: polC.Compliant || 0,    color: 'var(--good)' },
    { name: T('Non-compliant'), count: polC.NonCompliant || 0, color: 'var(--bad)' },
    { name: T('Conflict'),      count: polC.Conflict || 0,     color: 'var(--warn)' }
  ], null, (polC.OverallPercent == null ? '' : polC.OverallPercent + '%'));
  renderBars('policy-chart-effect', toArr(pol.EffectsByType), 'Effect', 'Count');

  function policyCompliancePill(row) {
    if (!row.evaluated) return '<span class="status-pill"><span class="status-dot"></span>' + T('Not evaluated') + '</span>';
    var on = row.compliant;
    return '<span class="status-pill"><span class="status-dot ' + (on ? 'ok' : 'bad') + '"></span>' + (on ? 'Compliant' : 'Non-compliant') + '</span>';
  }
  initDataTable({
    ids: { thead:'policy-thead', tbody:'policy-tbody', colgroup:'policy-colgroup', pager:'policy-pager', tags:'policy-active-filters', search:'policy-global-search' },
    pageSize: 15, emptyText: T('No policy assignments match the current filters.'),
    data: toArr(pol.Items).map(function (r) {
      return {
        name:        r.Name || '—',
        type:        r.Type || '—',
        scope:       scopeText(r.Scope),
        compliance:  !r.Evaluated ? T('Not evaluated') : (r.Compliant ? 'Compliant' : 'Non-compliant'),
        percent:     (r.CompliancePercent == null ? null : r.CompliancePercent),
        id:          r.Id || '',
        compliant:   !!r.Compliant, evaluated: !!r.Evaluated,
        definition:  r.Definition || '', enforcement: r.EnforcementMode || '', identity: r.IdentityType || '',
        members:     toArr(r.Members), params: toArr(r.Parameters),
        compliantCount: r.CompliantCount || 0, nonCompliantCount: r.NonCompliantCount || 0
      };
    }),
    columns: [
      { key:'name',       label:T('Name'),         width:280 },
      { key:'type',       label:T('Type'),         width:110 },
      { key:'scope',      label:T('Assignment Scope'), width:230 },
      { key:'compliance', label:T('Compliance'),   width:150, render:function (r) { return policyCompliancePill(r); } },
      { key:'percent',    label:T('% Compliant'),  width:120, render:function (r) { return r.percent == null ? '<span class="cell-muted">—</span>' : r.percent + '%'; } },
      { key:'_actions',   label:'',             width:104, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var pairs = [
        { label:T('Definition'),          value: row.definition },
        { label:T('Enforcement mode'),    value: row.enforcement },
        { label:T('Remediation identity'), value: row.identity ? row.identity : T('None') },
        { label:T('Compliant resources'), value: fmt(row.compliantCount) },
        { label:T('Non-compliant resources'), value: fmt(row.nonCompliantCount) }
      ];
      var members = toArr(row.members);
      var memberHtml = (row.type === 'Initiative')
        ? (members.length
            ? '<div class="pill-row">' + members.map(function (m) { return '<span class="pill">' + esc(m) + '</span>'; }).join('') + '</div>'
            : '<span class="tags-empty">' + T('No member policies found') + '</span>')
        : '';
      var params = toArr(row.params);
      var paramHtml = params.length
        ? kvGrid(params.map(function (p) { return { label: p.Name, value: p.Value }; }))
        : '<span class="cell-muted">' + T('No parameters set') + '</span>';
      var html = '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Details') + '</div>' + (kvGrid(pairs) || '') + '</div>';
      if (row.type === 'Initiative') {
        html += '<div class="res-detail-section"><div class="res-detail-label">' + T('Policies in initiative (') + members.length + ')</div>' + memberHtml + '</div>';
      }
      html += '<div class="res-detail-section"><div class="res-detail-label">' + T('Parameters') + '</div>' + paramHtml + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
      '</div>';
      return html;
    }
  });

  /* ════════════════════════ POLICY EXEMPTIONS ═══════════════════════ */
  var exempts = toArr(pol.Exemptions);
  setHeader('exempt-header', T('Policy Exemptions'),
    T('Policy and initiative exemptions across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(exempts.length) + ' ' + T('exemptions') + '</span>');
  function expiryCell(r) {
    if (!r.expiresOn) return '<span class="cell-muted">' + T('Never') + '</span>';
    return r.expired
      ? '<span class="status-pill"><span class="status-dot bad"></span>' + esc(r.expiresOn) + '</span>'
      : esc(r.expiresOn);
  }
  function catPill(c) {
    if (!c) return '<span class="cell-muted">—</span>';
    return '<span class="cat-pill ' + (c === 'Waiver' ? 'off' : 'on') + '">' + esc(T(c)) + '</span>';
  }
  initDataTable({
    ids: { thead:'exempt-thead', tbody:'exempt-tbody', colgroup:'exempt-colgroup', pager:'exempt-pager', tags:'exempt-active-filters', search:'exempt-global-search' },
    pageSize: 15, emptyText: T('No policy exemptions match the current filters.'),
    data: exempts.map(function (r) {
      return {
        name:       r.Name || '—',
        assignment: r.Assignment || '—',
        scope:      scopeText(r.Scope),
        category:   r.Category || '—',
        createdBy:  r.CreatedBy || '—',
        expiresOn:  r.ExpiresOn || '',
        expired:    !!r.Expired,
        id:         r.Id || '',
        description: r.Description || '',
        createdByType: r.CreatedByType || '',
        refIds:     toArr(r.ReferenceIds), appliesTo: toArr(r.AppliesTo), selectors: toArr(r.ResourceSelectors)
      };
    }),
    columns: [
      { key:'name',       label:T('Name'),            width:240 },
      { key:'assignment', label:T('Assignment'),      width:220 },
      { key:'scope',      label:T('Scope'),           width:220 },
      { key:'category',   label:T('Category'),        width:120, tr:true, render:function (r) { return catPill(r.category === '—' ? '' : r.category); } },
      { key:'createdBy',  label:T('Created By'),      width:200, render:function (r) { return monoCell(r.createdBy); } },
      { key:'expiresOn',  label:T('Expiration'),      width:140, render:function (r) { return expiryCell(r); } },
      { key:'_actions',   label:'',                width:104, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var sels = toArr(row.selectors);
      var selHtml = sels.length
        ? '<div class="pill-row">' + sels.map(function (s) { return '<span class="pill">' + esc(s) + '</span>'; }).join('') + '</div>'
        : '<span class="cell-muted">' + T('None (applies to the entire assignment scope)') + '</span>';
      var refs = toArr(row.refIds);
      var refHtml = refs.length
        ? '<div class="pill-row">' + refs.map(function (s) { return '<span class="pill">' + esc(s) + '</span>'; }).join('') + '</div>'
        : '<span class="cell-muted">' + T('All policies in the assignment') + '</span>';
      var applies = toArr(row.appliesTo);
      var appliesHtml = applies.length
        ? '<div class="pill-row">' + applies.map(function (s) { return '<span class="pill">' + esc(T(s)) + '</span>'; }).join('') + '</div>'
        : '<span class="cell-muted">—</span>';
      var meta = kvGrid([
        { label:T('Created by'),      value: row.createdBy },
        { label:T('Created by type'), value: row.createdByType },
        { label:T('Description'),     value: row.description }
      ]);
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource selectors') + '</div>' + selHtml + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Exemption policies (reference IDs)') + '</div>' + refHtml + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Applies to policies') + '</div>' + appliesHtml + '</div>' +
        (meta ? '<div class="res-detail-section"><div class="res-detail-label">' + T('Details') + '</div>' + meta + '</div>' : '') +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
      '</div>';
    }
  });

  /* ════════════════════════ POLICY REMEDIATION ══════════════════════ */
  var rem = pol.Remediation || {};
  setHeader('rem-header', T('Policy Remediation'),
    T('Resources awaiting remediation (DeployIfNotExists / Modify) and recent remediation tasks'),
    '<span class="chip warn">' + fmt(rem.ResourcesToRemediate || 0) + ' ' + T('resources') + '</span>');
  var remCards = document.getElementById('rem-cards');
  if (remCards) {
    [
      { label: T('Policies to Remediate'),  value: fmt(rem.PoliciesToRemediate || 0),  sub: T('DINE / Modify policies') },
      { label: T('Resources to Remediate'), value: fmt(rem.ResourcesToRemediate || 0), sub: T('non-compliant resources') }
    ].forEach(function (t) {
      remCards.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + '</div>' +
        '<div class="stat-tile-sub">' + t.sub + '</div>'));
    });
  }
  initDataTable({
    ids: { thead:'rem-thead', tbody:'rem-tbody', colgroup:'rem-colgroup', pager:'rem-pager', tags:'rem-active-filters', search:'rem-global-search' },
    pageSize: 15, emptyText: T('No resources awaiting remediation.'),
    data: toArr(rem.Items).map(function (r) {
      return {
        policy:     r.Policy || '—',
        assignment: r.Assignment || '—',
        scope:      scopeText(r.Scope),
        count:      (r.ResourceCount != null ? r.ResourceCount : 0),
        command:    r.Command || '',
        resources:  toArr(r.Resources)
      };
    }),
    columns: [
      { key:'policy',     label:T('Policy'),           width:280 },
      { key:'assignment', label:T('Assignment'),       width:200 },
      { key:'scope',      label:T('Scope'),            width:230 },
      { key:'count',      label:T('Resources to Remediate'), width:180, render:function (r) { return fmt(r.count); } }
    ],
    detail: function (row) {
      var res = toArr(row.resources);
      var body = res.length
        ? '<div class="pill-row">' + res.map(function (x) { return '<span class="pill">' + esc(x) + '</span>'; }).join('') + '</div>'
          + (row.count > res.length ? '<div class="cell-muted" style="margin-top:6px">+' + (row.count - res.length) + ' ' + T('more') + '</div>' : '')
        : '<span class="tags-empty">' + T('No resources') + '</span>';
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resources to remediate (') + row.count + ')</div>' + body + '</div>' +
        fixHtml('Policy remediation', row.command ? [row.command] : []) +
      '</div>';
    }
  });
  function remStatePill(s) {
    if (!s) return '<span class="cell-muted">—</span>';
    var low = String(s).toLowerCase(), cls = '';
    if (low === 'succeeded' || low === 'complete') cls = 'ok';
    else if (low === 'failed' || low === 'canceled') cls = 'bad';
    else if (low === 'evaluating' || low === 'accepted' || low.indexOf('progress') !== -1) cls = 'warn';
    return '<span class="status-pill"><span class="status-dot ' + cls + '"></span>' + esc(T(s)) + '</span>';
  }
  initDataTable({
    ids: { thead:'remtask-thead', tbody:'remtask-tbody', colgroup:'remtask-colgroup', pager:'remtask-pager', tags:'remtask-active-filters', search:'remtask-global-search' },
    pageSize: 10, emptyText: T('No remediation tasks found.'),
    data: toArr(rem.Tasks).map(function (r) {
      return {
        name:       r.Name || '—',
        assignment: r.Assignment || '—',
        scope:      scopeText(r.Scope),
        state:      r.State || '',
        deployments: fmt(r.Succeeded || 0) + ' / ' + fmt(r.Total || 0) + (r.Failed ? ' (' + fmt(r.Failed) + ' ' + T('failed)') : ''),
        created:    r.CreatedOn || '—'
      };
    }),
    columns: [
      { key:'name',        label:T('Task'),           width:220 },
      { key:'assignment',  label:T('Assignment'),     width:200 },
      { key:'scope',       label:T('Scope'),          width:210 },
      { key:'state',       label:T('State'),          width:140, render:function (r) { return remStatePill(r.state); } },
      { key:'deployments', label:T('Deployments'),    width:160, noFilter:true },
      { key:'created',     label:T('Created'),        width:150 }
    ]
  });

  /* ════════════════ SECURITY — DEFENDER FOR CLOUD OVERVIEW ═══════════ */
  var def = d.defender || {};
  var defS = def.Summary || {};
  setHeader('def-header', T('Security'),
    T('Microsoft Defender for Cloud posture and plan coverage across all scanned subscriptions'),
    '<span class="chip bad">' + fmt(defS.Unhealthy || 0) + ' ' + T('unhealthy') + '</span>' +
    '<span class="chip good">' + fmt(defS.Healthy || 0) + ' ' + T('healthy') + '</span>');
  var defCards = document.getElementById('def-cards');
  if (defCards) {
    [
      { label: T('Total Assessments'), value: fmt(defS.Total || 0),        sub: T('security controls') },
      { label: T('Unhealthy'),         value: fmt(defS.Unhealthy || 0),    sub: T('need attention') },
      { label: T('Healthy'),           value: fmt(defS.Healthy || 0),      sub: T('passing') },
      { label: T('Not Applicable'),    value: fmt(defS.NotApplicable || 0), sub: 'N/A' }
    ].forEach(function (t) {
      defCards.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + '</div>' +
        '<div class="stat-tile-sub">' + t.sub + '</div>'));
    });
  }
  function planTierPill(p) {
    if (p.Active) return '<span class="status-pill"><span class="status-dot ' + (p.Partial ? 'warn' : 'ok') + '"></span>' + (p.Partial ? T('Standard (partial)') : T('Standard')) + '</span>';
    return '<span class="status-pill"><span class="status-dot"></span>' + T('Free') + '</span>';
  }
  initDataTable({
    ids: { thead:'def-thead', tbody:'def-tbody', colgroup:'def-colgroup', pager:'def-pager', tags:'def-active-filters', search:'def-global-search' },
    pageSize: 15, emptyText: T('No subscriptions found.'),
    data: toArr(def.Subscriptions).map(function (r) {
      return {
        subscription: r.Subscription || '—',
        standard: (r.StandardCount != null ? r.StandardCount : 0),
        free: (r.FreeCount != null ? r.FreeCount : 0),
        total: (r.Total != null ? r.Total : 0),
        plans: toArr(r.Plans)
      };
    }),
    columns: [
      { key:'subscription', label:T('Subscription'),     width:300 },
      { key:'standard',     label:T('Standard Plans'),   width:160, render:function (r) { return fmt(r.standard); } },
      { key:'free',         label:T('Free Plans'),       width:140, render:function (r) { return fmt(r.free); } },
      { key:'total',        label:T('Total Plans'),      width:140, render:function (r) { return fmt(r.total); } }
    ],
    detail: function (row) {
      var plans = toArr(row.plans);
      if (!plans.length) return '<div class="res-detail"><span class="tags-empty">' + T('No Defender plans found.') + '</span></div>';
      var body = plans.map(function (p) {
        var exts = toArr(p.Extensions);
        var extHtml = exts.length
          ? exts.map(function (e) { return '<span class="cat-pill ' + (e.Enabled ? 'on' : 'off') + '">' + esc(e.Name) + '</span>'; }).join('')
          : '<span class="cell-muted">—</span>';
        return '<tr><td>' + esc(p.Name) + (p.SubPlan ? ' <span class="cell-muted">(' + esc(p.SubPlan) + ')</span>' : '') + '</td><td>' + planTierPill(p) + '</td><td style="white-space:normal">' + extHtml + '</td></tr>';
      }).join('');
      return '<div class="res-detail"><div class="res-detail-section"><div class="res-detail-label">' + T('Defender plans &amp; sub-configurations') + '</div>' +
        '<div class="table-scroll"><table class="aer-table simple"><thead><tr><th>' + T('Plan') + '</th><th>' + T('Status') + '</th><th>' + T('Sub-configurations (green = active, grey = inactive)') + '</th></tr></thead><tbody>' +
        body + '</tbody></table></div></div></div>';
    }
  });

  /* ════════════════════ SECURITY RECOMMENDATIONS ════════════════════ */
  var defR = (def.Recommendations) || [];
  var sevC = def.SeverityCounts || {};
  setHeader('secrec-header', T('Security Recommendations'),
    T('Microsoft Defender for Cloud recommendations across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(toArr(defR).length) + ' ' + T('recommendations') + '</span>');
  var secrecCards = document.getElementById('secrec-cards');
  if (secrecCards) {
    [
      { label: T('Critical'), value: fmt(sevC.Critical || 0), sub: T('unhealthy') },
      { label: T('High'),     value: fmt(sevC.High || 0),     sub: T('unhealthy') },
      { label: T('Medium'),   value: fmt(sevC.Medium || 0),   sub: T('unhealthy') },
      { label: T('Low'),      value: fmt(sevC.Low || 0),      sub: T('unhealthy') }
    ].forEach(function (t) {
      secrecCards.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + t.value + '</div>' +
        '<div class="stat-tile-sub">' + t.sub + '</div>'));
    });
  }
  function riskPill(r) {
    return '<span class="badge ' + (cssName(r) || 'unknown') + '">' + esc(T(r || 'Unknown')) + '</span>';
  }
  function secStatusPill(s) {
    var low = String(s || '').toLowerCase(), cls = '';
    if (low === 'healthy') cls = 'ok';
    else if (low === 'unhealthy') cls = 'bad';
    return '<span class="status-pill"><span class="status-dot ' + cls + '"></span>' + esc(T(s || '—')) + '</span>';
  }
  /* The remediation text of Defender is HTML. Only these elements stay, without attributes, except for web links. */
  var SAFE_TAGS = { BR: 1, P: 1, OL: 1, UL: 1, LI: 1, A: 1, B: 1, STRONG: 1, I: 1, EM: 1, CODE: 1, PRE: 1 };
  function safeHtml(s) {
    if (!s) return '';
    function walk(node) {
      return Array.prototype.map.call(node.childNodes, function (n) {
        if (n.nodeType === 3) return esc(n.nodeValue);
        if (n.nodeType !== 1 || n.tagName === 'SCRIPT' || n.tagName === 'STYLE') return '';
        var inner = walk(n), tag = n.tagName.toLowerCase();
        if (!SAFE_TAGS[n.tagName]) return inner;
        if (tag === 'br') return '<br>';
        if (tag === 'a') {
          var href = n.getAttribute('href') || '';
          return /^https?:\/\//i.test(href) ? '<a href="' + esc(href) + '" target="_blank" rel="noopener">' + inner + '</a>' : inner;
        }
        return '<' + tag + '>' + inner + '</' + tag + '>';
      }).join('');
    }
    return walk(new DOMParser().parseFromString(String(s), 'text/html').body);
  }
  var riskOrder = { Critical: 0, High: 1, Medium: 2, Low: 3, Unknown: 4 };
  initDataTable({
    ids: { thead:'secrec-thead', tbody:'secrec-tbody', colgroup:'secrec-colgroup', pager:'secrec-pager', tags:'secrec-active-filters', search:'secrec-global-search' },
    pageSize: 20, emptyText: T('No recommendations match the current filters.'),
    data: toArr(defR).map(function (r) {
      return {
        risk:       r.RiskLevel || 'Unknown',
        title:      r.Title || '—',
        resource:   r.Resource || '—',
        status:     r.Status || '—',
        scope:      scopeText(r.Scope),
        lastChange: r.LastChange || '',
        remediation: r.Remediation || '',
        description: r.Description || '',
        riskFactors: toArr(r.RiskFactors),
        id:         r.ResourceId || ''
      };
    }).sort(function (a, b) { return (riskOrder[a.risk] != null ? riskOrder[a.risk] : 5) - (riskOrder[b.risk] != null ? riskOrder[b.risk] : 5); }),
    columns: [
      { key:'risk',     label:T('Risk Level'), width:120, tr:true, render:function (r) { return riskPill(r.risk); } },
      { key:'title',    label:T('Title'),      width:340 },
      { key:'resource', label:T('Affected Resource'), width:200, render:function (r) { return monoCell(r.resource); } },
      { key:'status',   label:T('Status'),     width:140, tr:true, render:function (r) { return secStatusPill(r.status); } },
      { key:'_actions', label:'',           width:104, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var rf = toArr(row.riskFactors);
      var rfHtml = rf.length
        ? '<div class="pill-row">' + rf.map(function (x) { return '<span class="pill">' + esc(x) + '</span>'; }).join('') + '</div>'
        : '<span class="cell-muted">—</span>';
      var pairs = [
        { label:T('Scope'),            value: row.scope },
        { label:T('Last change date'), value: row.lastChange },
        { label:T('Status detail'),    value: row.description }
      ];
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Details') + '</div>' + (kvGrid(pairs) || '') + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Risk factors') + '</div>' + rfHtml + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Recommended remediation') + '</div>' +
          '<div class="res-detail-text">' + (row.remediation ? safeHtml(row.remediation) : T('No remediation guidance available.')) + '</div></div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Affected resource ID') + '</div>' + idBlock(row.id) + '</div>' +
      '</div>';
    }
  });

  /* ════════════════════════════ VIRTUAL NETWORKS ════════════════════ */
  var vnetData = d.vnets || {};
  setHeader('vnet-header', T('Virtual Networks'),
    T('Virtual networks, subnets, UDRs and peerings across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(toArr(vnetData.Vnets).length) + ' ' + T('VNets') + '</span>');

  initDataTable({
    ids: { thead:'vnet-thead', tbody:'vnet-tbody', colgroup:'vnet-colgroup',
           pager:'vnet-pager', tags:'vnet-active-filters', search:'vnet-global-search' },
    pageSize: 15,
    emptyText: T('No virtual networks match the current filters.'),
    data: toArr(vnetData.Vnets).map(function (r) {
      return {
        subscription: r.SubscriptionName || '—',
        rg:           r.ResourceGroup || '—',
        name:         r.Name || '—',
        address:      r.AddressSpace || '—',
        dns:          r.DnsServers || '',
        id:           r.Id || '',
        subnets:      toArr(r.Subnets),
        peerings:     toArr(r.Peerings),
        tags:         r.Tags || null
      };
    }),
    columns: [
      { key:'subscription', label:T('Subscription'),   width:180 },
      { key:'rg',           label:T('Resource Group'), width:170 },
      { key:'name',         label:T('Resource'),       width:190 },
      { key:'address',      label:T('Address Space'),  width:200, render:function (r) { return monoCell(r.address); } },
      { key:'_actions',     label:'',               width:110, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var subnets = toArr(row.subnets);
      var subHtml = subnets.length
        ? '<div class="table-scroll"><table class="aer-table simple"><thead><tr><th>' + T('Subnet') + '</th><th>' + T('Prefix') + '</th><th>' + T('Route table (UDR)') + '</th><th>' + T('Routes') + '</th></tr></thead><tbody>' +
          subnets.map(function (s) {
            var routes = toArr(s.Routes);
            var rsum = routes.length
              ? routes.slice(0, 6).map(function (rt) { return esc(rt.Prefix) + ' &rarr; ' + esc(rt.NextHop); }).join('<br>') + (routes.length > 6 ? '<br><span class="cell-muted">+' + (routes.length - 6) + ' ' + T('more') + '</span>' : '')
              : '<span class="cell-muted">&mdash;</span>';
            return '<tr><td>' + esc(s.SubnetName || '—') + '</td><td>' + monoCell(s.Prefix) + '</td><td>' + esc(s.RouteTable || '—') + '</td><td style="white-space:normal">' + rsum + '</td></tr>';
          }).join('') + '</tbody></table></div>'
        : '<span class="tags-empty">' + T('No subnets') + '</span>';
      var peers = toArr(row.peerings);
      var peerHtml = peers.length
        ? '<div class="table-scroll"><table class="aer-table simple"><thead><tr><th>' + T('Peering') + '</th><th>' + T('Remote VNet') + '</th><th>' + T('State') + '</th><th>' + T('Gateway transit') + '</th><th>' + T('Use remote GW') + '</th><th>' + T('Forwarded traffic') + '</th></tr></thead><tbody>' +
          peers.map(function (p) {
            return '<tr><td>' + esc(p.PeerName || '—') + '</td><td>' + esc(p.RemoteVnet || '—') + '</td><td>' + esc(p.State || '—') + '</td><td>' + (p.AllowGatewayTransit ? T('Yes') : T('No')) + '</td><td>' + (p.UseRemoteGateways ? T('Yes') : T('No')) + '</td><td>' + (p.AllowForwardedTraffic ? T('Yes') : T('No')) + '</td></tr>';
          }).join('') + '</tbody></table></div>'
        : '<span class="tags-empty">' + T('No peerings') + '</span>';
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('DNS servers') + '</div>' +
          '<div class="res-detail-text">' + (row.dns ? esc(row.dns) : T('Azure-provided (default)')) + '</div></div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Subnets (') + subnets.length + ')</div>' + subHtml + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Peerings (') + peers.length + ')</div>' + peerHtml + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div><div class="res-tags">' + tagsHtml(row.tags) + '</div></div>' +
      '</div>';
    }
  });

  /* VNet peering diagram — filterable (sub/RG/VNet), zoomable, pannable */
  (function () {
    var wrap = document.getElementById('vnet-peering-graph');
    if (!wrap) return;
    var graph = vnetData.Graph || {};
    var allNodes = toArr(graph.Nodes), allEdges = toArr(graph.Edges);
    if (!allNodes.length) { wrap.innerHTML = '<div class="empty-state">' + T('No virtual networks to display.') + '</div>'; return; }

    var selSub = new Set(), selRg = new Set(), selVnet = new Set(), scale = 1;
    function gDistinct(key) { var s = {}; allNodes.forEach(function (n) { s[n[key] || '—'] = true; }); return Object.keys(s).sort(); }
    function visible() {
      return allNodes.filter(function (n) {
        if (selSub.size && !selSub.has(n.sub || '—')) return false;
        if (selRg.size && !selRg.has(n.rg || '—')) return false;
        if (selVnet.size && !selVnet.has(n.name)) return false;
        return true;
      });
    }
    function applyZoom() {
      var svg = document.getElementById('vnet-graph-svg');
      if (!svg) return;
      var base = +svg.getAttribute('data-size');
      svg.setAttribute('width', Math.round(base * scale));
      svg.setAttribute('height', Math.round(base * scale));
      var lbl = document.getElementById('vnet-zoom-label'); if (lbl) lbl.textContent = Math.round(scale * 100) + '%';
    }
    function draw() {
      var nodes = visible();
      if (!nodes.length) { wrap.innerHTML = '<div class="empty-state">' + T('No VNets match the current filters.') + '</div>'; return; }
      var idx = {}; nodes.forEach(function (n, i) { idx[n.id] = i; });
      var edges = allEdges.filter(function (e) { return idx[e.From] != null && idx[e.To] != null; });
      var N = nodes.length;
      var size = Math.max(380, Math.min(1500, 240 + N * 24));
      var cx = size / 2, cy = size / 2, r = size / 2 - 95;
      function pos(i) { var a = -Math.PI / 2 + 2 * Math.PI * i / N; return { x: cx + r * Math.cos(a), y: cy + r * Math.sin(a) }; }
      var edgeSvg = edges.map(function (e) {
        var pa = pos(idx[e.From]), pb = pos(idx[e.To]);
        var gw = e.GatewayTransit || e.UseRemoteGateways;
        var title = nodes[idx[e.From]].name + '  <->  ' + nodes[idx[e.To]].name + (gw ? ' ' + T('· gateway transit') : '') + (e.State ? ' · ' + e.State : '');
        return '<line x1="' + pa.x + '" y1="' + pa.y + '" x2="' + pb.x + '" y2="' + pb.y + '" stroke="' + (gw ? 'var(--warn)' : 'var(--line)') + '" stroke-width="' + (gw ? 2 : 1.1) + '"><title>' + esc(title) + '</title></line>';
      }).join('');
      var nodeSvg = nodes.map(function (n, i) {
        var p = pos(i);
        var nm = n.name.length > 20 ? n.name.slice(0, 19) + '…' : n.name;
        var ty = p.y < cy ? p.y - 11 : p.y + 18;
        return '<g><circle cx="' + p.x + '" cy="' + p.y + '" r="6" fill="var(--c1-bg)" stroke="var(--c1)" stroke-width="1.5"/>' +
          '<text x="' + p.x + '" y="' + ty + '" text-anchor="middle" font-family="Poppins, Segoe UI, system-ui, sans-serif" font-size="11" fill="var(--text)">' + esc(nm) + '</text>' +
          '<title>' + esc(n.name + (n.sub ? ' · ' + n.sub : '')) + '</title></g>';
      }).join('');
      wrap.innerHTML = '<svg id="vnet-graph-svg" data-size="' + size + '" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' + size + ' ' + size + '" width="' + size + '" height="' + size + '">' + edgeSvg + nodeSvg + '</svg>';
      applyZoom();
    }
    function bind(id, fn) { var b = document.getElementById(id); if (b) b.onclick = fn; }
    bind('vnet-zoom-in', function () { scale = Math.min(3, +(scale + 0.2).toFixed(2)); applyZoom(); });
    bind('vnet-zoom-out', function () { scale = Math.max(0.3, +(scale - 0.2).toFixed(2)); applyZoom(); });
    bind('vnet-zoom-reset', function () { scale = 1; applyZoom(); });
    bind('vnet-download', function () { var svg = document.getElementById('vnet-graph-svg'); if (svg) { var sz = +svg.getAttribute('data-size'); aerDownloadPng(svg, sz, sz, 'vnet-peering-diagram.png'); } });

    /* drag-to-pan */
    (function () {
      var down = false, sx, sy, sl, st;
      wrap.addEventListener('mousedown', function (e) {
        if (e.button !== 0) return;
        down = true; wrap.classList.add('panning');
        sx = e.clientX; sy = e.clientY; sl = wrap.scrollLeft; st = wrap.scrollTop; e.preventDefault();
      });
      window.addEventListener('mousemove', function (e) {
        if (!down) return;
        wrap.scrollLeft = sl - (e.clientX - sx); wrap.scrollTop = st - (e.clientY - sy);
      });
      window.addEventListener('mouseup', function () { if (down) { down = false; wrap.classList.remove('panning'); } });
    })();

    function renderTags() {
      var tagsEl = document.getElementById('vnet-filter-tags');
      if (!tagsEl) return;
      var parts = [];
      if (selSub.size) parts.push('Sub: ' + selSub.size);
      if (selRg.size) parts.push('RG: ' + selRg.size);
      if (selVnet.size) parts.push('VNet: ' + selVnet.size);
      tagsEl.innerHTML = parts.length
        ? parts.map(function (p) { return '<span class="filter-tag">' + esc(p) + '</span>'; }).join('') + '<button class="filter-clear-all" id="vnet-clear-all">' + T('Clear all') + '</button>'
        : '';
      var c = document.getElementById('vnet-clear-all');
      if (c) c.addEventListener('click', function () {
        selSub.clear(); selRg.clear(); selVnet.clear();
        ['vnet-f-sub', 'vnet-f-rg', 'vnet-f-vnet'].forEach(function (id) { var b = document.getElementById(id); if (b) b.classList.remove('active'); });
        renderTags(); draw();
      });
    }
    function setupFilter(btnId, key, sel) {
      var btn = document.getElementById(btnId);
      if (!btn) return;
      var values = gDistinct(key);
      var dd = el('div', 'filter-dropdown'); document.body.appendChild(dd);
      function refreshBtn() { btn.classList.toggle('active', sel.size > 0); }
      /* Build shell once; repaint only the list on input so the search box keeps focus. */
      dd.innerHTML = '<div class="filter-dd-search"><input type="text" placeholder="' + T('Search...') + '" class="gq"/></div>' +
        '<div class="filter-dd-actions"><button class="filter-dd-action" data-a="all">' + T('Select all') + '</button><button class="filter-dd-action" data-a="clear">' + T('Clear') + '</button></div>' +
        '<div class="filter-dd-list"></div>';
      var listEl = dd.querySelector('.filter-dd-list');
      var sq = dd.querySelector('.gq');
      function paintList() {
        var q = (sq.value || '').toLowerCase();
        var shown = values.filter(function (v) { return v.toLowerCase().indexOf(q) !== -1; });
        listEl.innerHTML = shown.length ? shown.map(function (v) {
          return '<label class="filter-dd-item"><input type="checkbox" value="' + esc(v) + '" ' + (sel.has(v) ? 'checked' : '') + '/><span class="filter-dd-item-label" title="' + esc(v) + '">' + esc(v) + '</span></label>';
        }).join('') : '<div class="filter-dd-empty">' + T('No matches') + '</div>';
        listEl.querySelectorAll('input[type=checkbox]').forEach(function (cb) {
          cb.addEventListener('change', function () { if (cb.checked) sel.add(cb.value); else sel.delete(cb.value); refreshBtn(); renderTags(); draw(); });
        });
      }
      sq.addEventListener('input', paintList);
      dd.querySelector('[data-a="all"]').addEventListener('click', function () {
        var q = (sq.value || '').toLowerCase();
        values.filter(function (v) { return v.toLowerCase().indexOf(q) !== -1; }).forEach(function (v) { sel.add(v); });
        refreshBtn(); renderTags(); draw(); paintList();
      });
      dd.querySelector('[data-a="clear"]').addEventListener('click', function () { sel.clear(); refreshBtn(); renderTags(); draw(); paintList(); });
      btn.addEventListener('click', function (e) {
        e.stopPropagation();
        if (dd.classList.contains('open')) { dd.classList.remove('open'); return; }
        paintList();
        var rr = btn.getBoundingClientRect();
        dd.style.top = (rr.bottom + 4) + 'px';
        var left = rr.left; if (left + 240 > window.innerWidth) left = window.innerWidth - 250;
        dd.style.left = Math.max(8, left) + 'px';
        dd.classList.add('open'); sq.focus();
      });
      document.addEventListener('click', function (e) { if (dd.classList.contains('open') && !dd.contains(e.target) && e.target !== btn) dd.classList.remove('open'); });
    }
    setupFilter('vnet-f-sub', 'sub', selSub);
    setupFilter('vnet-f-rg', 'rg', selRg);
    setupFilter('vnet-f-vnet', 'name', selVnet);
    renderTags();
    draw();
  })();

  /* ════════════════════════════ LOAD BALANCERS ══════════════════════ */
  var lb = d.loadBalancers || {};
  var lbc = lb.Counts || {};
  setHeader('lb-header', T('Load Balancers'),
    T('Load balancing resources and the applications behind them, across all scanned subscriptions'),
    '<span class="chip blue">' + fmt(lb.Total || 0) + ' ' + T('balancers') + '</span>');
  var lbTiles = document.getElementById('lb-tiles');
  if (lbTiles) {
    [
      { label: T('Load Balancer (ALB)'), value: lbc.LoadBalancer || 0 },
      { label: T('App Gateway (AGW)'),    value: lbc.AppGateway || 0 },
      { label: T('Front Door (AFD)'),     value: lbc.FrontDoor || 0 },
      { label: T('Traffic Manager'),      value: lbc.TrafficManager || 0 },
      { label: T('Total'),                value: lb.Total || 0 }
    ].forEach(function (t) {
      lbTiles.appendChild(el('div', 'stat-tile',
        '<div class="stat-tile-label">' + t.label + '</div>' +
        '<div class="stat-tile-value">' + fmt(t.value) + '</div>'));
    });
  }

  initDataTable({
    ids: { thead:'lb-thead', tbody:'lb-tbody', colgroup:'lb-colgroup',
           pager:'lb-pager', tags:'lb-active-filters', search:'lb-global-search' },
    pageSize: 15,
    emptyText: T('No load balancers match the current filters.'),
    data: toArr(lb.Balancers).map(function (r) {
      return {
        subscription: r.SubscriptionName || '—',
        rg:           r.ResourceGroup || '—',
        name:         r.Name || '—',
        type:         r.Type || '—',
        id:           r.Id || '',
        endpoints:    toArr(r.Endpoints),
        tags:         r.Tags || null
      };
    }),
    columns: [
      { key:'subscription', label:T('Subscription'),   width:180 },
      { key:'rg',           label:T('Resource Group'), width:170 },
      { key:'name',         label:T('Resource'),       width:190 },
      { key:'type',         label:T('Type'),           width:210 },
      { key:'_actions',     label:'',               width:110, noFilter:true, render:function (r) { return portalLink(r.id); } }
    ],
    detail: function (row) {
      var eps = toArr(row.endpoints);
      var epHtml = eps.length
        ? '<div class="table-scroll"><table class="aer-table simple"><thead><tr><th>' + T('Endpoint') + '</th><th>' + T('Group / origin') + '</th><th>' + T('Protocol') + '</th><th>' + T('Frontend port') + '</th><th>' + T('Backend port') + '</th><th>' + T('Health') + '</th><th>' + T('Servers / origins') + '</th></tr></thead><tbody>' +
          eps.map(function (e) {
            var servers = toArr(e.Servers);
            var sv = servers.length ? servers.map(function (s) { return esc(s); }).join('<br>') : '<span class="cell-muted">—</span>';
            return '<tr><td>' + esc(e.Name || '—') + '</td><td>' + esc(e.Group || '—') + '</td><td>' + esc(e.Protocol || '—') + '</td><td>' + esc(e.FrontendPort || '—') + '</td><td>' + esc(e.BackendPort || '—') + '</td><td>' + healthPill(e.Health) + '</td><td style="white-space:normal">' + sv + '</td></tr>';
          }).join('') + '</tbody></table></div>'
        : '<span class="tags-empty">' + T('No endpoints / backends found') + '</span>';
      return '<div class="res-detail">' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Endpoints &amp; backends (') + eps.length + ')</div>' + epHtml + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Resource ID') + '</div>' + idBlock(row.id) + '</div>' +
        '<div class="res-detail-section"><div class="res-detail-label">' + T('Tags') + '</div><div class="res-tags">' + tagsHtml(row.tags) + '</div></div>' +
      '</div>';
    }
  });

  /*parts*/
  showCollectionState();
})();
'@
    return $strings + $script.Replace('/*parts*/', (Get-AerDetailsJs) + (Get-AerTopologyJs))
}
