# The diagrams of the Topology page. This text is part of the script in Script.ps1, so it uses its variables and functions.
# Each view gives a scene, which is a list of boxes and links with their positions. The page draws the scene as SVG,
# and the export to draw.io writes the same scene, so the two always show the same.
function Get-AerTopologyJs {
    return @'

  /* ════════════════════════════ TOPOLOGY ════════════════════════════ */
  (function () {
    var wrap = document.getElementById('topo-graph');
    if (!wrap || missing('topology')) return;
    var byRef = function (id) { return document.getElementById(id); };
    var LOOK = {
      net:      { fill: '--s1',    line: '--c1', text: '--tx' }, hub:   { fill: '--c1-bg', line: '--c1', text: '--tx' }, wan: { fill: '--c3-bg', line: '--c3', text: '--tx' },
      subnet:   { fill: '--s2',    line: '--ln', text: '--tx' }, res:   { text: '--tx' }, note: { text: '--mu' }, title: { text: '--tx' },
      site:     { fill: '--c4-bg', line: '--c4', text: '--tx' }, away:  { fill: '--s2',    line: '--c8', text: '--tx' },
      frame:    { fill: '--s1',    line: '--ln2', text: '--tx' }, group: { fill: '--s2',   line: '--ln', text: '--tx' },
      entry:    { fill: '--c4-bg', line: '--c4', text: '--tx' }, front: { fill: '--c1-bg', line: '--c1', text: '--tx' }, rule: { fill: '--s2', line: '--ln2', text: '--tx' },
      pool:     { fill: '--c2-bg', line: '--c2', text: '--tx' }, target: { fill: '--c3-bg', line: '--c3', text: '--tx' }
    };
    var STATE = { ok: '--ok', bad: '--err', plain: '--mu', gateway: '--warn', other: '--c2' };
    var PAD = 24, view = 'network', scale = 1, scene = null, selSub = new Set(), selRg = new Set(), selName = new Set(), level = '', peerMode = 'auto', pinned = '', nodes = {};

    function cut(text, width, size) { var max = Math.floor(width / (size * 0.56)); text = String(text || ''); return text.length > max ? text.slice(0, Math.max(1, max - 1)) + '…' : text; }
    function Scene() { this.boxes = []; this.links = []; this.w = 0; this.h = 0; }
    Scene.prototype.box = function (kind, x, y, w, h, title, more) {
      var b = { kind: kind, x: x, y: y, w: w, h: h, title: title, n: this.boxes.length };
      for (var k in more || {}) b[k] = more[k];
      this.boxes.push(b);
      this.w = Math.max(this.w, x + w + PAD); this.h = Math.max(this.h, y + h + PAD);
      return b;
    };
    Scene.prototype.link = function (from, to, points, more) {
      var l = { from: from, to: to, points: points };
      for (var k in more || {}) l[k] = more[k];
      points.forEach(function (p) { this.w = Math.max(this.w, p[0] + PAD); this.h = Math.max(this.h, p[1] + PAD); }, this);
      this.links.push(l);
    };
    function entryOf(title, type, icon, pairs, links) {
      return {
        title: title, type: type, icon: icon,
        summary: pairs.filter(function (p) { return p[1]; }).map(function (p) { return { label: p[0], html: esc(p[1]) }; }),
        html: links && links.length ? section(T('Resources') + ' (' + links.length + ')', '<div class="panel-links">' + links.map(function (r) {
          return '<button type="button" class="panel-link" data-open-id="' + esc(r.id) + '">' + iconSvg(iconName(r.type), 15) + '<span>' + esc(r.name) + '</span><span class="cell-muted">' + esc(r.note || '') + '</span></button>';
        }).join('') + '</div>') : '<div></div>'
      };
    }

    /* ── Networks ── */
    var NET_W = 268, LINE = 19, MAX_LINES = 6;
    function subnetHeight(s) {
      if (level === 'networks') return 0;
      var n = level === 'resources' ? toArr(s.Resources).length : 0;
      return 40 + (n ? Math.min(n, MAX_LINES) * LINE + (n > MAX_LINES ? LINE : 0) + 6 : 0);
    }
    function netHeight(n) {
      if (level === 'networks' || !n.Subnets) return 58;
      return toArr(n.Subnets).reduce(function (a, s) { return a + subnetHeight(s) + 6; }, 58) + 4;
    }
    function drawNet(sc, n, x, y, kind) {
      var h = netHeight(n), parent = sc.box(kind, x, y, NET_W, h, n.Name, { sub: toArr(n.AddressSpace).join(', '), note: [n.peers ? fmt(n.peers) + ' ' + (n.peers === 1 ? T('peering') : T('peerings')) : '', n.SubscriptionName].filter(Boolean).join(' · '), net: lower(n.Id), row: y, icon: n.Subnets ? 'vnets' : 'gateway', id: n.Id, type: n.Subnets ? 'microsoft.network/virtualnetworks' : 'microsoft.network/virtualhubs' });
      if (level === 'networks') return parent;
      var top = y + 58;
      toArr(n.Subnets).forEach(function (s) {
        var list = toArr(s.Resources), sh = subnetHeight(s), marks = [s.Prefix, s.Nsg ? 'NSG' : '', s.RouteTable ? 'UDR' : '', s.NatGateway ? 'NAT' : ''].filter(Boolean).join(' · ');
        var box = sc.box('subnet', x + 8, top, NET_W - 16, sh, s.Name, { sub: marks, parent: parent, entry: function () {
          return entryOf(s.Name, 'microsoft.network/virtualnetworks/subnets', 'vnets', [[T('VNet'), n.Name], [T('Prefix'), s.Prefix], ['NSG', s.Nsg], [T('Route table (UDR)'), s.RouteTable], [T('NAT gateway'), s.NatGateway], [T('Delegation'), s.Delegation]],
            list.map(function (r) { return { id: r.Id, name: r.Name, type: r.Type, note: r.Address }; }));
        } });
        if (level === 'resources') {
          list.slice(0, MAX_LINES).forEach(function (r, i) { sc.box('res', x + 14, top + 36 + i * LINE, NET_W - 28, LINE, r.Name, { icon: iconName(r.Type), side: r.Address, id: r.Id, type: r.Type, parent: box }); });
          if (list.length > MAX_LINES) sc.box('note', x + 14, top + 36 + MAX_LINES * LINE, NET_W - 28, LINE, '+' + (list.length - MAX_LINES) + ' ' + T('more'), { parent: box, entry: box.entry });
        }
        top += sh + 6;
      });
      return parent;
    }
    function networkScene(topo) {
      var sc = new Scene(), nets = toArr(topo.Networks).filter(visible), hubs = toArr(topo.Hubs).filter(visible), all = nets.concat(hubs), key = {}, near = {};
      all.forEach(function (n) { key[lower(n.Id)] = n; near[lower(n.Id)] = []; });
      var peerings = toArr(topo.Peerings).filter(function (p) { return key[lower(p.From)]; });
      /* A network outside the report shows only its name */
      peerings.forEach(function (p) {
        var to = lower(p.To);
        if (!key[to] && !filtered()) { key[to] = { Id: p.To, Name: p.RemoteName, SubscriptionName: T('Outside this report'), AddressSpace: [], Subnets: null, away: true }; near[to] = []; all.push(key[to]); }
      });
      peerings = peerings.filter(function (p) { return key[lower(p.To)]; });
      peerings.forEach(function (p) { near[lower(p.From)].push(lower(p.To)); near[lower(p.To)].push(lower(p.From)); });
      all.forEach(function (n) { n.peers = new Set(near[lower(n.Id)]).size; });

      var gatewayNet = {}, siteOf = {};
      toArr(topo.Gateways).forEach(function (g) { gatewayNet[lower(g.Id)] = lower(g.Network); });
      hubs.forEach(function (h) { gatewayNet[lower(h.Id)] = lower(h.Id); });
      toArr(topo.Sites).forEach(function (s) { siteOf[lower(s.Id)] = s; });
      var linksOf = {}, usedSite = {}, between = [];
      toArr(topo.Connections).forEach(function (c) {
        var net = gatewayNet[lower(c.From)], site = siteOf[lower(c.To)];
        if (site) { usedSite[lower(site.Id)] = true; if (key[net]) (linksOf[net] = linksOf[net] || []).push({ site: site, connection: c }); }
        else if (key[net] && key[gatewayNet[lower(c.To)]]) between.push({ From: net, To: gatewayNet[lower(c.To)], connection: c });
      });

      /* Each hub gets the networks around it. The network with the most peerings goes first. */
      var order = Object.keys(key).sort(function (a, b) { return near[b].length - near[a].length || (linksOf[b] || []).length - (linksOf[a] || []).length || (key[a].Name < key[b].Name ? -1 : 1); });
      var taken = {}, groups = [], alone = [];
      order.forEach(function (id) {
        if (taken[id]) return;
        if (!near[id].length && !(linksOf[id] || []).length) { alone.push(id); taken[id] = true; return; }
        taken[id] = true;
        var spokes = near[id].filter(function (o, i, list) {
          if (taken[o] || list.indexOf(o) !== i) return false;
          var own = near[o].filter(function (x) { return x !== id && !taken[x] && near[x].length === 1; });
          return own.length < 2 && !(linksOf[o] || []).length;
        });
        spokes.forEach(function (o) { taken[o] = true; });
        groups.push({ hub: id, spokes: spokes.sort(function (a, b) { return key[a].Name < key[b].Name ? -1 : 1; }) });
      });

      var y = PAD, boxOf = {}, treeEdge = {}, gap = 40, most = Math.max.apply(null, groups.map(function (g) { return g.spokes.length; }).concat([alone.length, 1]));
      var cols = Math.max(2, Math.min(6, Math.ceil(Math.sqrt(most * 1.6)))), left = PAD + 34, wide = left + cols * (NET_W + gap) - gap;
      function rows(ids, top, place) {
        for (var i = 0; i < ids.length; i += cols) {
          var row = ids.slice(i, i + cols), tall = 0;
          row.forEach(function (id, c) { place(id, left + c * (NET_W + gap), top); tall = Math.max(tall, netHeight(key[id])); });
          top += tall + 64;
        }
        return top;
      }
      function drawSites(net, list, x, top) {
        list.forEach(function (l, i) {
          var s = l.site, sy = top + i * 72, bad = /^(notconnected|disconnected|unknown)$/i.test(l.connection.State);
          var box = sc.box('site', x, sy, 214, 58, s.Name, { sub: s.Kind === 'ExpressRoute' ? [s.Provider, s.Bandwidth ? s.Bandwidth + ' Mbps' : ''].filter(Boolean).join(' · ') : [s.Address, toArr(s.AddressSpace).join(', ')].filter(Boolean).join(' · '), note: s.Kind === 'ExpressRoute' ? 'ExpressRoute' : T('On-premises'), icon: 'gateway', id: s.Id, type: typeOfId(s.Id) });
          var to = boxOf[net], my = sy + 29, ty = Math.min(to.y + to.h - 14, Math.max(to.y + 14, my)), mid = (x + 214 + to.x) / 2;
          sc.link(box, to, [[x + 214, my], [mid, my], [mid, ty], [to.x, ty]], { state: bad ? 'bad' : 'ok', dash: bad, title: l.connection.Name + ' · ' + T(l.connection.State || '—'), label: l.connection.Name, open: l.connection.Id });
        });
      }
      groups.forEach(function (g) {
        var hub = key[g.hub], sites = linksOf[g.hub] || [], hubX = sites.length ? PAD + 214 + 150 : Math.max(left, (Math.min(wide, left + g.spokes.length * (NET_W + gap)) - NET_W) / 2);
        boxOf[g.hub] = drawNet(sc, hub, hubX, y, hub.away ? 'away' : (hub.Subnets ? 'hub' : 'wan'));
        drawSites(g.hub, sites, PAD, y);
        var hubBox = boxOf[g.hub], bottom = y + Math.max(hubBox.h, sites.length * 72), bend = bottom + 14, middle = hubBox.x + hubBox.w / 2;
        hubBox.hub = true; hubBox.group = g.hub;
        y = rows(g.spokes, bottom + 80, function (id, x, top) {
          var n = key[id], box = boxOf[id] = drawNet(sc, n, x, top, n.away ? 'away' : (n.Subnets ? 'net' : 'wan')), bus = top - 20, cx = x + NET_W / 2;
          var peer = peerings.filter(function (p) { var a = lower(p.From), b = lower(p.To); return (a === id && b === g.hub) || (b === id && a === g.hub); })[0], bad = peer.State && !/^connected$/i.test(peer.State);
          box.group = g.hub;
          treeEdge[lower(peer.From) + '|' + lower(peer.To)] = true;
          sc.link(hubBox, box, [[middle, hubBox.y + hubBox.h], [middle, bend], [PAD + 8, bend], [PAD + 8, bus], [cx, bus], [cx, top]], { state: bad ? 'bad' : (peer.GatewayTransit ? 'gateway' : 'ok'), dash: bad, last: true, title: hub.Name + ' ↔ ' + n.Name + ' · ' + T(peer.State || '—') + (peer.GatewayTransit ? ' ' + T('· gateway transit') : '') });
        }) + 16;
        if (!g.spokes.length) y = bottom + 40;
      });
      if (alone.length) {
        if (groups.length) { sc.box('title', left, y, 420, 24, T('Networks without a peering'), {}); y += 34; }
        y = rows(alone, y, function (id, x, top) { boxOf[id] = drawNet(sc, key[id], x, top, key[id].Subnets ? 'net' : 'wan'); });
      }
      /* The other links use the space between the columns and above the rows, so no line goes over a box.
         Links with the same lane share their first part, like the branches of a tree. */
      var lane = 0, outer = Math.max.apply(null, sc.boxes.map(function (b) { return b.x + b.w; }).concat([0])) + 44;
      function route(a, b, k) {
        var o = (k % 8) * 4, side = outer + o, points = [[a.x + a.w, a.y + 22 + o]], above = b.row - 26 - o, down = b.x + b.w / 2 + 24 + (k % 8) * 8;
        if (a.hub) points.push([side, a.y + 22 + o]);
        else {
          var gx = a.x + a.w + 6 + o;
          points.push([gx, a.y + 22 + o]);
          if (a.group !== b.group || b.hub) points.push([gx, a.row - 26 - o], [side, a.row - 26 - o]);
          else side = gx;
        }
        return points.concat(b.hub ? [[side, b.y + 22 + o], [b.x + b.w, b.y + 22 + o]] : [[side, above], [down, above], [down, b.y]]);
      }
      sc.route = route;
      peerings.filter(function (p) { return !treeEdge[lower(p.From) + '|' + lower(p.To)]; }).map(function (p) { return { a: lower(p.From), b: lower(p.To), state: /^connected$/i.test(p.State) ? 'other' : 'bad', text: T(p.State || '—') }; })
        .concat(between.map(function (c) { return { a: c.From, b: c.To, state: /^connected$/i.test(c.connection.State) ? 'gateway' : 'bad', text: c.connection.Name, open: c.connection.Id }; }))
        .forEach(function (e) {
          var a = boxOf[e.a], b = boxOf[e.b];
          if (!a || !b || a === b) return;
          sc.link(a, b, route(a, b, lane++), { state: e.state, dash: e.state === 'bad', peer: true, title: key[e.a].Name + ' ↔ ' + key[e.b].Name + ' · ' + e.text, open: e.open });
        });
      var idle = filtered() ? [] : toArr(topo.Sites).filter(function (s) { return !usedSite[lower(s.Id)]; });
      if (idle.length) {
        sc.box('title', left, y, 420, 24, T('Gateways and circuits without a connection'), {}); y += 34;
        idle.forEach(function (s, i) { sc.box('site', left + (i % cols) * (NET_W + gap), y + Math.floor(i / cols) * 74, 214, 58, s.Name, { sub: s.Address || s.Provider, icon: 'gateway', id: s.Id, type: typeOfId(s.Id) }); });
      }
      return sc;
    }

    /* ── Load balancers ── */
    var fronts = {};
    toArr((d.loadBalancers || {}).Balancers).forEach(function (b) { toArr(b.Frontends).forEach(function (f) { if (f.Address) fronts[lower(f.Address)] = b; }); });
    /* Only Traffic Manager gives the state of an endpoint. For the others the text is the probe, which says how Azure checks and not the result. */
    function healthState(text) { return /^(degraded|stopped|disabled|inactive)$/i.test(text) ? 'bad' : (/^online$/i.test(text) ? 'ok' : 'plain'); }
    function balancerScene() {
      var sc = new Scene(), y = PAD, X = [PAD + 14, PAD + 196, PAD + 430, PAD + 654, PAD + 872], W = [142, 194, 184, 178, 226];
      toArr((d.loadBalancers || {}).Balancers).filter(visible).forEach(function (b) {
        var rules = toArr(b.Endpoints), entries = toArr(b.Frontends), pools = [], byPool = {};
        rules.forEach(function (r) {
          var name = r.Group || r.Name;
          if (!byPool[name]) { byPool[name] = { name: name, rules: [], targets: [], seen: {}, count: 0 }; pools.push(byPool[name]); }
          var pool = byPool[name], targets = toArr(r.Targets).length ? toArr(r.Targets) : toArr(r.Servers).map(function (s) { return { Name: s, Address: '' }; });
          pool.rules.push(r); pool.count = Math.max(pool.count, r.ServerCount || 0);
          targets.forEach(function (t) { var k = lower(t.Id || t.Name); if (!pool.seen[k]) { pool.seen[k] = true; pool.targets.push(t); } });
        });
        if (!entries.length) entries = [{ Name: b.Name, Address: '', Public: null }];
        var top = y + 52, tall = pools.reduce(function (a, p) { return a + Math.max(p.rules.length * 48, p.targets.length * 34, 46) + 14; }, 0) || 60;
        tall = Math.max(tall, entries.length * 60);
        var frame = sc.box('frame', PAD, y, 1112, tall + 62, b.Name, { sub: T(b.Type) + ' · ' + b.ResourceGroup, note: b.SubscriptionName, icon: 'loadbalancers', id: b.Id, type: typeOfId(b.Id) });
        function join(from, to, more) { var x1 = from.x + from.w, y1 = from.y + from.h / 2, x2 = to.x, y2 = to.y + to.h / 2, m = (x1 + x2) / 2; more.over = true; more.arrow = true; sc.link(from, to, [[x1, y1], [m, y1], [m, y2], [x2, y2]], more); }
        var open = entries.some(function (f) { return f.Public; }), inside = entries.some(function (f) { return f.Public === false; }), sources = {}, step = tall / ((open ? 1 : 0) + (inside ? 1 : 0) || 1), at = 0;
        if (open) sources.a = sc.box('entry', X[0], top + step * (at++ + .5) - 22, W[0], 44, 'Internet', { icon: 'webapps', parent: frame });
        if (inside) sources.b = sc.box('entry', X[0], top + step * (at++ + .5) - 22, W[0], 44, T('Private network'), { icon: 'vnets', parent: frame });
        var front = {}, first = null;
        entries.forEach(function (f, i) {
          var box = front[lower(f.Name)] = sc.box('front', X[1], top + tall / entries.length * (i + .5) - 24, W[1], 48, f.Address || f.Name, { sub: f.Address ? f.Name : (f.SubnetId ? leafOf(f.SubnetId) : ''), icon: 'network', parent: frame, id: f.PublicIpId || b.Id });
          first = first || box;
          var from = f.Public ? sources.a : (f.Public === false ? sources.b : null);
          if (from) join(from, box, { state: 'plain' });
        });
        pools.forEach(function (p) {
          var h = Math.max(p.rules.length * 48, p.targets.length * 34, 46), box = sc.box('pool', X[3], top + h / 2 - 22, W[3], 44, p.name, { sub: T('Servers') + ': ' + fmt(p.count || p.targets.length), icon: 'vmscalesets', parent: frame, entry: function () {
            return entryOf(p.name, T('Backend pool'), 'vmscalesets', [[T('Load balancer'), b.Name], [T('Servers'), p.targets.map(function (t) { return t.Name; }).join(', ')]], p.targets.filter(function (t) { return t.Id; }).map(function (t) { return { id: t.Id, name: t.Name, type: typeOfId(t.Id), note: t.Address }; }));
          } });
          p.rules.forEach(function (r, i) {
            var state = healthState(r.Health || ''), ports = [r.Protocol, [r.FrontendPort, r.BackendPort].filter(Boolean).join(' → ')].filter(Boolean).join(' ');
            var rule = sc.box('rule', X[2], top + h / p.rules.length * (i + .5) - 21, W[2], 42, r.Name, { sub: ports, state: state, tip: T(r.Health || ''), parent: frame, entry: function () {
              return entryOf(r.Name, T('Rule'), 'loadbalancers', [[T('Load balancer'), b.Name], [T('Protocol'), r.Protocol], [T('Frontend port'), r.FrontendPort], [T('Backend port'), r.BackendPort], [T('Backend pool'), p.name], [T('Health'), r.Health]]);
            } });
            join(front[lower(r.Frontend)] || first, rule, { state: 'plain' });
            join(rule, box, { state: state });
          });
          p.targets.forEach(function (t, i) {
            var next = fronts[lower(String(t.Address || t.Name).replace(/:\d+$/, ''))], id = t.Id || (next && next !== b ? next.Id : '');
            var target = sc.box('target', X[4], top + h / p.targets.length * (i + .5) - 14, W[4], 28, t.Name, { side: next && next !== b ? '→ ' + next.Name : t.Address, icon: id ? iconName(typeOfId(id)) : 'network', parent: frame, id: id, type: typeOfId(id) });
            join(box, target, { state: 'plain' });
          });
          top += h + 14;
        });
        if (!pools.length) sc.box('note', X[2], top + 12, 300, 24, T('No endpoints / backends found'), { parent: frame });
        y += tall + 62 + 22;
      });
      return sc;
    }

    /* ── Subscriptions, resource groups and types ── */
    function resourceScene() {
      var sc = new Scene(), subs = {}, y = PAD, CARD = 244, COLS = 4;
      toArr(inv.ResourceList).forEach(function (r) {
        var sub = subName(r.subscriptionId), rg = r.resourceGroup || '—';
        if (!visible({ SubscriptionName: sub, ResourceGroup: rg, Name: '' })) return;
        var s = subs[sub] = subs[sub] || { id: '/subscriptions/' + r.subscriptionId, groups: {}, count: 0 }, g = s.groups[lower(rg)] = s.groups[lower(rg)] || { name: rg, types: {}, list: [] };
        s.count++; g.list.push(r); g.types[lower(r.type)] = (g.types[lower(r.type)] || 0) + 1;
      });
      Object.keys(subs).sort().forEach(function (name) {
        var s = subs[name], groups = Object.keys(s.groups).sort().map(function (k) { return s.groups[k]; }), top = y + 52, frame = sc.box('frame', PAD, y, COLS * (CARD + 12) + 12, 10, name, { sub: fmt(groups.length) + ' ' + T('resource groups') + ' · ' + fmt(s.count) + ' ' + T('resources'), icon: 'cloudstructure' });
        for (var i = 0; i < groups.length; i += COLS) {
          var tall = 0;
          groups.slice(i, i + COLS).forEach(function (g, c) {
            var types = Object.keys(g.types).sort(function (a, b) { return g.types[b] - g.types[a]; }), shown = types.slice(0, 8), h = 46 + shown.length * LINE + (types.length > 8 ? LINE : 0) + 6, x = PAD + 12 + c * (CARD + 12);
            var show = function () { return entryOf(g.name, T('Resource Group'), 'inventory', [[T('Subscription'), name], [T('Resources'), fmt(g.list.length)]], g.list.map(function (r) { return { id: r.id, name: r.name, type: r.type, note: leafOf(r.type) }; })); };
            var card = sc.box('group', x, top, CARD, h, g.name, { sub: fmt(g.list.length) + ' ' + T('resources'), parent: frame, entry: show });
            shown.forEach(function (t, n) { sc.box('res', x + 8, top + 42 + n * LINE, CARD - 16, LINE, t.replace(/^microsoft\./, ''), { icon: iconName(t), side: fmt(g.types[t]), parent: card, type: t, entry: show }); });
            if (types.length > 8) sc.box('note', x + 8, top + 42 + 8 * LINE, CARD - 16, LINE, '+' + (types.length - 8) + ' ' + T('types'), { parent: card, entry: show });
            tall = Math.max(tall, h);
          });
          top += tall + 12;
        }
        frame.h = top - y; sc.h = Math.max(sc.h, y + frame.h + PAD);
        y = top + 20;
      });
      return sc;
    }

    /* ── Drawing ── */
    var FONT = 'font-family="Poppins, Segoe UI, system-ui, sans-serif"';
    function v(name) { return 'var(' + name + ')'; }
    function text(x, y, size, color, value, more) { return '<text x="' + x + '" y="' + y + '" font-size="' + size + '" fill="' + v(color) + '" ' + FONT + (more || '') + '>' + esc(value) + '</text>'; }
    function mark(name, x, y, size, color) { return '<svg x="' + x + '" y="' + y + '" width="' + size + '" height="' + size + '" viewBox="0 0 24 24" fill="none" stroke="' + v(color) + '" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">' + (ICONS[name] || '') + '</svg>'; }
    /* Straight parts with round corners */
    function roundPath(points) {
      var out = 'M' + points[0].join(' ');
      for (var i = 1; i < points.length - 1; i++) {
        var a = points[i - 1], b = points[i], c = points[i + 1], la = Math.abs(b[0] - a[0]) + Math.abs(b[1] - a[1]), lc = Math.abs(c[0] - b[0]) + Math.abs(c[1] - b[1]), r = Math.min(8, la / 2, lc / 2);
        if (!r) continue;
        out += 'L' + (b[0] - (b[0] - a[0]) / la * r) + ' ' + (b[1] - (b[1] - a[1]) / la * r) + 'Q' + b.join(' ') + ' ' + (b[0] + (c[0] - b[0]) / lc * r) + ' ' + (b[1] + (c[1] - b[1]) / lc * r);
      }
      return out + 'L' + points[points.length - 1].join(' ');
    }
    function linkSvg(l) {
      var path = l.focus || l.peer ? roundPath : function (points) { return 'M' + points.map(function (p) { return p.join(' '); }).join('L'); }, color = v(STATE[l.state] || STATE.plain), dash = l.dash ? ' stroke-dasharray="5 4"' : '';
      var tip = l.title ? '<title>' + esc(l.title) + '</title>' : '', body;
      if (l.last && !l.focus) { var tail = l.points.slice(-2); body = '<path d="' + path(l.points.slice(0, -1)) + '" fill="none" stroke="' + v('--ln2') + '" stroke-width="1.4"/><path d="' + path(tail) + '" fill="none" stroke="' + color + '" stroke-width="2.4"' + dash + '/><circle cx="' + tail[1][0] + '" cy="' + tail[1][1] + '" r="3.6" fill="' + color + '"/>'; }
      else body = '<path d="' + path(l.points) + '" fill="none" stroke="' + color + '" stroke-width="' + (l.focus ? 2.6 : (l.state === 'plain' || l.peer ? 1.5 : 1.9)) + '" stroke-linejoin="round"' + dash + '/>';
      if (l.arrow || l.focus) {
        var end = l.points[l.points.length - 1], prev = l.points[l.points.length - 2], dx = Math.sign(end[0] - prev[0]), dy = dx ? 0 : Math.sign(end[1] - prev[1]), long = l.focus ? 11 : 8, half = l.focus ? 5.5 : 4;
        body += '<polygon points="' + [[1, 0], [long, half], [long, -half]].map(function (p) { return (end[0] - dx * p[0] - dy * p[1]) + ',' + (end[1] - dy * p[0] - dx * p[1]); }).join(' ') + '" fill="' + color + '"/>';
      }
      if (l.focus) body += '<circle cx="' + l.points[0][0] + '" cy="' + l.points[0][1] + '" r="4.5" fill="' + color + '"/>';
      if (l.label) body += text(l.points[0][0] + 6, l.points[0][1] - 5, 9.5, '--mu', cut(l.label, 128, 9.5));
      return '<g' + (l.open ? ' class="topo-hit" data-link="' + (l.n === undefined ? scene.links.indexOf(l) : l.n) + '"' : '') + '>' + tip + (l.open ? '<path d="' + path(l.points) + '" fill="none" stroke="transparent" stroke-width="12"/>' : '') + body + '</g>';
    }
    function boxSvg(b) {
      var look = LOOK[b.kind], small = b.kind === 'res' || b.kind === 'note', opens = b.entry || (b.id && !/^\/subscriptions\/[^/]+$/.test(b.id)), html = '', left = b.x + (b.icon ? (small ? 21 : 34) : 10), width = b.x + b.w - left - 8;
      var side = b.side ? cut(b.side, small ? 84 : 110, 9.5) : '', color = look.line && !/^--ln/.test(look.line) ? look.line : '--mu';
      if (look.fill) html += '<rect x="' + b.x + '" y="' + b.y + '" width="' + b.w + '" height="' + b.h + '" rx="' + (b.kind === 'subnet' || b.kind === 'group' ? 6 : 9) + '" fill="' + v(look.fill) + '" stroke="' + v(look.line) + '" stroke-width="' + (/^--ln/.test(look.line) ? 1 : 1.5) + '"/>';
      else html += '<rect x="' + (b.x - 2) + '" y="' + b.y + '" width="' + (b.w + 4) + '" height="' + b.h + '" rx="4" fill="transparent"/>';
      if (b.icon) html += mark(b.icon, small ? b.x : b.x + 10, small ? b.y + 3 : b.y + (b.h < 40 ? b.h / 2 - 7 : 13), small || b.h < 40 ? 13 : 16, color);
      if (small) html += text(left, b.y + 14, 10.5, look.text, cut(b.title, width - (side ? side.length * 5.6 + 6 : 0), 10.5));
      else if (b.kind === 'title') html += text(b.x, b.y + 16, 13, look.text, b.title, ' font-weight="600"');
      else if (b.h < 40) html += text(left, b.y + b.h / 2 + 4, 10.5, look.text, cut(b.title, width - (side ? side.length * 5.6 + 6 : 0), 10.5));
      else {
        var bold = b.kind === 'subnet' ? ' font-weight="500"' : ' font-weight="600"', size = b.kind === 'subnet' ? 10.5 : 11.5, note = b.note && b.kind === 'frame', one = !b.sub && b.h < 60;
        html += text(left, b.y + (b.kind === 'subnet' ? 15 : one ? b.h / 2 + 4 : 20), size, look.text, cut(b.title, width - (note ? 220 : 0), size), bold);
        if (b.sub) html += text(left, b.y + (b.kind === 'subnet' ? 28 : 34), 9.5, '--mu', cut(b.sub, width, 9.5));
        if (note) html += text(b.x + b.w - 12, b.y + 20, 10, '--mu', cut(b.note, 210, 10), ' text-anchor="end"');
        else if (b.note) html += text(left, b.y + 48, 9.5, '--mu', cut(b.note, width, 9.5));
      }
      if (side) html += text(b.x + b.w - (small ? 2 : 8), b.y + b.h / 2 + 4, 9.5, '--mu', side, ' text-anchor="end"');
      if (b.state && b.state !== 'plain') html += '<circle cx="' + (b.x + b.w - 11) + '" cy="' + (b.y + 12) + '" r="4" fill="' + v(STATE[b.state]) + '"/>';
      var tip = [b.title, b.sub, b.side, b.note, b.tip].filter(Boolean).join(' · ');
      return '<g data-n="' + b.n + '"' + (opens ? ' class="topo-hit"' + (small ? '' : ' tabindex="0" role="button" aria-label="' + esc(tip) + '"') : '') + '><title>' + esc(tip) + '</title>' + html + '</g>';
    }
    function draw() {
      withServices(function (all) {
        scene = view === 'network' ? networkScene(all.topology) : (view === 'balancers' ? balancerScene() : resourceScene());
        ['topo-png', 'topo-svg', 'topo-drawio', 'topo-in', 'topo-out', 'topo-fit'].forEach(function (id) { byRef(id).disabled = !scene.boxes.length; });
        if (!scene.boxes.length) { wrap.innerHTML = '<div class="empty-state">' + (filtered() ? T('Nothing matches the current filters.') : (view === 'network' ? T('No virtual networks to display.') : T('No data available.'))) + '</div>'; return; }
        scene.w = Math.ceil(scene.w); scene.h = Math.ceil(scene.h);
        wrap.innerHTML = '<svg id="topo-canvas" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' + scene.w + ' ' + scene.h + '" role="group" aria-label="' + T('Topology') + '">' +
          scene.links.filter(function (l) { return !l.over && !l.peer; }).map(linkSvg).join('') + scene.boxes.map(boxSvg).join('') + scene.links.filter(function (l) { return l.over; }).map(linkSvg).join('') + '<g id="topo-over"></g></svg>';
        nodes = { boxes: {}, links: wrap.querySelectorAll('#topo-canvas>g:not([data-n]):not(#topo-over)') };
        wrap.querySelectorAll('#topo-canvas>g[data-n]').forEach(function (g) { nodes.boxes[g.getAttribute('data-n')] = g; });
        zoom(scale); showPeers();
        find();
      });
    }
    /* One network at a time: its lines and the networks it connects to stay clear, and the rest of the diagram fades.
       Without a network, the lines of the other peerings are on the diagram only when they are few, or when the list asks for all. */
    function showPeers(hover) {
      var layer = byRef('topo-over'), over = scene.links.filter(function (l) { return l.peer; }), pick = byRef('topo-peers'), strip = byRef('topo-peers-note');
      if (!layer) return;
      var all = peerMode === 'all' || (peerMode === 'auto' && over.length <= 10), id = pinned || hover, self = id && scene.boxes.filter(function (b) { return b.net === id; })[0], near = {}, mine = [];
      pick.style.display = view === 'network' && over.length ? '' : 'none'; pick.value = all ? 'all' : 'one';
      if (self) scene.links.forEach(function (l) { if (l.from === self || l.to === self) { mine.push(l); near[(l.from === self ? l.to : l.from).n] = STATE[l.state]; } });
      over.forEach(function (l, i) {
        l.shown = self ? mine.indexOf(l) !== -1 : all;
        if (!l.shown) return;
        if (l.to === self) { l.to = l.from; l.from = self; }
        l.points = scene.route(l.from, l.to, self ? 3 : i);
      });
      layer.innerHTML = (self ? mine.map(function (l) {
        var copy = {}; for (var k in l) copy[k] = l[k];
        copy.focus = true; copy.n = scene.links.indexOf(l); copy.label = '';
        if (l.to === self) copy.points = l.points.slice().reverse();
        return copy;
      }) : over.filter(function (l) { return l.shown; })).map(linkSvg).join('');
      Object.keys(nodes.boxes).forEach(function (n) {
        var g = nodes.boxes[n], b = scene.boxes[n], root = b;
        while (root.parent) root = root.parent;
        var clear = !mine.length || root === self || near[root.n];
        if (clear) g.removeAttribute('opacity'); else g.setAttribute('opacity', '.25');
        g.classList.toggle('topo-self', !!self && b === self);
        g.classList.toggle('topo-near', !!near[n]);
        if (near[n]) g.style.setProperty('--near', v(near[n]));
      });
      nodes.links.forEach(function (g) { if (mine.length) g.setAttribute('opacity', '.25'); else g.removeAttribute('opacity'); });
      strip.style.display = view === 'network' && scene.links.length ? '' : 'none';
      if (!self) { strip.textContent = T('Point to a network to see what it connects to. Select it to keep it in focus.'); return; }
      strip.innerHTML = '<strong>' + esc(self.title) + '</strong><span>' + (mine.length ? T('connects to') + ' ' + fmt(Object.keys(near).length) + ':' : T('No peerings')) + '</span>' +
        (pinned ? '<button type="button" class="tree-btn" data-unpin>' + T('Clear') + '</button>' : '') +
        Object.keys(near).map(function (n) { return scene.boxes[n]; }).sort(function (a, b) { return a.title < b.title ? -1 : 1; }).map(function (b) {
          return '<button type="button" class="topo-peer" data-go="' + b.n + '"><i style="background:' + v(near[b.n]) + '"></i>' + esc(b.title) + '</button>';
        }).join('');
    }
    function goTo(b) { wrap.scrollTo({ left: (b.x + b.w / 2) * scale - wrap.clientWidth / 2, top: (b.y + b.h / 2) * scale - wrap.clientHeight / 2, behavior: 'smooth' }); }
    function netAt(target) {
      var g = target.closest && target.closest('[data-n]'), b = g && scene ? scene.boxes[+g.getAttribute('data-n')] : null;
      while (b && !b.net) b = b.parent;
      return b ? b.net : '';
    }
    /* The short wait keeps the diagram still while the pointer only passes over it */
    var over = '', wait = 0;
    function focusOn(id) { if (id === over) return; over = id; clearTimeout(wait); wait = setTimeout(function () { if (scene && !pinned) showPeers(over); }, 120); }
    function hoverPeers(e) { if (view !== 'network' || drag || (e.target.closest && e.target.closest('#topo-over'))) return; focusOn(netAt(e.target)); }
    function zoom(to) {
      var svg = byRef('topo-canvas');
      scale = Math.min(3, Math.max(.1, to));
      if (!svg) return;
      svg.setAttribute('width', Math.round(scene.w * scale)); svg.setAttribute('height', Math.round(scene.h * scale));
      byRef('topo-zoom').textContent = Math.round(scale * 100) + '%';
    }
    function fit() { if (scene) zoom(Math.min(1, (wrap.clientWidth - 34) / scene.w)); }

    /* ── Search in the diagram ── */
    var hits = [], hitAt = 0;
    function find(next) {
      var q = lower(byRef('topo-search').value).trim();
      wrap.querySelectorAll('.topo-found').forEach(function (g) { g.classList.remove('topo-found'); });
      hits = q && scene ? scene.boxes.filter(function (b) { return lower([b.title, b.sub, b.side].join(' ')).indexOf(q) !== -1; }) : [];
      hitAt = next && hits.length ? (hitAt + 1) % hits.length : 0;
      byRef('topo-found').textContent = q ? fmt(hits.length) + ' ' + T('found') : '';
      hits.forEach(function (b) { var g = wrap.querySelector('[data-n="' + b.n + '"]'); if (g) g.classList.add('topo-found'); });
      if (hits.length) { var b = hits[hitAt]; wrap.scrollTo({ left: (b.x + b.w / 2) * scale - wrap.clientWidth / 2, top: (b.y + 20) * scale - wrap.clientHeight / 2 }); }
    }
    byRef('topo-search').addEventListener('input', function () { find(); });
    byRef('topo-search').addEventListener('keydown', function (e) { if (e.key === 'Enter') find(true); });

    /* ── Filters ── */
    function visible(x) { return (!selSub.size || selSub.has(x.SubscriptionName || '—')) && (!selRg.size || selRg.has(x.ResourceGroup || '—')) && (view === 'resources' || !selName.size || selName.has(x.Name)); }
    function filtered() { return !!(selSub.size || selRg.size || (view !== 'resources' && selName.size)); }
    function choices(key) {
      var list = view === 'network' ? toArr((SERVICES.topology || {}).Networks).concat(toArr((SERVICES.topology || {}).Hubs)) : (view === 'balancers' ? toArr((d.loadBalancers || {}).Balancers)
        : toArr(inv.ResourceList).map(function (r) { return { SubscriptionName: subName(r.subscriptionId), ResourceGroup: r.resourceGroup || '—' }; }));
      var seen = {}; list.forEach(function (x) { if (x[key]) seen[x[key]] = true; });
      return Object.keys(seen).sort();
    }
    function multi(id, key, selected) {
      var button = byRef(id), menu = el('div', 'filter-dropdown');
      document.body.appendChild(menu);
      menu.innerHTML = '<div class="filter-dd-search"><input type="text" placeholder="' + T('Search...') + '" aria-label="' + T('Search...') + '"/></div><div class="filter-dd-actions"><button type="button" class="filter-dd-action">' + T('Clear') + '</button></div><div class="filter-dd-list"></div>';
      var input = menu.querySelector('input'), list = menu.querySelector('.filter-dd-list');
      function changed() { button.classList.toggle('active', selected.size > 0); draw(); }
      function paint() {
        var q = lower(input.value);
        list.innerHTML = choices(key).filter(function (c) { return lower(c).indexOf(q) !== -1; }).map(function (c) { return '<label class="filter-dd-item"><input type="checkbox" value="' + esc(c) + '"' + (selected.has(c) ? ' checked' : '') + '/><span class="filter-dd-item-label" title="' + esc(c) + '">' + esc(c) + '</span></label>'; }).join('') || '<div class="filter-dd-empty">' + T('No matches') + '</div>';
      }
      input.addEventListener('input', paint);
      list.addEventListener('change', function (e) { if (e.target.checked) selected.add(e.target.value); else selected.delete(e.target.value); changed(); });
      menu.querySelector('button').addEventListener('click', function () { selected.clear(); paint(); changed(); });
      button.addEventListener('click', function (e) {
        e.stopPropagation();
        var open = menu.classList.contains('open');
        closeMenus();
        if (open) return;
        paint();
        var r = button.getBoundingClientRect();
        menu.style.top = (r.bottom + 4) + 'px'; menu.style.left = Math.max(8, Math.min(r.left, window.innerWidth - 250)) + 'px';
        menu.classList.add('open'); input.focus();
      });
      document.addEventListener('click', function (e) { if (!menu.contains(e.target)) menu.classList.remove('open'); });
      return function () { selected.clear(); button.classList.remove('active'); };
    }
    var clearName = multi('topo-f-name', 'Name', selName);
    multi('topo-f-sub', 'SubscriptionName', selSub); multi('topo-f-rg', 'ResourceGroup', selRg);

    /* ── Views, zoom, movement and clicks ── */
    var tabs = Array.prototype.slice.call(document.querySelectorAll('[data-view]'));
    function setView(name) {
      view = name; clearName();
      tabs.forEach(function (t) { var on = t.getAttribute('data-view') === name; t.setAttribute('aria-selected', String(on)); t.tabIndex = on ? 0 : -1; });
      byRef('topo-level').style.display = name === 'network' ? '' : 'none';
      byRef('topo-f-name').style.display = name === 'resources' ? 'none' : '';
      byRef('topo-legend').style.display = name === 'network' ? '' : 'none';
      byRef('topo-legend-lb').style.display = name === 'balancers' ? '' : 'none';
      pinned = ''; scale = 1; draw(); withServices(fit); wrap.scrollTo(0, 0);
      try { history.replaceState(null, '', '#' + name); } catch (e) {}
    }
    tabs.forEach(function (t, i) {
      t.addEventListener('click', function () { closePanel(); setView(t.getAttribute('data-view')); });
      t.addEventListener('keydown', function (e) { if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') { var n = tabs[(i + (e.key === 'ArrowRight' ? 1 : -1) + tabs.length) % tabs.length]; n.focus(); n.click(); } });
    });
    byRef('topo-level').addEventListener('change', function (e) { level = e.target.value; draw(); });
    byRef('topo-peers').addEventListener('change', function (e) { peerMode = e.target.value; over = pinned = ''; showPeers(); });
    wrap.addEventListener('mouseover', hoverPeers); wrap.addEventListener('focusin', hoverPeers);
    wrap.addEventListener('mouseleave', function () { focusOn(''); });
    byRef('topo-peers-note').addEventListener('click', function (e) {
      var go = e.target.closest('[data-go]');
      if (go) goTo(scene.boxes[+go.getAttribute('data-go')]);
      else if (e.target.closest('[data-unpin]')) { pinned = ''; showPeers(); }
    });
    byRef('topo-in').onclick = function () { zoom(scale + .15); };
    byRef('topo-out').onclick = function () { zoom(scale - .15); };
    byRef('topo-fit').onclick = fit;
    wrap.addEventListener('wheel', function (e) {
      if (!e.ctrlKey) return;
      e.preventDefault();
      var box = wrap.getBoundingClientRect(), x = (wrap.scrollLeft + e.clientX - box.left) / scale, y = (wrap.scrollTop + e.clientY - box.top) / scale;
      zoom(scale * (e.deltaY < 0 ? 1.12 : .89));
      wrap.scrollLeft = x * scale - (e.clientX - box.left); wrap.scrollTop = y * scale - (e.clientY - box.top);
    }, { passive: false });
    var drag = null, moved = false;
    wrap.addEventListener('mousedown', function (e) { if (e.button === 0) { drag = [e.clientX, e.clientY, wrap.scrollLeft, wrap.scrollTop]; moved = false; } });
    window.addEventListener('mousemove', function (e) {
      if (!drag) return;
      if (Math.abs(e.clientX - drag[0]) + Math.abs(e.clientY - drag[1]) > 5) { moved = true; wrap.classList.add('dragging'); }
      if (moved) { wrap.scrollLeft = drag[2] - e.clientX + drag[0]; wrap.scrollTop = drag[3] - e.clientY + drag[1]; }
    });
    window.addEventListener('mouseup', function () { drag = null; wrap.classList.remove('dragging'); });
    function openHit(g) {
      if (g.hasAttribute('data-link')) { openPanel({ id: scene.links[+g.getAttribute('data-link')].open }); return; }
      var b = scene.boxes[+g.getAttribute('data-n')];
      openPanel(b.entry ? b.entry() : { id: b.id, title: b.kind === 'front' ? undefined : b.title, type: b.type });
    }
    wrap.addEventListener('click', function (e) { if (moved || view !== 'network' || !scene || e.target.closest('[data-link]')) return; over = pinned = netAt(e.target); showPeers(); });
    wrap.addEventListener('click', function (e) { var g = e.target.closest('.topo-hit'); if (g && !moved) openHit(g); });
    wrap.addEventListener('keydown', function (e) { var g = e.target.closest('.topo-hit'); if (g && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); openHit(g); } });

    /* ── Exports ── */
    function save(name, type, content) {
      var a = el('a'); a.href = URL.createObjectURL(new Blob([content], { type: type })); a.download = name;
      document.body.appendChild(a); a.click();
      setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }
    byRef('topo-png').onclick = function () { aerDownloadPng(byRef('topo-canvas'), scene.w, scene.h, 'topology-' + view + '.png'); };
    byRef('topo-svg').onclick = function () {
      var copy = byRef('topo-canvas').cloneNode(true); copy.setAttribute('width', scene.w); copy.setAttribute('height', scene.h);
      copy.insertBefore(new DOMParser().parseFromString('<svg xmlns="http://www.w3.org/2000/svg"><rect width="100%" height="100%" fill="var(--bg)"/></svg>', 'image/svg+xml').documentElement.firstChild, copy.firstChild);
      save('topology-' + view + '.svg', 'image/svg+xml', fixColors(new XMLSerializer().serializeToString(copy)));
    };
    /* The pictures of the Azure library of draw.io */
    var AZURE = [[/virtualmachinescalesets/, 'compute/VM_Scale_Sets'], [/compute\/virtualmachines/, 'compute/Virtual_Machine'], [/compute\/disks/, 'compute/Disks'], [/networkinterfaces/, 'networking/Network_Interfaces'], [/privateendpoints/, 'networking/Private_Endpoint'],
      [/azurefirewalls/, 'networking/Firewalls'], [/bastion/, 'networking/Bastions'], [/applicationgateways/, 'networking/Application_Gateways'], [/loadbalancers/, 'networking/Load_Balancers'], [/virtualnetworkgateways/, 'networking/Virtual_Network_Gateways'],
      [/localnetworkgateways|vpnsites/, 'networking/Local_Network_Gateways'], [/expressroutecircuits/, 'networking/ExpressRoute_Circuits'], [/virtualhubs|virtualwans/, 'networking/Virtual_WANs'], [/virtualnetworks/, 'networking/Virtual_Networks'], [/frontdoors|cdn/, 'networking/Front_Doors'], [/trafficmanager/, 'networking/Traffic_Manager_Profiles'],
      [/publicipaddresses/, 'networking/Public_IP_Addresses'], [/networksecuritygroups/, 'networking/Network_Security_Groups'], [/routetables/, 'networking/Route_Tables'], [/dnszones/, 'networking/DNS_Zones'], [/connections/, 'networking/Connections'], [/natgateways/, 'networking/NAT'],
      [/managedclusters/, 'containers/Kubernetes_Services'], [/containerinstance/, 'compute/Container_Instances'], [/microsoft\.app\//, 'other/Worker_Container_App'], [/web\//, 'containers/App_Services'], [/managedinstances/, 'databases/SQL_Managed_Instance'], [/sql/, 'databases/SQL_Database'],
      [/storageaccounts/, 'storage/Storage_Accounts'], [/keyvault/, 'security/Key_Vaults'], [/apimanagement/, 'integration/API_Management_Services'], [/databricks/, 'analytics/Azure_Databricks'], [/logic/, 'integration/Logic_Apps'], [/servicebus/, 'integration/Service_Bus'], [/recoveryservices/, 'management_governance/Recovery_Services_Vaults']];
    function hex(name) { var c = document.createElement('canvas').getContext('2d'); c.fillStyle = cssColor(name); c.fillRect(0, 0, 1, 1); return '#' + Array.prototype.slice.call(c.getImageData(0, 0, 1, 1).data, 0, 3).map(function (n) { return ('0' + n.toString(16)).slice(-2); }).join(''); }
    function drawioXml() {
      var colors = {}, color = function (name) { return colors[name] = colors[name] || hex(name); }, ref = function (b) { return 'b' + b.n; }, cells = '';
      scene.boxes.forEach(function (b) {
        var look = LOOK[b.kind], flat = !look.fill, holds = /^(net|hub|wan|subnet|frame|group)$/.test(b.kind), picture = '';
        AZURE.some(function (a) { if (b.type && a[0].test(lower(b.type))) { picture = a[1]; return true; } });
        var label = (flat || b.h < 40 ? esc(b.title) + (b.side ? ' · ' + esc(b.side) : '') : '<b>' + esc(b.title) + '</b>' + (b.sub ? '<br>' + esc(b.sub) : '') + (b.note ? '<br>' + esc(b.note) : ''));
        var style = 'html=1;whiteSpace=wrap;overflow=hidden;align=left;fontSize=' + (flat ? 10 : 11) + ';fontColor=' + color(look.text) + ';verticalAlign=' + (holds ? 'top' : 'middle') + ';' + (flat ? 'fillColor=none;strokeColor=none;' : 'rounded=1;arcSize=' + (holds ? 2 : 10) + ';fillColor=' + color(look.fill) + ';strokeColor=' + color(look.line) + ';') + (holds ? 'container=1;collapsible=0;' : '');
        style = picture ? 'shape=label;image=img/lib/azure2/' + picture + '.svg;imageWidth=' + (flat ? 14 : 20) + ';imageHeight=' + (flat ? 14 : 20) + ';imageAlign=left;imageVerticalAlign=' + (holds ? 'top' : 'middle') + ';spacingLeft=' + (flat ? 18 : 28) + ';' + style : 'spacingLeft=6;' + style;
        var p = b.parent;
        cells += '<mxCell id="' + ref(b) + '" value="' + esc(label) + '" style="' + esc(style) + '" vertex="1" parent="' + (p ? ref(p) : '1') + '"><mxGeometry x="' + (b.x - (p ? p.x : 0)) + '" y="' + (b.y - (p ? p.y : 0)) + '" width="' + b.w + '" height="' + b.h + '" as="geometry"/></mxCell>';
      });
      scene.links.forEach(function (l, i) {
        if (l.peer && !l.shown) return;
        cells += '<mxCell id="l' + i + '" value="' + esc(esc(l.label || '')) + '" style="edgeStyle=orthogonalEdgeStyle;rounded=1;html=1;endArrow=' + (l.arrow ? 'block' : 'none') + ';fontSize=10;strokeWidth=' + (l.state === 'plain' ? 1 : 2) + ';strokeColor=' + color(STATE[l.state] || STATE.plain) + (l.dash ? ';dashed=1' : '') + '" edge="1" parent="1" source="' + ref(l.from) + '" target="' + ref(l.to) + '"><mxGeometry relative="1" as="geometry"><Array as="points">' +
          l.points.slice(1, -1).map(function (p) { return '<mxPoint x="' + p[0] + '" y="' + p[1] + '"/>'; }).join('') + '</Array></mxGeometry></mxCell>';
      });
      return '<?xml version="1.0" encoding="UTF-8"?><mxfile host="AER"><diagram id="' + view + '" name="' + esc(T('Topology')) + '"><mxGraphModel grid="0" page="0" background="' + color('--bg') + '"><root><mxCell id="0"/><mxCell id="1" parent="0"/>' + cells + '</root></mxGraphModel></diagram></mxfile>';
    }
    byRef('topo-drawio').onclick = function () { save('topology-' + view + '.drawio', 'application/xml', drawioXml()); };

    withServices(function (all) {
      var count = toArr(all.topology.Networks).length;
      setHeader('topo-header', T('Topology'), T('Networks, load balancers and resource groups in diagrams. Select an item to see its details.'), '<span class="chip blue">' + fmt(count) + ' ' + T('VNets') + '</span><span class="chip">' + fmt((d.loadBalancers || {}).Total) + ' ' + T('balancers') + '</span>');
      level = count > 60 ? 'networks' : (count > 25 ? 'subnets' : 'resources');
      byRef('topo-level').value = level;
      var start = location.hash.slice(1);
      setView(start === 'balancers' || start === 'resources' ? start : 'network');
    });
  })();
'@
}
