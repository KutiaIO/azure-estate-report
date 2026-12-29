function Get-AerStyleCss {
    return @'
@font-face{font-family:"Poppins";src:url(fonts/poppins-400.woff2) format("woff2");font-weight:400}
@font-face{font-family:"Poppins";src:url(fonts/poppins-500.woff2) format("woff2");font-weight:500}
@font-face{font-family:"Poppins";src:url(fonts/poppins-600.woff2) format("woff2");font-weight:600}
@font-face{font-family:"JetBrains Mono";src:url(fonts/jetbrains-mono-400.woff2) format("woff2");font-weight:400}

/* Kutia design system, https://github.com/KutiaIO/system-design: tokens of the themes Kutia Light and Kutia Dark.
   Tone separates the areas, not lines. Boxes have no outline; only fields and buttons do. Blue is for actions, green,
   amber and red are for states, and large numbers keep the color of the text. */
:root {
  color-scheme:light dark;
  /* areas */
  --z-chrome:light-dark(#d8e1f3,#050918);--z-side:light-dark(#e6ecf8,#0f1733);--bg:light-dark(#f3f6fc,#090f26);
  --s1:light-dark(#fff,#111a3a);--s2:light-dark(#eaedf4,#1b2443);--s3:light-dark(#d9dde6,#252e4d);
  --ln:light-dark(#d3d6e1,#292f45);--ln2:light-dark(#9b9fb2,#444b61);--ln-hi:light-dark(#7f849a,#5d647a);
  --tx:light-dark(#0b1238,#dce4f7);--tx2:light-dark(#2e3455,#bcc4d8);--mu:light-dark(#536179,#93a1c4);
  --ac:light-dark(#0957f5,#4d9dff);--acc-bg:light-dark(#c4d6fb,#1d3460);--acc-fg:light-dark(#063dac,#94c4ff);
  --side-hover:light-dark(#d7ddeb,#1b233f);--row-hover:light-dark(#f3f3f5,#1c2239);--scroll:light-dark(#a6abbb,#373e54);
  --btn-bg:#0957f5;--btn-hover:#0747cc;--btn-fg:#fff;
  --sbar-bg:#4210c7;--sbar-bg2:#0957f5;--sbar-ctx:rgb(5 9 24 / .28);
  /* states */
  --ok:light-dark(#0b7a4e,#34d399);--ok-bg:light-dark(#ddece6,#183f4d);--ok-fg:light-dark(#09623e,#7be2bd);
  --warn:light-dark(#8a5300,#fbbf24);--warn-bg:light-dark(#efe7db,#403b36);--warn-fg:light-dark(#6e4200,#fcd571);
  --err:light-dark(#b42318,#f87171);--err-bg:light-dark(#f5e0df,#3f2b45);--err-fg:light-dark(#901c13,#faa3a3);
  --info-bg:light-dark(#dbeaf6,#213660);--info-fg:light-dark(#00539b,#98c5fc);
  --hot:light-dark(#ba3e0c,#fb923c);--hot-bg:color-mix(in srgb,var(--hot) 14%,var(--s1));--hot-fg:color-mix(in srgb,var(--hot) 80%,var(--tx));
  /* series of the charts and diagrams */
  --c1:light-dark(#1d5fd0,#60a5fa);--c2:light-dark(#7e22ce,#c084fc);--c3:light-dark(#0f766e,#2dd4bf);--c4:light-dark(#8e5a00,#f5b544);
  --c5:light-dark(#0369a1,#38bdf8);--c6:light-dark(#be185d,#f472b6);--c7:light-dark(#4338ca,#818cf8);--c8:light-dark(#56637a,#818fa9);
  --c1-bg:color-mix(in srgb,var(--c1) 14%,var(--s1));--c2-bg:color-mix(in srgb,var(--c2) 14%,var(--s1));
  --c3-bg:color-mix(in srgb,var(--c3) 14%,var(--s1));--c4-bg:color-mix(in srgb,var(--c4) 14%,var(--s1));
  /* names that app.js uses */
  --surface:var(--s1);--bg2:var(--s2);--text:var(--tx);--muted:var(--mu);--line:var(--ln2);--good:var(--ok);--bad:var(--err);--accent2:var(--acc-fg);
  --sh-box:0 1px 2px light-dark(rgb(11 18 56 / .08),transparent),0 1px 6px light-dark(rgb(11 18 56 / .04),transparent);
  --sh-pop:0 0 0 1px var(--ln),0 10px 28px light-dark(rgb(11 18 56 / .22),rgb(0 0 0 / .6));
  --scrim:light-dark(rgb(11 18 56 / .38),rgb(3 6 12 / .6));
  --r-ctl:7px;--r-box:10px;--t:.15s ease;
  --mono:"JetBrains Mono","Cascadia Mono",Consolas,monospace;
}
:root:has(> head > meta[name="color-scheme"][content="light"]){color-scheme:light}
:root:has(> head > meta[name="color-scheme"][content="dark"]){color-scheme:dark}

/* ── Base ────────────────────────────────────────────────────────────── */
*{box-sizing:border-box;margin:0;padding:0;scrollbar-width:thin;scrollbar-color:var(--scroll) transparent}
html,body{height:100%}
body{display:flex;flex-direction:column;height:100dvh;overflow:hidden;background:var(--bg);color:var(--tx);font:400 12.5px/1.5 Poppins,"Segoe UI",system-ui,Arial,sans-serif;letter-spacing:-.012em;font-variant-numeric:tabular-nums}
h1,h2,h3{font-weight:600;letter-spacing:-.02em}
button,input{font-family:inherit;letter-spacing:inherit}
a{color:var(--acc-fg)}
code,kbd{font-family:var(--mono);letter-spacing:0;font-size:11.25px}
:focus-visible{outline:2px solid var(--ac);outline-offset:2px}
.icon{fill:none;stroke:currentColor;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round;display:block;flex-shrink:0}
.on-dark{display:none}
@media (prefers-color-scheme:dark){.on-dark{display:block}.on-light{display:none}}
:root:has(> head > meta[content="light"]) .on-light,:root:has(> head > meta[content="dark"]) .on-dark{display:block}
:root:has(> head > meta[content="light"]) .on-dark,:root:has(> head > meta[content="dark"]) .on-light{display:none}
.skip-link{position:fixed;left:8px;top:-60px;z-index:300;padding:8px 12px;border-radius:var(--r-ctl);background:var(--btn-bg);color:var(--btn-fg)}
.skip-link:focus{top:8px}

/* ── Title bar ───────────────────────────────────────────────────────── */
.titlebar{position:relative;z-index:70;flex-shrink:0;display:grid;grid-template-columns:minmax(0,1fr) minmax(200px,460px) minmax(0,1fr);align-items:center;gap:16px;height:48px;padding:0 12px;background:var(--z-chrome)}
.titlebar-start{display:flex;align-items:center;gap:8px;min-width:0}
.titlebar-end{display:flex;justify-content:flex-end;min-width:0}
.icon-btn{display:inline-flex;align-items:center;justify-content:center;width:32px;height:32px;flex-shrink:0;border:0;border-radius:var(--r-ctl);background:none;color:var(--tx2);cursor:pointer;transition:background var(--t),color var(--t)}
.icon-btn:hover{background:var(--acc-bg);color:var(--acc-fg)}
.brand{display:inline-flex;align-items:center;gap:10px;min-width:0;color:var(--tx);text-decoration:none;white-space:nowrap}
.brand svg{width:30px;height:30px;flex-shrink:0}
.brand-name{font-size:14.5px;font-weight:600;letter-spacing:-.03em;overflow:hidden;text-overflow:ellipsis}
.titlebar-search{position:relative}
.titlebar-search-icon{position:absolute;left:11px;top:50%;transform:translateY(-50%);color:var(--mu);pointer-events:none}
.titlebar-search input{width:100%;height:30px;padding:0 58px 0 32px;border:0;border-radius:var(--r-ctl);background:var(--bg);color:var(--tx);font-size:11.75px;outline:0;transition:box-shadow var(--t)}
.titlebar-search input::placeholder,.table-search input::placeholder,.filter-dd-search input::placeholder{color:var(--mu);opacity:1}
.titlebar-search input:hover{box-shadow:inset 0 0 0 1px var(--ln2)}
.titlebar-search input:focus{box-shadow:inset 0 0 0 1.5px var(--ac)}
.titlebar-search kbd{position:absolute;right:7px;top:50%;transform:translateY(-50%);padding:1px 6px;border-radius:5px;background:var(--s2);color:var(--mu);font-size:10.5px;pointer-events:none}
.menu-results{display:none;position:absolute;left:0;right:0;top:36px;max-height:min(60vh,460px);overflow-y:auto;padding:6px 0;border-radius:var(--r-box);background:var(--s1);box-shadow:var(--sh-pop)}
.menu-results.open{display:block}
.menu-result{display:flex;align-items:baseline;justify-content:space-between;gap:12px;padding:7px 16px;color:var(--tx);font-size:12px;text-decoration:none}
.menu-result:hover{background:var(--row-hover)}
.menu-result.on{background:var(--acc-bg);color:var(--acc-fg);font-weight:500;box-shadow:inset 2px 0 0 var(--ac)}
.menu-result-group{font-size:11px;color:var(--mu)}
.menu-result.on .menu-result-group{color:inherit}

/* ── Menu ────────────────────────────────────────────────────────────── */
.shell-body{position:relative;overflow:hidden;flex:1;min-height:0;display:flex}
.sidebar{display:flex;flex-direction:column;flex-shrink:0;width:248px;overflow:hidden;background:var(--z-side);color:var(--tx2);transition:width .18s ease}
.sidebar-nav{position:relative;flex:1;min-height:0;overflow:hidden auto;padding:8px 0 20px}
.nav-section{display:flex;align-items:center;gap:6px;width:100%;padding:15px 14px 6px 18px;border:0;background:none;color:var(--mu);font-size:10.5px;font-weight:600;letter-spacing:.06em;text-transform:uppercase;text-align:left;cursor:pointer}
.nav-section:hover{color:var(--tx)}
.nav-section-label{flex:1;min-width:0}
.nav-section-chevron,.row-chevron{flex-shrink:0;width:6px;height:6px;border:solid var(--mu);border-width:0 1.5px 1.5px 0;font-size:0;transform:translateY(-2px) rotate(45deg);transition:transform .15s}
.nav-group.collapsed .nav-section-chevron{transform:rotate(-45deg)}
.nav-group.collapsed .nav-group-items{display:none}
.nav-item{position:relative;display:flex;align-items:center;gap:11px;padding:7px 14px 7px 18px;color:var(--tx2);font-size:11.25px;line-height:20px;white-space:nowrap;text-decoration:none}
.nav-item:hover{background:var(--side-hover);color:var(--tx)}
.nav-item.active{background:var(--acc-bg);color:var(--acc-fg);font-weight:600;box-shadow:inset 2px 0 0 var(--ac)}
.sidebar :focus-visible{outline-offset:-2px}
.nav-label{flex:1;overflow:hidden;text-overflow:ellipsis}
.nav-badge{display:none;padding:0 7px;border-radius:999px;font-size:10.5px;font-weight:600;line-height:18px}
.nav-badge.bad{background:var(--err-bg);color:var(--err-fg)}
.nav-badge.warn{background:var(--warn-bg);color:var(--warn-fg)}
.nav-scrim{display:none}
body.sidebar-collapsed .sidebar{width:60px}
body.sidebar-collapsed .nav-section{height:1px;width:auto;margin:8px 14px;padding:0;background:var(--ln2);overflow:hidden;pointer-events:none}
body.sidebar-collapsed .nav-section>*,body.sidebar-collapsed .nav-label,body.sidebar-collapsed .nav-group:first-child .nav-section{display:none}
body.sidebar-collapsed .nav-group.collapsed .nav-group-items{display:block}
body.sidebar-collapsed .nav-item{justify-content:center;padding:9px 0}
body.sidebar-collapsed .nav-badge{position:absolute;top:6px;right:15px;width:7px;height:7px;padding:0;font-size:0}
body.sidebar-collapsed .nav-badge.bad{background:var(--err)}
body.sidebar-collapsed .nav-badge.warn{background:var(--warn)}

/* ── Status bar: the gradient of the brand, once on the screen ───────── */
.statusbar{position:relative;z-index:70;flex-shrink:0;display:flex;height:28px;overflow:hidden;background:linear-gradient(90deg,var(--sbar-bg),var(--sbar-bg2));color:#fff;font-size:11px;white-space:nowrap}
.status-item{display:inline-flex;align-items:center;min-width:0;padding:0 13px}
.status-item>span{overflow:hidden;text-overflow:ellipsis}
.status-main{background:var(--sbar-ctx);font-weight:500}
.status-end{display:flex;margin-left:auto;min-width:0}

/* ── Content ─────────────────────────────────────────────────────────── */
.page-content{flex:1;min-width:0;overflow:hidden auto;padding:26px 30px 56px;background:var(--bg);outline:0}
.page{animation:fadein .18s ease}
@keyframes fadein{from{opacity:0}to{opacity:1}}
.page-header{display:flex;align-items:flex-start;justify-content:space-between;gap:16px;margin-bottom:24px}
.page-header-title{font-size:21px;line-height:32px}
.page-header-sub{margin-top:2px;color:var(--tx2);overflow-wrap:anywhere}
.page-header-chips,.page-header-actions{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding-top:4px}
.section-title{margin:28px 0 12px;font-size:13.5px;line-height:22px}
.page-header+.section-title{margin-top:0}

/* tags */
.chip,.badge,.cat-pill,.pill,.filter-tag{display:inline-flex;align-items:center;gap:5px;max-width:100%;padding:1px 10px;border-radius:999px;background:var(--s2);color:var(--tx2);font-size:11px;font-weight:500;line-height:20px;white-space:nowrap}
.chip.bad,.badge.critical{background:var(--err-bg);color:var(--err-fg)}
.badge.high{background:var(--hot-bg);color:var(--hot-fg)}
.chip.warn,.badge.medium{background:var(--warn-bg);color:var(--warn-fg)}
.chip.good,.cat-pill.on{background:var(--ok-bg);color:var(--ok-fg)}
.badge.low,.badge.info,.filter-tag{background:var(--info-bg);color:var(--info-fg)}
.cat-pill{margin:2px 4px 2px 0}
.pill{white-space:normal;overflow-wrap:anywhere}
.pill-row{display:flex;flex-wrap:wrap;gap:6px}

/* buttons and fields */
.btn,.table-cols-btn,.graph-filter-btn,.tree-btn,.pager-btn{display:inline-flex;align-items:center;justify-content:center;gap:7px;height:32px;padding:0 13px;border:0;border-radius:var(--r-ctl);background:var(--s1);box-shadow:inset 0 0 0 1px var(--ln2);color:var(--tx);font-size:11.75px;font-weight:500;line-height:1;white-space:nowrap;text-decoration:none;cursor:pointer;transition:background var(--t),box-shadow var(--t)}
.btn:hover,.table-cols-btn:hover,.graph-filter-btn:hover,.tree-btn:hover:not(:disabled),.pager-btn:hover:not(:disabled){background:var(--s2);box-shadow:inset 0 0 0 1px var(--ln-hi)}
.tree-btn.primary,.pager-btn.active{background:var(--btn-bg);box-shadow:none;color:var(--btn-fg)}
.tree-btn.primary:hover:not(:disabled),.pager-btn.active:hover:not(:disabled){background:var(--btn-hover);box-shadow:none}
.graph-filter-btn.active{background:var(--acc-bg);box-shadow:none;color:var(--acc-fg)}
.tree-btn:disabled,.pager-btn:disabled{opacity:.45;cursor:not-allowed}
.table-search input,.filter-dd-search input{width:100%;height:32px;padding:0 11px;border:1px solid var(--ln2);border-radius:var(--r-ctl);background:var(--s1);color:var(--tx);font-size:11.75px;outline:0;transition:border-color var(--t),box-shadow var(--t)}
.table-search input:focus,.filter-dd-search input:focus{border-color:var(--ac);box-shadow:0 0 0 1px var(--ac)}
.portal-btn,.copy-btn,.filter-dd-action,.filter-clear-all{border:0;background:none;color:var(--acc-fg);font-size:11.25px;font-weight:500;white-space:nowrap;text-decoration:none;cursor:pointer}
.portal-btn:hover,.copy-btn:hover,.filter-dd-action:hover,.filter-clear-all:hover{text-decoration:underline}

/* ── Boxes ───────────────────────────────────────────────────────────── */
.card,.kpi-card,.stat-tile{background:var(--s1);border-radius:var(--r-box);box-shadow:var(--sh-box)}
.card{padding:20px}
.card h3{margin-bottom:16px;font-size:12.5px;line-height:20px}
.card+.card{margin-top:16px}
.kpi-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:16px}
.stat-tiles{display:grid;grid-template-columns:repeat(auto-fit,minmax(168px,1fr));gap:12px}
.kpi-card,.stat-tile{display:flex;flex-direction:column;min-width:0;padding:15px 18px}
.kpi-value,.stat-tile-value{order:-1;font-size:22px;font-weight:600;line-height:32px;letter-spacing:-.03em}
.kpi-label,.stat-tile-label{color:var(--tx2);font-size:11.75px;overflow-wrap:anywhere}
.kpi-hint,.stat-tile-sub{color:var(--mu);font-size:11.25px}
.stat-tile-unit{margin-left:4px;color:var(--mu);font-size:12px;font-weight:500;letter-spacing:0}
.charts-row{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(320px,100%),1fr));gap:16px}
.bottom-row,.cs-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}
.cs-grid{align-items:start}
.charts-row>.card,.bottom-row>.card,.cs-grid>.card{min-width:0;margin-top:0}
.charts-row+.charts-row{margin-top:16px}

/* ── Charts ──────────────────────────────────────────────────────────── */
.donut-wrap{display:flex;align-items:center;gap:22px}
.donut{width:124px;height:124px;flex-shrink:0}
.legend-item{display:flex;align-items:flex-start;gap:9px;padding:3px 0;font-size:11.75px;line-height:18px}
.legend-dot{width:9px;height:9px;margin-top:5px;border-radius:3px;flex-shrink:0}
.legend-label{flex:1;min-width:0;color:var(--tx2);overflow-wrap:anywhere}
.legend-val{font-weight:600}
.bar-item{display:flex;align-items:center;gap:12px;padding:5px 0;font-size:11.75px;line-height:18px}
.bar-label{flex:0 1 44%;min-width:0;color:var(--tx2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.bar-track{flex:1;height:8px;border-radius:4px;background:var(--s2);overflow:hidden}
.bar-fill{height:100%;min-width:2px;border-radius:4px}
.bar-count{min-width:34px;text-align:right;font-weight:600}
.bar-count.wide{min-width:76px}
.advisor-header{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-bottom:14px}
.advisor-header h3{margin:0}
.high-impact-badge{padding:1px 10px;border-radius:999px;background:var(--err-bg);color:var(--err-fg);font-size:11px;font-weight:500;line-height:20px;white-space:nowrap}
.advisor-cards{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:12px}
.advisor-cat{min-width:0;padding:13px 16px;border-radius:var(--r-box);background:var(--s2)}
.advisor-cat-count{font-size:22px;font-weight:600;line-height:32px;letter-spacing:-.03em}
.advisor-cat-label{color:var(--tx2);font-size:11.75px;overflow-wrap:anywhere}
.advisor-cat-sub{color:var(--mu);font-size:11.25px}
.issue-item{display:flex;align-items:center;gap:12px;padding:10px 0}
.issue-item+.issue-item{border-top:1px solid var(--ln)}
.badge{flex-shrink:0}
.issue-text{flex:1;min-width:0}
.issue-title{font-size:12px;font-weight:500;overflow-wrap:anywhere}
.issue-sub{color:var(--mu);font-size:11.25px;overflow-wrap:anywhere}
.issue-count{min-width:32px;text-align:right;font-size:13.5px;font-weight:600}
.issue-saving{color:var(--ok-fg);font-size:11.75px;font-weight:500;white-space:nowrap}
.pillar-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:12px}
.pillar{display:flex;flex-direction:column;gap:8px;min-width:0;padding:15px 18px}
.pillar-grid>.card{margin-top:0}
.pillar-name{color:var(--tx2);font-size:11.75px}
.pillar-value{display:flex;align-items:center;justify-content:space-between;gap:8px;font-size:26px;font-weight:600;line-height:34px;letter-spacing:-.03em}
.pillar-value .chip{letter-spacing:0}
.pillar .bar-track{flex:none}
.spark{display:block;width:100%;height:28px;margin-top:4px}
.line-chart{display:block;width:100%;min-width:520px;max-height:260px}
.line-chart text{fill:var(--mu);font-size:11px}
.line-chart text.strong{fill:var(--tx);font-weight:600}
.card-text{max-width:80ch;margin-bottom:14px;color:var(--tx2);line-height:1.6}
.tags-help{margin-top:16px}
.fix-note{display:flex;flex-wrap:wrap;align-items:baseline;gap:8px;margin-bottom:8px;font-size:12px;line-height:1.6}
.fix-note>span:last-child{flex:1 1 320px;max-width:90ch}
.fix-note a{color:var(--acc-fg)}
.fix-code{display:flex;align-items:flex-start;border-radius:var(--r-ctl);background:var(--s1)}
.card>.fix-code{background:var(--s2)}
.fix-code pre{flex:1;min-width:0;max-height:220px;margin:0;padding:12px 14px;overflow:auto;font-family:var(--mono);font-size:11.25px;line-height:1.7;letter-spacing:0;white-space:pre}
.fix-code .copy-btn{flex:none;order:1;padding:13px 16px 13px 8px}
.fix-hint{margin-top:6px;font-size:11.25px}

/* ── Messages ────────────────────────────────────────────────────────── */
.warn-banner{margin-bottom:20px;padding:11px 16px;border-radius:var(--r-box);background:var(--warn-bg);color:var(--warn-fg);font-size:12px;overflow-wrap:anywhere}
.warn-banner ul{margin:6px 0 0 18px}
.empty-state{padding:28px 16px;text-align:center;color:var(--mu);font-size:12px}

/* ── Tables ──────────────────────────────────────────────────────────── */
.table-toolbar{display:flex;align-items:center;gap:12px;margin-bottom:14px;flex-wrap:wrap}
.table-search{position:relative;flex:1 1 220px;max-width:340px}
.table-search input{padding-left:33px}
.table-search-icon{position:absolute;left:11px;top:50%;transform:translateY(-50%);color:var(--mu);pointer-events:none}
.table-active-filters{display:flex;gap:6px;flex-wrap:wrap;align-items:center}
.table-cols-btn{margin-left:auto}
.filter-tag-x{padding:0 2px;font-size:13px;cursor:pointer}
.table-scroll{container-type:inline-size;overflow-x:auto;border-radius:var(--r-ctl)}
table.aer-table{width:100%;min-width:900px;border-collapse:separate;border-spacing:0;table-layout:fixed;font-size:11.75px}
.aer-table thead th{position:relative;padding:0;background:var(--s2);color:var(--tx2);font-size:11.25px;font-weight:600;text-align:left;white-space:nowrap;overflow:hidden}
.aer-table thead th:first-child{border-radius:var(--r-ctl) 0 0 var(--r-ctl)}
.aer-table thead th:last-child{border-radius:0 var(--r-ctl) var(--r-ctl) 0}
.th-inner{display:flex;align-items:center;gap:4px;padding:6px 12px;min-height:34px}
.th-label{min-width:0;overflow:hidden;text-overflow:ellipsis}
.th-filter-btn{flex-shrink:0;width:22px;height:22px;border:0;border-radius:5px;background:none;color:var(--mu);font-size:0;cursor:pointer}
.th-filter-btn::before{content:"";display:block;width:6px;height:6px;margin:-3px auto 0;border:solid;border-width:0 1.5px 1.5px 0;transform:rotate(45deg)}
.th-filter-btn:hover{background:var(--s3);color:var(--tx)}
.th-filter-btn.has-filter{background:var(--acc-bg);color:var(--acc-fg)}
.col-resizer{position:absolute;right:0;top:0;height:100%;width:6px;cursor:col-resize;user-select:none}
.col-resizer:hover,.col-resizer.resizing{background:var(--ac)}
.aer-table tbody td{padding:9px 12px;border-bottom:1px solid var(--ln);background:var(--s1);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.aer-table tbody tr:last-child>td{border-bottom:0}
.aer-table tbody tr:hover>td{background:var(--row-hover)}
.aer-table tbody tr:has(>td>.empty-state):hover>td{background:var(--s1)}
/* the link to the portal stays in view when the table is wider than the page */
.aer-table :is(th,td):is([data-col="_actions"],[data-col="portal"]){position:sticky;right:0;z-index:1;text-align:right}
.aer-table.simple{min-width:0;table-layout:auto}
.aer-table.simple thead th{padding:8px 12px}
.aer-table.simple tbody td{white-space:normal;overflow-wrap:anywhere}
.cell-muted,.tags-empty{color:var(--mu)}
.tags-empty{font-size:11.75px}
.cell-mono{font-family:var(--mono);font-size:11.25px;letter-spacing:0}
.status-pill{display:inline-flex;align-items:center;gap:7px}
.status-dot{width:7px;height:7px;border-radius:50%;flex-shrink:0;background:var(--c8)}
.status-dot.ok{background:var(--ok)}
.status-dot.warn{background:var(--warn)}
.status-dot.bad{background:var(--err)}
.pager{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;margin-top:14px}
.pager-info{font-size:11.25px;color:var(--mu)}
.pager-controls{display:flex;align-items:center;gap:6px}
.pager-btn{min-width:32px;padding:0 9px}
.pager-ellipsis{color:var(--mu)}

/* menus */
.filter-dropdown{position:fixed;z-index:200;display:none;width:240px;overflow:hidden;border-radius:var(--r-box);background:var(--s1);box-shadow:var(--sh-pop)}
.filter-dropdown.open{display:block}
.filter-dd-search{padding:10px 10px 0}
.filter-dd-actions{display:flex;justify-content:space-between;padding:9px 12px 5px}
.filter-dd-list{max-height:240px;overflow-y:auto;padding:2px 0 6px}
.filter-dd-item{display:flex;align-items:center;gap:9px;padding:6px 12px;font-size:11.75px;cursor:pointer}
.filter-dd-item:hover{background:var(--row-hover)}
.filter-dd-item input{flex-shrink:0;accent-color:var(--ac);cursor:pointer}
.filter-dd-item-label{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.filter-dd-item-count{color:var(--mu);font-size:11px}
.filter-dd-empty{padding:14px;text-align:center;color:var(--mu);font-size:11.75px}

/* ── Details of a row ────────────────────────────────────────────────── */
.aer-table tbody tr.data-row{cursor:pointer}
.row-chevron{display:block;margin:auto;transform:rotate(-45deg)}
.row-toggle{width:22px;height:22px;margin:-2px 5px -2px -6px;border:0;border-radius:5px;background:none;vertical-align:middle;cursor:pointer}
.row-toggle:hover{background:var(--s3)}
.row-toggle:hover .row-chevron{border-color:var(--tx)}
.aer-table tbody tr.data-row:focus-visible{outline-offset:-2px}
.aer-table tbody tr.data-row.selected>td{background:var(--acc-bg)}
.aer-table tbody tr.data-row.selected :is(.cell-muted,.tags-empty){color:var(--tx2)}
.aer-table tbody tr.data-row.selected>td:first-child{box-shadow:inset 2px 0 0 var(--ac)}
.data-row.expanded .row-chevron{transform:translateY(-2px) rotate(45deg);border-color:var(--acc-fg)}
.aer-table tbody tr.data-row.expanded>td{background:var(--s2);border-bottom-color:transparent}
.aer-table tbody tr.detail-row>td,.aer-table tbody tr.detail-row:hover>td{padding:0;background:var(--s2);white-space:normal}
/* as wide as the visible part of the table, so that nothing in it is out of view */
.res-detail{position:sticky;left:0;width:100cqi;padding:14px 20px 20px 28px}
.res-detail :is(.pill,.cat-pill:not(.on)){background:var(--s1)}
.res-detail-section+.res-detail-section{margin-top:16px}
.res-detail-label{margin-bottom:6px;color:var(--mu);font-size:11.25px;font-weight:500}
.res-detail-id,.res-detail-text,.diag-setting{padding:9px 13px;border-radius:var(--r-ctl);background:var(--s1);overflow-wrap:anywhere}
.res-detail-id{display:flex;align-items:center;gap:12px;font-family:var(--mono);font-size:11.25px;letter-spacing:0}
.res-detail-text{font-size:12px;line-height:1.6}
.res-detail-text :is(ol,ul){margin:6px 0;padding-left:22px}
.res-detail-text p{margin:6px 0}
.diag-setting+.diag-setting{margin-top:8px}
.diag-setting-name{margin-bottom:8px;font-weight:600}
.diag-cats{display:flex;align-items:baseline;gap:8px;margin-top:6px;flex-wrap:wrap}
.diag-cats-label{min-width:56px;color:var(--mu);font-size:11.25px}
.kv-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));gap:12px 28px}
.kv{min-width:0}
.kv-k{display:block;color:var(--mu);font-size:11.25px}
.kv-v{display:block;font-weight:500;overflow-wrap:anywhere;white-space:normal}
.res-tags{display:flex;flex-wrap:wrap;gap:6px}
.tag-pill{display:inline-flex;max-width:100%;border-radius:999px;background:var(--s1);font-size:11px;line-height:22px;overflow:hidden}
.tag-key{padding:0 8px 0 10px;background:var(--info-bg);color:var(--info-fg);font-weight:500}
.tag-val{min-width:0;padding:0 10px 0 8px;overflow-wrap:anywhere;white-space:normal}

/* ── Panel with the details of an item ───────────────────────────────── */
.side-panel{position:absolute;z-index:50;inset:0 0 0 auto;display:flex;flex-direction:column;width:min(480px,100%);background:var(--s1);box-shadow:var(--sh-pop);transform:translateX(100%);visibility:hidden;transition:transform .2s ease,visibility .2s,width .2s ease;outline:0;container-type:inline-size}
.side-panel.open{transform:none;visibility:visible}
.side-panel.wide{width:min(860px,100%)}
.side-panel-head{flex-shrink:0;padding:10px 12px 16px 20px;border-bottom:1px solid var(--ln)}
.side-panel-bar{display:flex;align-items:center;gap:4px;margin:0 0 8px -8px}
.side-panel-gap{flex:1}
.side-panel-bar .portal-btn{margin-right:8px}
.icon-btn:disabled{opacity:.4;cursor:default}
.side-panel-title{display:flex;align-items:flex-start;gap:12px}
.side-panel-title h2{font-size:15px;line-height:22px;overflow-wrap:anywhere}
.side-panel-title .cell-muted{font-size:11.25px;overflow-wrap:anywhere}
.side-panel-icon{display:flex;padding:9px;border-radius:var(--r-ctl);background:var(--acc-bg);color:var(--acc-fg)}
.side-panel-body{flex:1;min-height:0;overflow:hidden auto;padding:18px 20px 32px}
.side-panel-body>*+*{margin-top:22px}
.side-panel .res-detail{position:static;width:auto;padding:0}
.side-panel .res-detail-label{color:var(--tx);font-size:12px;font-weight:600;margin-bottom:9px}
.side-panel .res-detail-section+.res-detail-section{margin-top:22px}
.side-panel :is(.res-detail-id,.res-detail-text,.diag-setting,.fix-code,.tag-pill){background:var(--s2)}
.side-panel .res-detail :is(.pill,.cat-pill:not(.on)){background:var(--s2)}
.side-panel .kv-grid{grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:11px 20px}
.side-panel .aer-table.simple{width:max-content;min-width:100%}
.side-panel .aer-table.simple tbody td{max-width:260px}
.panel-finding{display:flex;align-items:flex-start;gap:10px;padding:8px 0;font-size:12px}
.panel-finding+.panel-finding{border-top:1px solid var(--ln)}
.panel-finding a{display:block;font-size:11.25px}
.panel-links{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(260px,100%),1fr));gap:2px 12px;margin:0 -8px}
.panel-link{display:flex;align-items:center;gap:9px;min-width:0;padding:6px 8px;border:0;border-radius:var(--r-ctl);background:none;color:var(--acc-fg);font-size:11.75px;text-align:left;cursor:pointer}
.panel-link:hover{background:var(--s2)}
.panel-link span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.panel-link .cell-muted{flex:0 1 auto;margin-left:auto;font-size:11px}
.link-btn{padding:0;border:0;background:none;color:var(--acc-fg);font-size:inherit;font-weight:inherit;text-align:left;overflow-wrap:anywhere;cursor:pointer}
.link-btn:hover{text-decoration:underline}
.text-warn{color:var(--warn-fg);font-weight:600}
.quota{display:flex;align-items:center;gap:10px}
.quota span{min-width:44px;text-align:right}

/* ── All services ────────────────────────────────────────────────────── */
.services{display:grid;grid-template-columns:268px minmax(0,1fr);gap:16px;align-items:start}
.services-side{position:sticky;top:0;padding:14px 8px 8px}
.services-side .table-search{max-width:none;margin:0 6px 8px}
.services-list{max-height:calc(100dvh - 260px);min-height:220px;overflow:hidden auto}
.service-group{padding:12px 10px 4px;color:var(--mu);font-size:10.5px;font-weight:600;letter-spacing:.06em;text-transform:uppercase}
.service-item{display:flex;align-items:center;gap:10px;width:100%;padding:7px 10px;border:0;border-radius:var(--r-ctl);background:none;color:var(--tx2);font-size:11.75px;text-align:left;cursor:pointer}
.service-item:hover{background:var(--row-hover);color:var(--tx)}
.service-item.on{background:var(--acc-bg);color:var(--acc-fg);font-weight:600}
.service-item span:not(.service-count){flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.service-title{display:flex;align-items:baseline;flex-wrap:wrap;gap:4px 12px;margin-bottom:12px}
.service-title .section-title{margin:0}

/* ── Diagrams ────────────────────────────────────────────────────────── */
.graph-toolbar,.tree-toolbar{display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap;margin-bottom:14px}
.graph-filters,.tree-controls{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
.tree-zoom-label{min-width:44px;text-align:center;color:var(--mu);font-size:11.75px}
.graph-wrap,.tree-wrap{overflow:auto;max-height:700px;padding:16px;border-radius:var(--r-ctl);background:var(--bg);cursor:grab;user-select:none;-webkit-user-select:none}
.graph-wrap.panning,.tree-wrap.panning{cursor:grabbing}
.panning>svg{pointer-events:none}
:is(.graph-wrap,.tree-wrap)>svg{display:block;margin:auto}
.graph-legend,.tree-legend{display:flex;gap:18px;flex-wrap:wrap;color:var(--tx2);font-size:11.25px}
.graph-legend{margin-top:12px}
.graph-legend-item,.tree-legend-item{display:flex;align-items:center;gap:7px}
.graph-line{width:22px;border-top:1.5px solid var(--line)}
.graph-line.gw{border-top:2px solid var(--warn)}
.graph-dot,.tree-dot{width:10px;height:10px;border-radius:3px}
.tree-dot.root{background:var(--c1)}
.tree-dot.mg{background:var(--c2)}
.tree-dot.sub{background:var(--c4)}

.tabs{display:flex;gap:4px;margin-bottom:16px;border-bottom:1px solid var(--ln)}
.tabs button{padding:8px 14px 10px;border:0;background:none;color:var(--tx2);font-size:12px;font-weight:500;cursor:pointer}
.tabs button:hover{color:var(--tx)}
.tabs button[aria-selected=true]{color:var(--acc-fg);box-shadow:inset 0 -2px 0 var(--ac)}
.field{height:32px;max-width:100%;padding:0 8px;border:1px solid var(--ln2);border-radius:var(--r-ctl);background:var(--s1);color:var(--tx);font-family:inherit;font-size:11.75px}
.topo-search{flex:0 1 200px}
.topo-wrap{height:calc(100dvh - 330px);min-height:420px;max-height:none}
#topo-level~.table-search{margin:0}
.topo-wrap.dragging{cursor:grabbing}
.topo-hit{cursor:pointer;outline:0}
.topo-hit:is(:hover,:focus-visible)>rect:first-of-type{stroke:var(--ac);stroke-width:2}
.topo-near>rect:first-of-type{stroke:var(--near,var(--c2));stroke-width:2.5}
.topo-self>rect:first-of-type{stroke:var(--ac);stroke-width:3.5}
#topo-canvas>g{transition:opacity .15s}
.topo-strip{display:flex;align-items:center;gap:8px;height:42px;margin-bottom:6px;overflow-x:auto;white-space:nowrap;color:var(--tx2);font-size:11.75px;scrollbar-width:thin}
.topo-strip strong{color:var(--tx);font-weight:600}
.topo-peer{display:inline-flex;align-items:center;gap:6px;height:26px;padding:0 10px;border:1px solid var(--ln2);border-radius:13px;background:var(--s2);color:var(--tx);font:inherit;font-size:11.25px;cursor:pointer}
.topo-peer:hover{border-color:var(--ac)}
.topo-peer i{width:8px;height:8px;border-radius:50%}
.topo-found>rect:first-of-type{stroke:var(--hot);stroke-width:3}

/* ── Narrow screens: the menu becomes a drawer ───────────────────────── */
@media (max-width:900px){
  .titlebar{grid-template-columns:auto minmax(0,1fr) auto;gap:8px;padding:0 8px}
  .brand-name,.titlebar-search kbd,.status-wide{display:none}
  .titlebar-search input{padding-right:10px}
  .sidebar{position:absolute;z-index:60;inset:0 auto 0 0;transform:translateX(-100%);visibility:hidden;transition:transform .2s ease,visibility .2s}
  .nav-open .sidebar{transform:none;visibility:visible;box-shadow:var(--sh-pop)}
  .nav-open .nav-scrim{display:block;position:absolute;z-index:55;inset:0;background:var(--scrim)}
  .page-content{padding:18px 16px 40px}
  .kpi-grid{grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}
  .bottom-row,.cs-grid,.services{grid-template-columns:minmax(0,1fr)}
  .services-side{position:static}
  .side-panel [data-act=wide]{display:none}
  .services-list{max-height:260px;min-height:0}
}
@media (max-width:640px){
  .page-header{flex-direction:column;gap:10px}
  .page-header-title{font-size:18px;line-height:28px}
  .stat-tiles,.advisor-cards{grid-template-columns:repeat(2,minmax(0,1fr))}
  .card{padding:16px 14px}
  .kpi-card,.stat-tile{padding:13px 14px}
  .donut{width:96px;height:96px}
  .aer-table.simple{min-width:540px}
  .donut-wrap{gap:16px}
  .res-detail{padding:12px 14px 16px}
}
@media (prefers-reduced-motion:reduce){*,::before,::after{animation-duration:.01ms!important;transition-duration:.01ms!important}}
@media print{
  html,body{height:auto;overflow:visible;display:block}
  .titlebar,.sidebar,.statusbar,.side-panel,.pager-controls,.table-toolbar,.page-header-actions{display:none}
  .page-content{overflow:visible;padding:0}
  .card,.kpi-card,.stat-tile{break-inside:avoid;box-shadow:0 0 0 1px var(--ln)}
}
'@
}
