# The side panel with the details of an item, and the pages All Services, Service Health, Backup and Capacity.
# This text is part of the script in Script.ps1, so it uses its variables and functions.
function Get-AerDetailsJs {
    return @'

  /* ════════════════════════════ ITEM DETAILS ════════════════════════ */
  /* services.js has the properties of every resource. It can be large, so a page loads it only when it needs it. */
  var SERVICES = null, servicesWaiting = [];
  function withServices(done) {
    if (SERVICES) { done(SERVICES); return; }
    servicesWaiting.push(done);
    if (servicesWaiting.length > 1) return;
    function ready() {
      var file = window.AerServices || {}, all = { list: toArr((file.services || {}).Services), topology: file.topology || {}, byId: {}, usedBy: {} };
      all.list.forEach(function (service) {
        service.Items = toArr(service.Items);
        service.Items.forEach(function (item) { all.byId[lower(item.Id)] = { service: service, item: item }; });
      });
      all.list.forEach(function (service) {
        service.Items.forEach(function (item) {
          toArr(item.Details).forEach(function (field) {
            toArr(field.ids).forEach(function (id) {
              var owner = ownerId(id, all.byId), key = lower(owner);
              if (key === lower(item.Id)) return;
              (all.usedBy[key] = all.usedBy[key] || []).push({ id: item.Id, name: item.Name, type: service.Type, label: service.Service });
            });
          });
        });
      });
      SERVICES = all;
      servicesWaiting.splice(0).forEach(function (f) { f(all); });
    }
    if (missing('services')) { ready(); return; }
    var script = el('script');
    script.src = 'assets/services.js';
    script.onload = script.onerror = ready;
    document.head.appendChild(script);
  }
  function lower(s) { return String(s == null ? '' : s).toLowerCase(); }
  /* A subnet belongs to its network: takes parts away from the end until the ID is one that the report has. */
  function ownerId(id, known) {
    var parts = String(id).split('/');
    while (parts.length > 9 && !known[lower(parts.join('/'))]) parts = parts.slice(0, -2);
    return known[lower(parts.join('/'))] ? parts.join('/') : id;
  }
  function typeOfId(id) {
    var parts = String(id || '').split(/\/providers\//i).pop().split('/');
    if (parts.length < 3) return '';
    return parts.filter(function (p, i) { return i === 0 || i % 2 === 1; }).join('/');
  }
  function leafOf(id) { return String(id || '').split('/').pop(); }

  /* The icon of a type of resource */
  var TYPE_ICONS = [
    [/virtualmachinescalesets/, 'vmscalesets'], [/virtualmachines|hybridcompute|cloudservices|classiccompute|sessionhosts|hostpools|privateclouds/, 'virtualmachines'],
    [/disks|snapshots|storage|netapp/, 'tablestorage'], [/managedclusters|openshift|connectedclusters/, 'aks'], [/containerregistry|microsoft\.app|containerinstance/, 'containers'],
    [/cache\//, 'cache'], [/documentdb/, 'nosql'], [/sql|mariadb|dbfor/, 'relational'], [/synapse|kusto|databricks|streamanalytics|purview|fabric|hdinsight|eventhub/, 'analytics'],
    [/loadbalancers|applicationgateways|frontdoors|cdn|trafficmanager/, 'loadbalancers'], [/privateendpoints|privatelink/, 'endpoint'], [/firewall|networksecuritygroups|bastion|ddos|keyvault|managedidentity/, 'securityoverview'],
    [/virtualnetworkgateways|connections|localnetworkgateways|expressroute|vpn|virtualwans|virtualhubs|natgateways/, 'gateway'], [/virtualnetworks/, 'vnets'], [/microsoft\.network/, 'network'],
    [/web\/serverfarms|web\/hosting/, 'applications'], [/microsoft\.web/, 'webapps'], [/logic|datafactory|apimanagement|servicebus|eventgrid|appconfiguration/, 'integration'],
    [/cognitiveservices|search|machinelearning/, 'ai'], [/devices/, 'endpoint'], [/recoveryservices|dataprotection/, 'backup'], [/automation|maintenance/, 'policyremediation'], [/insights|operationalinsights|monitor/, 'observability']
  ];
  function iconName(type) {
    var t = lower(type);
    for (var i = 0; i < TYPE_ICONS.length; i++) if (TYPE_ICONS[i][0].test(t)) return TYPE_ICONS[i][1];
    return 'inventory';
  }
  function iconSvg(name, size) {
    return '<svg class="icon" viewBox="0 0 24 24" width="' + size + '" height="' + size + '" aria-hidden="true">' + (ICONS[name] || '') + '</svg>';
  }

  /* What the other pages say about a resource */
  function findingsOf(id) {
    var key = lower(id), out = [];
    if (!key) return out;
    function add(level, text, page, title) { out.push({ level: level, text: text, page: page, title: title }); }
    toArr(sec.Items).forEach(function (f) { if (toArr(f.Resources).some(function (r) { return lower(r.Id) === key; })) add(f.Severity, T(f.Title), 'security.html', T('General Findings')); });
    toArr(cost.Items).forEach(function (f) {
      toArr(f.Resources).forEach(function (r) { if (lower(r.Id) === key) add('Medium', T(f.Title) + (r.MonthlyCost ? ' · ' + money(r.MonthlyCost) + ' ' + T('per month') : ''), 'cost.html', T('Cost Optimization')); });
    });
    toArr(adv.Recommendations).forEach(function (r) { if (lower(r.ResourceId) === key) add(r.Impact, r.Problem, 'advisor.html', T('Azure Advisor')); });
    toArr((d.defender || {}).Recommendations).forEach(function (r) { if (lower(r.ResourceId) === key && lower(r.Status) !== 'healthy') add(r.RiskLevel, r.Title, 'security-recommendations.html', T('Security Recommendations')); });
    toArr((d.serviceHealth || {}).Retirements).forEach(function (r) { if (lower(r.ResourceId) === key) add(r.Impact, r.Problem + (r.RetiresOn ? ' · ' + r.RetiresOn : ''), 'service-health.html', T('Retirements')); });
    toArr((d.tagCompliance || {}).Resources).forEach(function (r) {
      if (lower(r.Id) !== key) return;
      var tags = toArr(r.MissingTags).concat(toArr(r.InvalidTags).map(function (t) { return t && t.TagName ? t.TagName : t; }));
      add('Low', T('Tags to correct') + (tags.length ? ': ' + tags.join(', ') : ''), 'tags.html', T('Tag Compliance'));
    });
    var backup = d.backup || {};
    toArr(backup.Unprotected).forEach(function (r) { if (lower(r.Id) === key) add('Medium', T('No backup was found for this machine'), 'backup.html', T('Backup')); });
    toArr(backup.Items).forEach(function (r) { if (lower(r.SourceId) === key && backupProblem(r)) add('High', T('The backup of this machine needs attention'), 'backup.html', T('Backup')); });
    return out;
  }
  function costOf(id) {
    var row = toArr((d.spend || {}).Resources).filter(function (r) { return lower(r.Id) === lower(id); })[0];
    return row ? row.Cost : null;
  }
  function backupOf(id) { return toArr((d.backup || {}).Items).filter(function (r) { return lower(r.SourceId) === lower(id); })[0]; }
  function backupProblem(r) { return !/^(passed|healthy|)$/i.test(r.Health || '') || /fail/i.test(r.LastStatus || '') || /stopped|error|invalid/i.test(r.State || ''); }

  function section(title, body) { return body ? '<div class="res-detail-section"><div class="res-detail-label">' + title + '</div>' + body + '</div>' : ''; }
  function openLink(id, name) { return '<button type="button" class="link-btn" data-open-id="' + esc(id) + '">' + esc(name) + '</button>'; }
  function linkedValue(field) {
    var ids = toArr(field.ids), names = String(field.value).split(', ');
    /* each name has its own ID only when there are as many names as IDs */
    if (!ids.length || ids.length !== names.length) return esc(T(field.value));
    return names.map(function (name, i) { return openLink(ids[i], name); }).join(', ');
  }
  function tableOf(table) {
    var rows = toArr(table.Rows);
    if (!rows.length) return '';
    var keys = Object.keys(rows[0]).filter(function (k) { return rows.some(function (r) { return r[k]; }); });
    return section(esc(T(table.Label)) + ' (' + fmt(table.Total) + ')',
      '<div class="table-scroll panel-table"><table class="aer-table simple"><thead><tr>' + keys.map(function (k) { return '<th>' + esc(T(k)) + '</th>'; }).join('') + '</tr></thead><tbody>' +
      rows.map(function (r) { return '<tr>' + keys.map(function (k) { return '<td>' + esc(r[k] ? T(r[k]) : '—') + '</td>'; }).join('') + '</tr>'; }).join('') + '</tbody></table></div>' +
      (table.Total > rows.length ? '<div class="cell-muted">' + T('The report keeps the first') + ' ' + fmt(rows.length) + '</div>' : ''));
  }

  /* The part of the panel that comes from the ID, the same for all pages */
  function resourceHtml(id, shown, whole) {
    var found = SERVICES.byId[lower(id)], html = '', amount = costOf(id), saved = backupOf(id);
    if (found) {
      var item = found.item, base = [];
      if (whole) base = [
        { label: 'Subscription', value: item.SubscriptionName }, { label: 'Resource Group', value: item.ResourceGroup }, { label: 'Region', value: item.Location }
      ].filter(function (f) { return f.value; });
      var fields = base.concat(toArr(item.Details)).filter(function (f) { return !shown[lower(T(f.label))]; });
      html += section(T('Properties'), fields.length ? '<div class="kv-grid">' + fields.map(function (f) {
        return '<div class="kv"><span class="kv-k">' + esc(T(f.label)) + '</span><span class="kv-v">' + linkedValue(f) + '</span></div>';
      }).join('') + '</div>' : '');
      html += toArr(item.Tables).map(tableOf).join('');
    }
    if (amount != null) html += section(T('Cost in 30 days'), '<div class="res-detail-text"><strong>' + money(amount) + '</strong></div>');
    if (saved) html += section(T('Backup'), kvGrid([{ label: 'Vault', value: saved.Vault }, { label: 'Backup policy', value: saved.BackupPolicy }, { label: 'State', value: T(saved.State) }, { label: 'Last recovery point', value: saved.LastPoint }]));
    var findings = findingsOf(id);
    if (findings.length) html += section(T('Findings') + ' (' + findings.length + ')', findings.map(function (f) {
      return '<div class="panel-finding"><span class="badge ' + cssName(f.level) + '">' + esc(T(f.level || '—')) + '</span><span>' + esc(f.text) + '<a href="' + f.page + '">' + f.title + '</a></span></div>';
    }).join(''));
    var used = SERVICES.usedBy[lower(id)] || [], seen = {};
    used = used.filter(function (u) { var k = lower(u.id); if (seen[k]) return false; seen[k] = true; return true; });
    if (used.length) html += section(T('Connected resources') + ' (' + used.length + ')', '<div class="panel-links">' + used.slice(0, 60).map(function (u) {
      return '<button type="button" class="panel-link" data-open-id="' + esc(u.id) + '">' + iconSvg(iconName(u.type), 15) + '<span>' + esc(u.name) + '</span><span class="cell-muted">' + esc(T(u.label)) + '</span></button>';
    }).join('') + '</div>' + (used.length > 60 ? '<div class="cell-muted">+' + (used.length - 60) + ' ' + T('more') + '</div>' : ''));
    if (whole) {
      html += section(T('Resource ID'), idBlock(id));
      var tags = found ? found.item.Tags : (toArr(inv.ResourceList).filter(function (r) { return lower(r.id) === lower(id); })[0] || {}).tags;
      if (found || tags) html += section(T('Tags'), '<div class="res-tags">' + tagsHtml(tags) + '</div>');
    }
    return html;
  }

  /* An entry has: title, id, type, summary (pairs with HTML values), html (what the page itself shows), and step,
     which gives the entry before or after it in the table. */
  var panel = null, panelTrail = [], panelBack = null;
  function buildPanel() {
    panel = el('aside', 'side-panel');
    panel.id = 'side-panel';
    panel.setAttribute('role', 'dialog');
    panel.setAttribute('aria-labelledby', 'side-panel-title');
    panel.tabIndex = -1;
    document.querySelector('.shell-body').appendChild(panel);
    if (lsGet('aer-panel-wide') === '1') panel.classList.add('wide');
    panel.addEventListener('click', function (e) {
      var copy = e.target.closest('.copy-btn'), open = e.target.closest('[data-open-id]'), act = e.target.closest('[data-act]');
      if (copy) { copyFrom(copy); return; }
      if (open) { e.preventDefault(); openPanel({ id: open.getAttribute('data-open-id') }, true); return; }
      if (!act) return;
      var what = act.getAttribute('data-act'), now = panelTrail[panelTrail.length - 1];
      if (what === 'close') closePanel();
      else if (what === 'wide') { panel.classList.toggle('wide'); lsSet('aer-panel-wide', panel.classList.contains('wide') ? '1' : '0'); }
      else if (what === 'back') { panelTrail.pop(); paintPanel(); }
      else { var next = now.step && now.step(what === 'next' ? 1 : -1); if (next) { panelTrail = [next]; paintPanel(); } }
    });
  }
  function closePanel() {
    if (!panel || !panel.classList.contains('open')) return false;
    panel.classList.remove('open');
    document.body.classList.remove('panel-open');
    markRow(null);
    if (panelBack && document.contains(panelBack)) panelBack.focus({ preventScroll: true });
    return true;
  }
  function markRow(tr) {
    document.querySelectorAll('tr.selected').forEach(function (r) { r.classList.remove('selected'); });
    if (tr) tr.classList.add('selected');
  }
  function openPanel(entry, keep) {
    if (!panel) buildPanel();
    if (!panel.classList.contains('open')) panelBack = document.activeElement;
    if (keep && panel.classList.contains('open')) panelTrail.push(entry); else panelTrail = [entry];
    paintPanel();
  }
  function paintPanel() {
    var entry = panelTrail[panelTrail.length - 1];
    withServices(function (all) {
      if (entry !== panelTrail[panelTrail.length - 1]) return;
      var id = entry.id && entry.id.charAt(0) === '/' ? ownerId(entry.id, all.byId) : '';
      var found = all.byId[lower(id)], type = found ? found.service.Type : (entry.type || typeOfId(id)), shown = {};
      var title = entry.title || (found ? found.item.Name : leafOf(entry.id));
      toArr(entry.summary).forEach(function (p) { shown[lower(p.label)] = true; });
      var summary = toArr(entry.summary).map(function (p) { return '<div class="kv"><span class="kv-k">' + esc(p.label) + '</span><span class="kv-v">' + p.html + '</span></div>'; }).join('');
      var own = entry.html || '', body = id ? resourceHtml(id, shown, !own) : '';
      var btn = function (act, label, icon, off) { return '<button type="button" class="icon-btn" data-act="' + act + '" title="' + label + '" aria-label="' + label + '"' + (off ? ' disabled' : '') + '>' + iconSvg(icon, 16) + '</button>'; };
      panel.innerHTML = '<div class="side-panel-head">' +
          '<div class="side-panel-bar">' + (panelTrail.length > 1 ? btn('back', T('Back'), 'back') : '') +
            (entry.step ? btn('prev', T('Previous item'), 'up', !entry.step(-1, true)) + btn('next', T('Next item'), 'down', !entry.step(1, true)) : '') +
            '<span class="side-panel-gap"></span>' + (id ? portalLink(id) : '') + btn('wide', T('Wider or narrower panel'), 'wide') + btn('close', T('Close'), 'close') + '</div>' +
          '<div class="side-panel-title"><span class="side-panel-icon">' + iconSvg(entry.icon || (type ? iconName(type) : pageKey), 20) + '</span><div><h2 id="side-panel-title">' + esc(title) + '</h2>' +
            (type ? '<div class="cell-muted">' + (found ? esc(T(found.service.Service)) + ' · ' : '') + '<span class="cell-mono">' + esc(type) + '</span></div>' : '') + '</div></div></div>' +
        '<div class="side-panel-body">' + section(T('Summary'), summary ? '<div class="kv-grid">' + summary + '</div>' : '') + own + body +
          (summary || own || body ? '' : '<div class="empty-state">' + T('The report has no more details of this item.') + '</div>') + '</div>';
      panel.classList.add('open');
      document.body.classList.add('panel-open');
      panel.querySelector('.side-panel-body').scrollTop = 0;
      panel.focus({ preventScroll: true });
    });
  }
  document.addEventListener('keydown', function (e) {
    if (e.key !== 'Escape' || document.querySelector('.filter-dropdown.open')) return;
    if (!e.target.closest || !e.target.closest('.titlebar-search')) closePanel();
  });
  document.addEventListener('click', function (e) {
    var open = e.target.closest('[data-open-id]');
    /* the panel handles its own clicks, and has already replaced the button here */
    if (open && !e.defaultPrevented) openPanel({ id: open.getAttribute('data-open-id') });
  });

  /* A click on a row of a table opens the panel. The arrow at the start of the row opens the details under it. */
  function bindRows(tbody, cfg) {
    function entryAt(tr) {
      var row = cfg.rowAt(tr);
      var all = Array.prototype.slice.call(tbody.querySelectorAll('tr.data-row')), at = all.indexOf(tr);
      var entry = cfg.entry(row);
      entry.step = function (by, ask) {
        var next = all[at + by];
        if (!next || ask) return next;
        markRow(next); next.scrollIntoView({ block: 'nearest' });
        return entryAt(next);
      };
      return entry;
    }
    function toggle(tr) {
      var next = tr.nextElementSibling, open = next && next.classList.contains('detail-row');
      if (open) next.remove();
      else {
        var more = el('tr', 'detail-row', '<td colspan="' + cfg.colspan + '">' + cfg.detail(cfg.rowAt(tr)) + '</td>');
        tr.parentNode.insertBefore(more, tr.nextSibling);
      }
      tr.classList.toggle('expanded', !open);
      var arrow = tr.querySelector('.row-toggle'); if (arrow) arrow.setAttribute('aria-expanded', String(!open));
    }
    tbody.addEventListener('click', function (e) {
      var copy = e.target.closest('.copy-btn');
      if (copy) { copyFrom(copy); return; }
      var tr = e.target.closest('tr.data-row');
      if (!tr || tr.parentNode !== tbody) return;
      if (e.target.closest('.row-toggle')) { toggle(tr); return; }
      if (e.target.closest('a, button') || String(window.getSelection())) return;
      markRow(tr); openPanel(entryAt(tr));
    });
    tbody.addEventListener('keydown', function (e) {
      if ((e.key !== 'Enter' && e.key !== ' ') || !e.target.matches('tr.data-row')) return;
      e.preventDefault(); markRow(e.target); openPanel(entryAt(e.target));
    });
  }
  function rowToggle(cfg) { return cfg.detail ? '<button type="button" class="row-toggle" aria-expanded="false" title="' + T('Open the details under the row') + '" aria-label="' + T('Open the details under the row') + '"><span class="row-chevron"></span></button>' : ''; }
  function copyFrom(button) {
    copyText(button.getAttribute('data-copy'));
    var text = button.textContent;
    button.textContent = T('Copied!');
    setTimeout(function () { button.textContent = text; }, 1200);
  }

  /* ════════════════════════════ ALL SERVICES ════════════════════════ */
  setHeader('services-header', T('All Services'), T('Every resource by service, with the properties of each one'),
    '<span class="chip blue">' + fmt((d.services || {}).Total) + ' ' + T('resources') + '</span><span class="chip">' + fmt((d.services || {}).Types) + ' ' + T('services') + '</span>');
  function tableCard(prefix, search) {
    return '<div class="card"><div class="table-toolbar"><div class="table-search"><span class="table-search-icon">' + iconSvg('search', 14) + '</span>' +
      '<input type="text" id="' + prefix + '-global-search" placeholder="' + esc(search) + '"/></div><div class="table-active-filters" id="' + prefix + '-active-filters"></div></div>' +
      '<div class="table-scroll"><table class="aer-table" id="' + prefix + '-table"><colgroup id="' + prefix + '-colgroup"></colgroup><thead id="' + prefix + '-thead"></thead><tbody id="' + prefix + '-tbody"></tbody></table></div>' +
      '<div class="pager" id="' + prefix + '-pager"></div></div>';
  }
  function tableIds(prefix) {
    return { thead: prefix + '-thead', tbody: prefix + '-tbody', colgroup: prefix + '-colgroup', pager: prefix + '-pager', tags: prefix + '-active-filters', search: prefix + '-global-search' };
  }
  (function () {
    var list = document.getElementById('services-list'), box = document.getElementById('services-table'), find = document.getElementById('services-search');
    if (!list || missing('services')) return;
    withServices(function (all) {
      var current = null;
      function paintList() {
        var q = lower(find.value).trim(), last = '';
        list.innerHTML = all.list.map(function (s, i) {
          if (q && (lower(T(s.Service)) + ' ' + s.Type + ' ' + lower(T(s.Category))).indexOf(q) === -1) return '';
          var head = s.Category !== last ? '<div class="service-group">' + esc(T(s.Category)) + '</div>' : '';
          last = s.Category;
          return head + '<button type="button" class="service-item' + (s === current ? ' on' : '') + '" data-index="' + i + '"' + (s === current ? ' aria-current="true"' : '') + '>' + iconSvg(iconName(s.Type), 15) +
            '<span>' + esc(T(s.Service)) + '</span><span class="service-count">' + fmt(s.Count) + '</span></button>';
        }).join('') || '<div class="empty-state">' + T('No service matches.') + '</div>';
      }
      function show(service) {
        current = service;
        paintList();
        var prefix = 'svc-' + cssName(service.Type.replace(/^microsoft\./, '').replace(/[/.]/g, '-')), fields = toArr(service.Fields);
        box.innerHTML = '<div class="service-title"><h2 class="section-title">' + esc(T(service.Service)) + '</h2><span class="cell-mono cell-muted">' + esc(service.Type) + '</span></div>' + tableCard(prefix, T('Search resources...'));
        initDataTable({
          ids: tableIds(prefix),
          data: service.Items.map(function (item) {
            var row = { id: item.Id, name: item.Name, subscription: item.SubscriptionName, rg: item.ResourceGroup, location: item.Location };
            fields.forEach(function (f, i) { row['f' + i] = ''; });
            toArr(item.Details).forEach(function (f) { row['f' + fields.indexOf(f.label)] = f.value; });
            return row;
          }),
          columns: [{ key: 'name', label: T('Name'), width: 200 }, { key: 'rg', label: T('Resource Group'), width: 150 }, { key: 'location', label: T('Region'), width: 110 }]
            .concat(fields.map(function (f, i) { return { key: 'f' + i, label: T(f), width: 140, hidden: i > 4, tr: true }; }))
            .concat([{ key: 'subscription', label: T('Subscription'), width: 160, hidden: true }, { key: '_actions', label: '', width: 100, noFilter: true, render: function (r) { return portalLink(r.id); } }])
        });
      }
      list.addEventListener('click', function (e) {
        var button = e.target.closest('.service-item');
        if (!button) return;
        var service = all.list[+button.getAttribute('data-index')];
        closePanel(); show(service);
        try { history.replaceState(null, '', '#' + service.Type); } catch (err) {}
        if (narrow.matches) box.scrollIntoView();
      });
      find.addEventListener('input', paintList);
      var wanted = lower(decodeURIComponent(location.hash.slice(1)));
      var first = all.list.filter(function (s) { return s.Type === wanted; })[0] || all.list[0];
      if (first) show(first); else { paintList(); box.innerHTML = '<div class="card"><div class="empty-state">' + T('No data available.') + '</div></div>'; }
    });
  })();

  function tiles(id, list) {
    var box = document.getElementById(id);
    if (box) box.innerHTML = list.map(function (t) {
      return '<div class="stat-tile"><div class="stat-tile-label">' + t.label + '</div><div class="stat-tile-value">' + t.value + '</div>' + (t.sub ? '<div class="stat-tile-sub">' + t.sub + '</div>' : '') + '</div>';
    }).join('');
  }
  function ran(group, check) { return toArr((d[group] || {}).FailedChecks).indexOf(check) === -1; }
  function countOf(group, check, value) { return ran(group, check) ? fmt(value) : '—'; }

  /* ════════════════════════════ SERVICE HEALTH ══════════════════════ */
  var EVENT_TYPES = { ServiceIssue: 'Service issue', PlannedMaintenance: 'Planned maintenance', HealthAdvisory: 'Health advisory', SecurityAdvisory: 'Security advisory', Retirement: 'Retirement', EmergingIssues: 'Emerging issue' };
  if (pageKey === 'servicehealth') (function () {
    var health = d.serviceHealth || {}, events = toArr(health.Events), retirements = toArr(health.Retirements), tickets = toArr(health.Tickets);
    var active = events.filter(function (e) { return e.Status === 'Active'; }), soon = new Date(Date.now() + 90 * 864e5).toISOString().slice(0, 10);
    setHeader('health-header', T('Service Health'), T('Events of Azure that affect the subscriptions, services that will be retired and support requests'), '<span class="chip ' + (active.length ? 'warn' : 'good') + '">' + countOf('serviceHealth', 'Service Health', active.length) + ' ' + T('active events') + '</span>');
    tiles('health-tiles', [
      { label: T('Active service issues'), value: countOf('serviceHealth', 'Service Health', active.filter(function (e) { return e.Type === 'ServiceIssue'; }).length) },
      { label: T('Planned maintenance'), value: countOf('serviceHealth', 'Service Health', active.filter(function (e) { return e.Type === 'PlannedMaintenance'; }).length) },
      { label: T('Resources with a retirement'), value: countOf('serviceHealth', 'Retirements', retirements.length), sub: retirements.filter(function (r) { return r.RetiresOn && r.RetiresOn <= soon; }).length + ' ' + T('in the next 90 days') },
      { label: T('Open support requests'), value: countOf('serviceHealth', 'Support requests', tickets.filter(function (t) { return !/closed/i.test(t.Status); }).length) }
    ]);
    initDataTable({
      ids: tableIds('events'), emptyText: T('No events in the last 90 days.'),
      data: events.map(function (e) { return { title: e.Title, type: EVENT_TYPES[e.Type] || e.Type, status: e.Status, services: toArr(e.AzureServices).join(', '), regions: toArr(e.Regions).join(', '), start: e.Started, end: e.Ended, tracking: e.TrackingId, subscriptions: toArr(e.Subscriptions), summary: e.Summary }; }),
      columns: [
        { key: 'title', label: T('Title'), width: 330 }, { key: 'type', label: T('Type'), width: 150, tr: true },
        { key: 'status', label: T('Status'), width: 110, tr: true, render: function (r) { return '<span class="status-pill"><span class="status-dot ' + (r.status === 'Active' ? 'warn' : 'ok') + '"></span>' + esc(T(r.status)) + '</span>'; } },
        { key: 'services', label: T('Services'), width: 180 }, { key: 'regions', label: T('Regions'), width: 130 }, { key: 'start', label: T('Start'), width: 130 }, { key: 'end', label: T('End'), width: 130, hidden: true }, { key: 'tracking', label: T('Tracking ID'), width: 110, hidden: true }
      ],
      detail: function (r) {
        return '<div class="res-detail">' + section(T('Subscriptions'), '<div class="pill-row">' + r.subscriptions.map(function (s) { return '<span class="pill">' + esc(s) + '</span>'; }).join('') + '</div>') +
          section(T('Message from Microsoft'), '<div class="res-detail-text">' + (safeHtml(r.summary) || '—') + '</div>') + '</div>';
      }
    });
    initDataTable({
      ids: tableIds('retire'), emptyText: T('No resource uses a service that will be retired.'),
      data: retirements.map(function (r) { return { date: r.RetiresOn, service: r.Service, problem: r.Problem, resource: r.Resource, type: r.ResourceType, impact: r.Impact, subscription: r.SubscriptionName, id: r.ResourceId, solution: r.Solution, link: r.HelpUrl }; }),
      columns: [
        { key: 'date', label: T('Retires on'), width: 110, render: function (r) { return r.date ? '<span class="' + (r.date <= soon ? 'text-warn' : '') + '">' + esc(r.date) + '</span>' : '—'; } },
        { key: 'service', label: T('Service'), width: 170 }, { key: 'problem', label: T('Recommendation'), width: 280 }, { key: 'resource', label: T('Resource'), width: 170 },
        { key: 'impact', label: T('Impact'), width: 90, tr: true, render: function (r) { return impactBadge(r.impact); } }, { key: 'subscription', label: T('Subscription'), width: 160 },
        { key: '_actions', label: '', width: 100, noFilter: true, render: function (r) { return portalLink(r.id); } }
      ],
      detail: function (r) {
        return '<div class="res-detail">' + section(T('Recommended action'), '<div class="res-detail-text">' + esc(r.solution || '—') + (/^https:\/\//i.test(r.link || '') ? ' <a href="' + esc(r.link) + '" target="_blank" rel="noopener">' + T('Documentation') + '</a>' : '') + '</div>') +
          section(T('Resource ID'), idBlock(r.id)) + '</div>';
      }
    });
    initDataTable({
      ids: tableIds('tickets'), emptyText: T('No support requests.'),
      data: tickets.map(function (t) { return { name: t.Title, ticket: t.Ticket, service: t.Service, severity: t.Severity, status: t.Status, plan: t.SupportPlan, created: t.CreatedOn, changed: t.LastChange, subscription: t.SubscriptionName }; }),
      columns: [
        { key: 'name', label: T('Title'), width: 300 }, { key: 'ticket', label: T('Request'), width: 160 }, { key: 'service', label: T('Service'), width: 170 }, { key: 'severity', label: T('Severity'), width: 100, tr: true }, { key: 'status', label: T('Status'), width: 100, tr: true },
        { key: 'created', label: T('Created on'), width: 130 }, { key: 'changed', label: T('Last change date'), width: 130, hidden: true }, { key: 'plan', label: T('Support plan'), width: 130, hidden: true }, { key: 'subscription', label: T('Subscription'), width: 160 }
      ]
    });
  })();

  /* ════════════════════════════ BACKUP ══════════════════════════════ */
  if (pageKey === 'backup') (function () {
    var backup = d.backup || {}, items = toArr(backup.Items), open = toArr(backup.Unprotected), known = backup.Unprotected != null, bad = items.filter(backupProblem);
    var total = backup.TotalVMs || 0, percent = total ? Math.round((total - open.length) / total * 100) : 0;
    setHeader('backup-header', T('Backup'), T('Items that Azure Backup protects, and virtual machines without a backup'), known && open.length ? '<span class="chip warn">' + fmt(open.length) + ' ' + T('machines without a backup') + '</span>' : '');
    tiles('backup-tiles', [
      { label: T('Protected items'), value: countOf('backup', 'Backup items', items.length) }, { label: T('Items that need attention'), value: countOf('backup', 'Backup items', bad.length) },
      { label: T('Machines without a backup'), value: known ? fmt(open.length) : '—' }, { label: T('Machines with a backup'), value: known && total ? percent + '%' : '—' }
    ]);
    initDataTable({
      ids: tableIds('unprot'), emptyText: known ? T('Every virtual machine has a backup.') : T('Not collected. This section failed in this run.'),
      data: open.map(function (r) { return { name: r.Name, subscription: r.SubscriptionName, rg: r.ResourceGroup, location: r.Location, id: r.Id }; }),
      columns: [{ key: 'name', label: T('Machine'), width: 220 }, { key: 'subscription', label: T('Subscription'), width: 200 }, { key: 'rg', label: T('Resource Group'), width: 200 }, { key: 'location', label: T('Region'), width: 130 }, { key: '_actions', label: '', width: 100, noFilter: true, render: function (r) { return portalLink(r.id); } }]
    });
    initDataTable({
      ids: tableIds('backup'), emptyText: T('No protected items.'),
      data: items.map(function (r) { return { name: r.Name, workload: r.Workload, vault: r.Vault, policy: r.BackupPolicy, health: r.Health, state: r.State, last: r.LastStatus, date: r.LastBackup, point: r.LastPoint, subscription: r.SubscriptionName, id: r.SourceId || r.Id, bad: backupProblem(r) }; }),
      columns: [
        { key: 'name', label: T('Item'), width: 190 }, { key: 'workload', label: T('Workload'), width: 130 }, { key: 'vault', label: T('Vault'), width: 170 }, { key: 'policy', label: T('Backup policy'), width: 160 },
        { key: 'state', label: T('State'), width: 160, tr: true, render: function (r) { return '<span class="status-pill"><span class="status-dot ' + (r.bad ? 'bad' : 'ok') + '"></span>' + esc(T(r.state || '—')) + '</span>'; } },
        { key: 'last', label: T('Last backup'), width: 120, tr: true }, { key: 'point', label: T('Last recovery point'), width: 150 }, { key: 'health', label: T('Health'), width: 120, tr: true, hidden: true }, { key: 'subscription', label: T('Subscription'), width: 160, hidden: true },
        { key: '_actions', label: '', width: 100, noFilter: true, render: function (r) { return portalLink(r.id); } }
      ]
    });
  })();

  /* ════════════════════════════ CAPACITY ════════════════════════════ */
  if (pageKey === 'capacity') (function () {
    var capacity = d.capacity || {}, quotas = toArr(capacity.Quotas), storage = toArr(capacity.Storage), offers = toArr(capacity.Reservations);
    var near = quotas.filter(function (q) { return q.Percent >= 80; }), used = storage.reduce(function (a, s) { return a + (s.UsedGB || 0); }, 0);
    var currencies = {}; offers.forEach(function (o) { currencies[o.Currency] = 1; });
    var one = Object.keys(currencies).length === 1, best = {};
    /* Azure can recommend the same machines for 1 year and for 3 years, so only the best of them counts */
    offers.forEach(function (o) { var k = [o.SubscriptionName, o.Sku, o.ResourceType, o.Location].join('|'); best[k] = Math.max(best[k] || 0, o.Savings || 0); });
    var saving = Object.keys(best).reduce(function (a, k) { return a + best[k]; }, 0);
    var size = function (gb) { return gb >= 1024 ? (gb / 1024).toLocaleString(LANG, { maximumFractionDigits: 1 }) + ' TB' : Number(gb).toLocaleString(LANG, { maximumFractionDigits: 1 }) + ' GB'; };
    setHeader('capacity-header', T('Capacity & Reservations'), T('Compute quotas, size of the storage accounts and reservations that Azure recommends'), near.length ? '<span class="chip warn">' + fmt(near.length) + ' ' + T('quotas above 80%') + '</span>' : '');
    tiles('capacity-tiles', [
      { label: T('Quotas above 80%'), value: countOf('capacity', 'Quotas', near.length) }, { label: T('Used storage'), value: ran('capacity', 'Storage capacity') ? size(used) : '—', sub: fmt(storage.length) + ' ' + T('storage accounts') },
      { label: T('Recommended reservations'), value: countOf('capacity', 'Reservations', offers.length) }, { label: T('Possible saving with reservations'), value: offers.length && one ? money(saving, 0, offers[0].Currency) : '—', sub: T('in the period that Azure analyzed') }
    ]);
    function bar(r) { return '<div class="quota"><div class="bar-track"><div class="bar-fill" style="width:' + Math.min(100, r.percent) + '%;background:' + (r.percent >= 90 ? 'var(--bad)' : (r.percent >= 80 ? 'var(--warn)' : 'var(--c1)')) + '"></div></div><span>' + r.percent.toLocaleString(LANG) + '%</span></div>'; }
    initDataTable({
      ids: tableIds('quota'), emptyText: T('No quota is in use.'),
      data: quotas.map(function (q) { return { name: q.Quota, location: q.Location, used: q.Used, limit: q.Limit, percent: q.Percent, subscription: q.SubscriptionName }; }),
      columns: [
        { key: 'name', label: T('Quota'), width: 250 }, { key: 'location', label: T('Region'), width: 120 }, { key: 'percent', label: T('Use'), width: 190, noFilter: true, render: bar },
        { key: 'used', label: T('Used'), width: 90, render: function (r) { return fmt(r.used); } }, { key: 'limit', label: T('Limit'), width: 90, render: function (r) { return fmt(r.limit); } }, { key: 'subscription', label: T('Subscription'), width: 180 }
      ]
    });
    initDataTable({
      ids: tableIds('offer'), emptyText: T('Azure recommends no reservation.'),
      data: offers.map(function (o) { return { name: o.Sku, type: o.ResourceType, location: o.Location, term: { P1Y: '1 year', P3Y: '3 years', P5Y: '5 years' }[o.Term] || o.Term, quantity: o.Quantity, now: o.CostNow, reserved: o.CostReserved, saving: o.Savings, currency: o.Currency, look: String(o.LookBack || '').replace(/^Last(\d+)Days$/, 'Last $1 days'), subscription: o.SubscriptionName }; }),
      columns: [
        { key: 'name', label: 'SKU', width: 170 }, { key: 'type', label: T('Type'), width: 140 }, { key: 'location', label: T('Region'), width: 110 }, { key: 'term', label: T('Term'), width: 90, tr: true }, { key: 'quantity', label: T('Quantity'), width: 90 },
        { key: 'now', label: T('Cost now'), width: 130, noFilter: true, render: function (r) { return r.now == null ? '—' : money(r.now, 2, r.currency); } }, { key: 'reserved', label: T('Cost reserved'), width: 130, noFilter: true, render: function (r) { return r.reserved == null ? '—' : money(r.reserved, 2, r.currency); } },
        { key: 'saving', label: T('Saving'), width: 120, noFilter: true, render: function (r) { return r.saving == null ? '—' : '<strong>' + money(r.saving, 2, r.currency) + '</strong>'; } }, { key: 'look', label: T('Period'), width: 120, hidden: true, tr: true }, { key: 'subscription', label: T('Subscription'), width: 160 }
      ]
    });
    initDataTable({
      ids: tableIds('store'), emptyText: T('No data available.'),
      data: storage.map(function (s) { return { name: s.Name, used: s.UsedGB, location: s.Location, rg: s.ResourceGroup, subscription: s.SubscriptionName, id: s.Id }; }),
      columns: [
        { key: 'name', label: T('Storage account'), width: 220 }, { key: 'used', label: T('Used capacity'), width: 130, noFilter: true, render: function (r) { return size(r.used); } }, { key: 'location', label: T('Region'), width: 120 }, { key: 'rg', label: T('Resource Group'), width: 170 }, { key: 'subscription', label: T('Subscription'), width: 180 },
        { key: '_actions', label: '', width: 100, noFilter: true, render: function (r) { return portalLink(r.id); } }
      ]
    });
  })();
'@
}
