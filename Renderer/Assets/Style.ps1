function Get-AerStyleCss {
    return @'
@font-face{font-family:"Poppins";src:url(fonts/poppins-400.woff2) format("woff2");font-weight:400}
@font-face{font-family:"Poppins";src:url(fonts/poppins-500.woff2) format("woff2");font-weight:500}
@font-face{font-family:"Poppins";src:url(fonts/poppins-600.woff2) format("woff2");font-weight:600}
@font-face{font-family:"JetBrains Mono";src:url(fonts/jetbrains-mono-400.woff2) format("woff2");font-weight:400}

/* Colors, fonts and corners of the Kutia design system: Kutia Light and Kutia Dark. */
:root {
  color-scheme:light dark;
  --bg:light-dark(#f3f6fc,#090f26);--bg2:light-dark(#eaedf4,#0d1530);--surface:light-dark(#fff,#111a3a);--surface2:light-dark(#eaedf4,#1b2443);
  --border:light-dark(#d3d6e1,#292f45);--line:light-dark(#9b9fb2,#5b6480);--text:light-dark(#0b1238,#dce4f7);--muted:light-dark(#536179,#93a1c4);
  --accent:light-dark(#0957f5,#4d9dff);--accent2:light-dark(#063dac,#94c4ff);--btn:#0957f5;
  --good:light-dark(#09623e,#7be2bd);--warn:light-dark(#805000,#fcd571);--bad:light-dark(#b3261e,#faa3a3);
  --purple:light-dark(#5b2fc4,#c4b0ff);--cyan:light-dark(#0b6b78,#7fdce8);--orange:light-dark(#9a4a08,#ffb98a);
  --c1:light-dark(#0957f5,#4d9dff);--c2:light-dark(#6b3fd4,#a88dff);--c3:light-dark(#0b8a6a,#4fd1a5);--c4:light-dark(#b76e00,#f5b53d);
  --c5:light-dark(#0b7f95,#4cc9de);--c6:light-dark(#c2377e,#f07bb0);--c7:light-dark(#6f8fc9,#8fb0ea);--c8:light-dark(#536179,#93a1c4);
  --c1-bg:light-dark(#dfe9fe,#152a55);--c2-bg:light-dark(#ebe4fb,#2a2255);--c3-bg:light-dark(#dcf2ea,#123a36);--c4-bg:light-dark(#f7ebd8,#3a3020);
  --sidebar-bg:light-dark(#e6ecf8,#0f1733);
  --shadow:0 1px 2px light-dark(rgb(11 18 56 / .08),transparent),0 1px 6px light-dark(rgb(11 18 56 / .04),transparent);
}
:root:has(> head > meta[name="color-scheme"][content="light"]){color-scheme:light}
:root:has(> head > meta[name="color-scheme"][content="dark"]){color-scheme:dark}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
button,input{font-family:inherit}
.icon{fill:none;stroke:currentColor;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round;display:block}
.theme-btn{display:inline-flex;padding:7px;border:0;border-radius:7px;background:none;color:var(--muted);cursor:pointer}
.theme-btn:hover{background:var(--surface2);color:var(--text)}
.on-dark{display:none}
@media (prefers-color-scheme:dark){.on-dark{display:block}.on-light{display:none}}
:root:has(> head > meta[content="light"]) .on-light,:root:has(> head > meta[content="dark"]) .on-dark{display:block}
:root:has(> head > meta[content="light"]) .on-dark,:root:has(> head > meta[content="dark"]) .on-light{display:none}
*{box-sizing:border-box;margin:0;padding:0}
html,body{height:100%}
body{background:var(--bg);color:var(--text);font-family:Poppins,'Segoe UI',system-ui,Arial,sans-serif;display:flex;min-height:100vh;transition:background .2s,color .2s}

/* ── Sidebar ─────────────────────────────────────────────────────────── */
.sidebar{width:248px;background:var(--sidebar-bg);display:flex;flex-direction:column;position:fixed;top:0;left:0;bottom:0;z-index:100;overflow-y:auto;border-right:1px solid var(--border);transition:width .2s ease}
.sidebar-brand{padding:18px 16px;display:flex;align-items:center;gap:11px;flex-shrink:0;border-bottom:1px solid var(--border)}
.brand-name{font-size:14px;font-weight:600;color:var(--text);line-height:1.2}
.brand-sub{font-size:11.5px;color:var(--muted);margin-top:2px}
.sidebar-search{padding:12px 14px;flex-shrink:0;display:flex;align-items:center;gap:8px;border-bottom:1px solid var(--border)}
.sidebar-search-box{position:relative;flex:1;min-width:0}
.sidebar-search-icon{position:absolute;left:10px;top:50%;transform:translateY(-50%);color:var(--muted);pointer-events:none}
.sidebar-search input{width:100%;background:var(--surface2);border:1px solid var(--border);border-radius:8px;padding:7px 10px 7px 28px;font-size:13px;color:var(--text);outline:none;transition:border-color .15s}
.sidebar-toggle{flex-shrink:0;background:var(--surface2);border:1px solid var(--border);color:var(--muted);cursor:pointer;font-size:14px;line-height:1;padding:7px 10px;border-radius:8px;transition:all .15s}
.sidebar-toggle:hover{color:var(--text);border-color:var(--accent);background:color-mix(in srgb,var(--accent) 12%,transparent)}
.sidebar-search input::placeholder{color:var(--muted)}
.sidebar-search input:focus{border-color:var(--accent)}
.nav-empty{padding:14px 16px;font-size:12px;color:var(--muted);text-align:center}
.sidebar-nav{flex:1;padding:10px 0;overflow-y:auto}
.nav-section{display:flex;align-items:center;gap:6px;width:100%;padding:14px 16px 5px;font-size:11.5px;font-weight:600;color:var(--muted);background:none;border:none;cursor:pointer;font-family:inherit;transition:color .15s}
.nav-section:hover{color:var(--muted)}
.nav-section-label{flex:1;text-align:left}
.nav-section-chevron{font-size:8px;opacity:.6;transition:transform .2s}
.nav-group.collapsed .nav-section-chevron{transform:rotate(-90deg)}
.nav-group-items{overflow:hidden;max-height:600px;transition:max-height .25s ease}
.nav-group.collapsed .nav-group-items{max-height:0}
.sidebar-nav.searching .nav-group-items{max-height:600px}
.nav-item{display:flex;align-items:center;gap:9px;padding:9px 16px;color:var(--muted);font-size:13px;font-weight:500;cursor:pointer;transition:all .15s;border-left:2px solid transparent;text-decoration:none}
.nav-item:hover{color:var(--text);background:var(--surface2)}
.nav-item.active{color:var(--text);background:color-mix(in srgb,var(--accent) 15%,transparent);border-left-color:var(--accent)}
.nav-icon{width:18px;flex-shrink:0}
.nav-label{flex:1}
.nav-badge{font-size:11.5px;font-weight:600;padding:1px 6px;border-radius:10px;display:none}
.nav-badge.bad{background:color-mix(in srgb,var(--bad) 25%,transparent);color:var(--bad);display:inline}
.nav-badge.warn{background:color-mix(in srgb,var(--warn) 20%,transparent);color:var(--warn);display:inline}
.nav-divider{height:1px;background:var(--surface2);margin:6px 10px}
.sidebar-footer{padding:14px 16px;border-top:1px solid var(--border);flex-shrink:0}
.sidebar-tenant-label{font-size:11.5px;color:var(--muted);margin-bottom:4px}
.sidebar-tenant-val{font-size:12px;color:var(--muted);word-break:break-all;line-height:1.5}
.sidebar-version{font-size:11.5px;color:var(--muted);margin-top:8px}

/* ── Sidebar collapse (icon rail) ────────────────────────────────────── */
body.sidebar-collapsed .sidebar{width:64px}
body.sidebar-collapsed .page-wrapper{margin-left:64px}
body.sidebar-collapsed .sidebar-brand{justify-content:center;padding:18px 0}
body.sidebar-collapsed .sidebar-brand-text,
body.sidebar-collapsed .sidebar-search-box,
body.sidebar-collapsed .sidebar-footer,
body.sidebar-collapsed .nav-label,
body.sidebar-collapsed .nav-section-label,
body.sidebar-collapsed .nav-section-chevron{display:none}
body.sidebar-collapsed .sidebar-search{justify-content:center;padding:12px 0}
body.sidebar-collapsed .nav-section{display:none}
body.sidebar-collapsed .nav-group + .nav-group{margin-top:6px;padding-top:6px;border-top:1px solid var(--border)}
body.sidebar-collapsed .nav-item{justify-content:center;padding:10px 0;position:relative}
body.sidebar-collapsed .nav-group-items{max-height:none!important}
body.sidebar-collapsed .nav-badge{position:absolute;top:5px;right:13px;min-width:0;width:7px;height:7px;padding:0;font-size:0;border-radius:50%}

/* ── Page wrapper ────────────────────────────────────────────────────── */
.page-wrapper{margin-left:248px;flex:1;min-width:0;display:flex;flex-direction:column;min-height:100vh;transition:margin-left .2s ease}

/* ── Topbar ──────────────────────────────────────────────────────────── */
.topbar{background:var(--bg);border-bottom:1px solid var(--border);padding:11px 28px;display:flex;align-items:center;justify-content:space-between;position:sticky;top:0;z-index:50}
.topbar-left{display:flex;align-items:center;gap:14px;min-width:0}
.topbar-title{font-size:14px;font-weight:600;color:var(--text)}
.topbar-right{display:flex;align-items:center;gap:14px}
.topbar-meta{font-size:12px;color:var(--muted)}
.topbar-meta strong{color:var(--text)}
.topbar-actions{display:flex;align-items:center;gap:8px;padding-right:14px;border-right:1px solid var(--border)}
.topbar-action-label{font-size:11.5px;font-weight:600;color:var(--muted)}
.export-btn{display:inline-flex;align-items:center;gap:7px;min-height:32px;padding:7px 11px;border:1px solid var(--border);border-radius:8px;background:var(--surface);color:var(--text);text-decoration:none;font-size:12px;font-weight:600;transition:border-color .15s,background .15s,transform .15s}
.export-btn:hover{transform:translateY(-1px);background:var(--surface2);border-color:var(--accent);color:var(--accent2)}
.export-btn.excel{border-color:color-mix(in srgb,var(--good) 35%,transparent);background:color-mix(in srgb,var(--good) 9%,transparent)}
.export-btn.excel:hover{border-color:var(--good);color:var(--good)}
.export-btn.pdf{border-color:color-mix(in srgb,var(--bad) 35%,transparent);background:color-mix(in srgb,var(--bad) 8%,transparent)}
.export-btn.pdf:hover{border-color:var(--bad);color:var(--bad)}
@media (max-width:820px){.topbar{align-items:flex-start;gap:10px;flex-direction:column}.topbar-right{width:100%;justify-content:space-between}.topbar-actions{padding-right:10px}.topbar-action-label{display:none}}
@media (max-width:520px){.topbar-right{align-items:flex-start;flex-direction:column}.topbar-actions{border-right:none;padding-right:0;flex-wrap:wrap}.export-btn{min-height:30px;padding:6px 10px}}
.export-panel{display:flex;align-items:center;justify-content:space-between;gap:18px;margin-bottom:22px;padding:16px 18px;border:1px solid color-mix(in srgb,var(--accent) 32%,transparent);border-radius:10px;background:var(--surface);box-shadow:0 8px 26px light-dark(rgb(11 18 56 / .18),rgb(0 0 0 / .5))}
.export-panel-copy{min-width:0}
.export-panel-kicker{font-size:11.5px;font-weight:600;color:var(--accent2);margin-bottom:4px}
.export-panel-title{font-size:15px;font-weight:600;color:var(--text);line-height:1.2}
.export-panel-sub{font-size:12px;color:var(--muted);margin-top:4px;line-height:1.45}
.export-panel-actions{display:flex;align-items:center;gap:9px;flex-shrink:0}
@media (max-width:700px){.export-panel{align-items:flex-start;flex-direction:column}.export-panel-actions{width:100%;flex-wrap:wrap}}

/* ── Page content ────────────────────────────────────────────────────── */
.page-content{flex:1;padding:24px 28px}
.page{display:none}
.page.active{display:block;animation:fadein .18s ease}
@keyframes fadein{from{opacity:0;transform:translateY(5px)}to{opacity:1;transform:translateY(0)}}

/* ── Section title ───────────────────────────────────────────────────── */
.section-title{font-size:11.5px;font-weight:600;color:var(--muted);margin-bottom:14px;margin-top:0;display:flex;align-items:center;gap:8px}
.section-title::after{content:'';flex:1;height:1px;background:var(--border)}

/* ── Page header (detail pages) ─────────────────────────────────────── */
.page-header{display:flex;align-items:center;gap:14px;margin-bottom:22px;padding-bottom:18px;border-bottom:1px solid var(--border)}
.page-header-title{font-size:20px;font-weight:600;color:var(--text)}
.page-header-sub{font-size:13px;color:var(--muted);margin-top:3px}
.page-header-chips{margin-left:auto;display:flex;gap:8px;align-items:center}
.chip{padding:4px 12px;border-radius:20px;font-size:12px;font-weight:600}
.chip.bad{background:color-mix(in srgb,var(--bad) 12%,transparent);border:1px solid color-mix(in srgb,var(--bad) 30%,transparent);color:var(--bad)}
.chip.warn{background:color-mix(in srgb,var(--warn) 12%,transparent);border:1px solid color-mix(in srgb,var(--warn) 30%,transparent);color:var(--warn)}
.chip.blue{background:color-mix(in srgb,var(--accent) 12%,transparent);border:1px solid color-mix(in srgb,var(--accent) 30%,transparent);color:var(--accent2)}
.chip.good{background:color-mix(in srgb,var(--good) 12%,transparent);border:1px solid color-mix(in srgb,var(--good) 30%,transparent);color:var(--good)}

/* ── KPI grid ────────────────────────────────────────────────────────── */
.kpi-grid{display:grid;grid-template-columns:repeat(4,1fr);gap:14px;margin-bottom:26px}
.kpi-card{box-shadow:var(--shadow);background:var(--surface);border:1px solid var(--border);border-radius:12px;padding:18px 20px;position:relative;overflow:hidden;transition:border-color .2s}
.kpi-card:hover{border-color:var(--accent)}
.kpi-label{font-size:11.5px;color:var(--muted);margin-bottom:8px}
.kpi-value{font-size:28px;font-weight:600;line-height:1;margin-bottom:5px}
.kpi-hint{font-size:12px;color:var(--muted)}

/* ── Stat tiles (compute summary) ────────────────────────────────────── */
.stat-tiles{display:grid;grid-template-columns:repeat(6,1fr);gap:12px;margin-bottom:24px}
@media (max-width:1200px){.stat-tiles{grid-template-columns:repeat(3,1fr)}}
@media (max-width:640px){.stat-tiles{grid-template-columns:repeat(2,1fr)}}
.stat-tile{box-shadow:var(--shadow);background:var(--surface);border:1px solid var(--border);border-radius:10px;padding:14px 16px;display:flex;flex-direction:column;gap:7px;transition:border-color .2s}
.stat-tile:hover{border-color:var(--accent)}
.stat-tile-label{font-size:11.5px;color:var(--muted);display:flex;align-items:center;gap:6px}
.stat-tile-value{font-size:22px;font-weight:600;color:var(--text);line-height:1}
.stat-tile-unit{font-size:13px;font-weight:600;color:var(--muted);margin-left:4px}
.stat-tile-sub{font-size:12px;color:var(--muted);margin-top:-2px}
.cat-pill{display:inline-block;font-size:12px;line-height:1.6;padding:1px 8px;border-radius:10px;margin:2px 4px 2px 0;border:1px solid var(--border);white-space:nowrap}
.cat-pill.on{color:var(--good);border-color:color-mix(in srgb,var(--good) 35%,transparent);background:color-mix(in srgb,var(--good) 10%,transparent)}
.cat-pill.off{color:var(--muted);background:var(--bg2)}
.diag-setting{border:1px solid var(--border);border-radius:8px;padding:10px 12px;margin-bottom:8px;background:var(--bg2)}
.diag-setting-name{font-weight:600;font-size:13px;margin-bottom:8px}
.diag-cats{display:flex;align-items:baseline;gap:8px;margin-top:6px;flex-wrap:wrap}
.diag-cats-label{font-size:11.5px;color:var(--muted);min-width:56px}

/* ── Summary cards (overview) ────────────────────────────────────────── */
.summary-grid{display:grid;grid-template-columns:repeat(3,1fr);gap:14px;margin-bottom:8px}
.summary-card{box-shadow:var(--shadow);background:var(--surface);border:1px solid var(--border);border-radius:12px;padding:20px;cursor:pointer;transition:all .2s;text-decoration:none;display:flex;align-items:center;gap:16px}
.summary-card:hover{transform:translateY(-2px);box-shadow:0 6px 20px light-dark(rgb(11 18 56 / .18),rgb(0 0 0 / .5))}
.summary-card.security:hover{border-color:var(--bad);box-shadow:0 6px 20px color-mix(in srgb,var(--bad) 12%,transparent)}
.summary-card.cost:hover{border-color:var(--warn);box-shadow:0 6px 20px color-mix(in srgb,var(--warn) 12%,transparent)}
.summary-card.advisor:hover{border-color:var(--accent);box-shadow:0 6px 20px color-mix(in srgb,var(--accent) 12%,transparent)}
.summary-icon-wrap{width:48px;height:48px;border-radius:12px;display:flex;align-items:center;justify-content:center;font-size:22px;flex-shrink:0}
.summary-card.security .summary-icon-wrap{background:color-mix(in srgb,var(--bad) 12%,transparent)}
.summary-card.cost     .summary-icon-wrap{background:color-mix(in srgb,var(--warn) 10%,transparent)}
.summary-card.advisor  .summary-icon-wrap{background:color-mix(in srgb,var(--accent) 10%,transparent)}
.summary-value{font-size:26px;font-weight:600;line-height:1;margin-bottom:3px}
.summary-card.security .summary-value{color:var(--bad)}
.summary-card.cost     .summary-value{color:var(--warn)}
.summary-card.advisor  .summary-value{color:var(--accent2)}
.summary-label{font-size:13px;font-weight:600;color:var(--text)}
.summary-hint{font-size:12px;color:var(--muted);margin-top:2px}
.summary-arrow{margin-left:auto;color:var(--muted);font-size:16px;flex-shrink:0;opacity:.5}

/* ── Cards ───────────────────────────────────────────────────────────── */
.card{box-shadow:var(--shadow);background:var(--surface);border:1px solid var(--border);border-radius:12px;padding:20px;margin-bottom:16px}
.card:last-child{margin-bottom:0}
.card h3{font-size:13px;font-weight:600;color:var(--text);margin-bottom:16px}
.charts-row{display:grid;grid-template-columns:1fr 1fr 1fr;gap:14px;margin-bottom:16px}

/* ── Donut ────────────────────────────────────────────────────────────── */
.donut-wrap{display:flex;align-items:center;gap:18px}
.legend-item{display:flex;align-items:flex-start;gap:8px;margin-bottom:7px;font-size:13px}
.legend-dot{width:7px;height:7px;border-radius:50%;flex-shrink:0;margin-top:4px}
.legend-label{color:var(--muted);flex:1;min-width:0;white-space:normal;word-break:break-word;line-height:1.35}
.legend-val{color:var(--text);font-weight:600;font-size:13px;flex-shrink:0;margin-left:4px}

/* ── Bar charts ──────────────────────────────────────────────────────── */
.bar-item{display:flex;align-items:center;gap:9px;margin-bottom:8px;font-size:13px}
.bar-label{color:var(--muted);width:120px;flex-shrink:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.bar-track{flex:1;background:var(--bg2);border-radius:4px;height:5px}
.bar-fill{height:5px;border-radius:4px;transition:width .5s cubic-bezier(.4,0,.2,1)}
.bar-count{width:32px;text-align:right;font-weight:600;color:var(--accent2);font-size:12px}

/* ── Advisor ─────────────────────────────────────────────────────────── */
.advisor-header{display:flex;align-items:center;gap:12px;margin-bottom:18px}
.advisor-header h3{font-size:14px;font-weight:600;margin-bottom:0}
.high-impact-badge{background:color-mix(in srgb,var(--bad) 20%,transparent);color:var(--bad);border:1px solid color-mix(in srgb,var(--bad) 30%,transparent);font-size:12px;font-weight:600;padding:3px 10px;border-radius:20px}
.advisor-cards{display:grid;grid-template-columns:repeat(5,1fr);gap:12px}
.advisor-cat{background:var(--bg2);border:1px solid var(--border);border-radius:10px;padding:16px;display:flex;align-items:center;gap:12px;transition:border-color .2s}
.advisor-cat:hover{border-color:var(--accent)}
.advisor-cat-count{font-size:24px;font-weight:600;line-height:1}
.advisor-cat-label{font-size:12px;font-weight:600;color:var(--text);margin-top:2px}
.advisor-cat-sub{font-size:11.5px;color:var(--muted)}
.advisor-cat.security    .advisor-cat-count{color:var(--bad)}
.advisor-cat.reliability .advisor-cat-count{color:var(--warn)}
.advisor-cat.cost        .advisor-cat-count{color:var(--good)}
.advisor-cat.performance .advisor-cat-count{color:var(--purple)}
.advisor-cat.excellence  .advisor-cat-count{color:var(--accent2)}

/* ── Issue list ──────────────────────────────────────────────────────── */
.issue-item{display:flex;align-items:center;gap:10px;padding:11px 0;border-bottom:1px solid var(--border);font-size:13px}
.issue-item:last-child{border-bottom:none}
.badge{padding:2px 8px;border-radius:20px;font-size:11.5px;font-weight:600;white-space:nowrap;flex-shrink:0}
.badge.critical{background:color-mix(in srgb,var(--bad) 14%,transparent);color:var(--bad)}
.badge.high{background:color-mix(in srgb,var(--orange) 14%,transparent);color:var(--orange)}
.badge.medium{background:color-mix(in srgb,var(--warn) 14%,transparent);color:var(--warn)}
.badge.info{background:color-mix(in srgb,var(--accent) 14%,transparent);color:var(--accent2)}
.badge.low{background:color-mix(in srgb,var(--accent) 14%,transparent);color:var(--accent2)}
.badge.waste{background:color-mix(in srgb,var(--purple) 14%,transparent);color:var(--purple)}
.issue-text{flex:1;min-width:0}
.issue-title{color:var(--text);font-weight:500;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.issue-sub{color:var(--muted);font-size:12px;margin-top:2px}
.issue-count{color:var(--accent2);font-weight:600;font-size:13px;flex-shrink:0;min-width:32px;text-align:right}

/* ── Bottom row (overview) ───────────────────────────────────────────── */
.bottom-row{display:grid;grid-template-columns:1fr 1fr;gap:14px;margin-bottom:8px}

/* ── Cloud structure grid ────────────────────────────────────────────── */
.cs-grid{display:grid;grid-template-columns:1fr 1fr;gap:14px;align-items:start}
@media (max-width:1100px){.cs-grid{grid-template-columns:1fr}}
.aer-table.simple{min-width:0;table-layout:auto}
.aer-table.simple thead th{padding:9px 12px}
.aer-table.simple tbody td{white-space:normal;word-break:break-word;padding:12px 12px}

/* ── Warn banner ─────────────────────────────────────────────────────── */
.warn-banner{background:color-mix(in srgb,var(--warn) 14%,transparent);border:1px solid color-mix(in srgb,var(--warn) 14%,transparent);color:var(--warn);border-radius:8px;padding:10px 14px;margin-bottom:20px;font-size:13px}

/* ── Empty state ─────────────────────────────────────────────────────── */
.empty-state{padding:28px 16px;text-align:center;color:var(--muted);font-size:13px}

/* ── Pagination ──────────────────────────────────────────────────────── */
.pager{display:flex;align-items:center;justify-content:space-between;margin-top:14px;padding-top:12px;border-top:1px solid var(--border)}
.pager-info{font-size:12px;color:var(--muted)}
.pager-controls{display:flex;align-items:center;gap:6px}
.pager-btn{background:var(--surface2);border:1px solid var(--border);border-radius:7px;padding:5px 11px;font-size:13px;color:var(--text);cursor:pointer;transition:all .15s;min-width:32px}
.pager-btn:hover:not(:disabled){border-color:var(--accent);color:var(--accent2)}
.pager-btn:disabled{opacity:.35;cursor:not-allowed}
.pager-btn.active{background:var(--btn);border-color:var(--btn);color:#fff;font-weight:600}
.pager-ellipsis{color:var(--muted);font-size:13px;padding:0 2px}

/* ── Data table ──────────────────────────────────────────────────────── */
.table-toolbar{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-bottom:14px;flex-wrap:wrap}
.table-search{position:relative;flex:1;max-width:340px}
.table-search input{width:100%;background:var(--bg2);border:1px solid var(--border);border-radius:8px;padding:8px 12px 8px 32px;font-size:13px;color:var(--text);outline:none;transition:border-color .15s}
.table-search input:focus{border-color:var(--accent)}
.table-search-icon{position:absolute;left:11px;top:50%;transform:translateY(-50%);color:var(--muted);font-size:13px;pointer-events:none}
.table-active-filters{display:flex;gap:6px;flex-wrap:wrap;align-items:center}
.table-cols-btn{margin-left:auto;flex-shrink:0;background:var(--surface2);border:1px solid var(--border);color:var(--text);border-radius:8px;padding:7px 12px;font-size:13px;font-weight:600;cursor:pointer;transition:all .15s}
.table-cols-btn:hover{border-color:var(--accent);color:var(--accent2)}
.filter-tag{background:color-mix(in srgb,var(--accent) 12%,transparent);border:1px solid color-mix(in srgb,var(--accent) 30%,transparent);color:var(--accent2);font-size:11.5px;font-weight:600;padding:3px 8px;border-radius:14px;display:flex;align-items:center;gap:5px}
.filter-tag-x{cursor:pointer;opacity:.7;font-weight:600}
.filter-tag-x:hover{opacity:1}
.filter-clear-all{font-size:12px;color:var(--muted);cursor:pointer;text-decoration:underline;background:none;border:none}
.filter-clear-all:hover{color:var(--text)}

.table-scroll{overflow-x:auto;border:1px solid var(--border);border-radius:10px}
table.aer-table{width:100%;border-collapse:collapse;table-layout:fixed;font-size:13px;min-width:900px}
.aer-table thead th{background:var(--bg2);color:var(--muted);font-weight:600;font-size:11.5px;text-align:left;padding:0;position:relative;border-bottom:1px solid var(--border);white-space:nowrap;overflow:hidden}
.th-inner{display:flex;align-items:center;gap:6px;padding:11px 12px}
.th-label{flex:1;overflow:hidden;text-overflow:ellipsis}
.th-filter-btn{background:none;border:none;color:var(--muted);cursor:pointer;font-size:12px;padding:2px;border-radius:4px;flex-shrink:0;transition:color .15s;line-height:1}
.th-filter-btn:hover{color:var(--accent2)}
.th-filter-btn.has-filter{color:var(--accent2)}
.col-resizer{position:absolute;right:0;top:0;height:100%;width:6px;cursor:col-resize;user-select:none}
.col-resizer:hover,.col-resizer.resizing{background:var(--accent)}
.aer-table tbody td{padding:10px 12px;border-bottom:1px solid var(--border);color:var(--text);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.aer-table tbody tr:last-child td{border-bottom:none}
.aer-table tbody tr:hover td{background:var(--surface2)}
.cell-muted{color:var(--muted)}
.cell-mono{font-family:'JetBrains Mono','Cascadia Mono',Consolas,monospace;font-size:12px}
.status-pill{display:inline-flex;align-items:center;gap:5px;font-size:12px}
.status-dot{width:6px;height:6px;border-radius:50%;flex-shrink:0;background:var(--muted)}
.status-dot.ok{background:var(--good)}
.status-dot.warn{background:var(--warn)}
.status-dot.bad{background:var(--bad)}
.portal-btn{display:inline-flex;align-items:center;gap:5px;background:var(--surface2);border:1px solid var(--border);border-radius:6px;padding:4px 9px;font-size:12px;color:var(--accent2);text-decoration:none;white-space:nowrap;transition:all .15s}
.portal-btn:hover{border-color:var(--accent);background:color-mix(in srgb,var(--accent) 10%,transparent)}

/* ── Filter dropdown ─────────────────────────────────────────────────── */
.filter-dropdown{position:absolute;z-index:200;background:var(--surface);border:1px solid var(--border);border-radius:10px;box-shadow:0 10px 30px light-dark(rgb(11 18 56 / .18),rgb(0 0 0 / .5));width:240px;display:none;overflow:hidden}
.filter-dropdown.open{display:block}
.filter-dd-search{padding:10px;border-bottom:1px solid var(--border)}
.filter-dd-search input{width:100%;background:var(--bg2);border:1px solid var(--border);border-radius:7px;padding:6px 10px;font-size:13px;color:var(--text);outline:none}
.filter-dd-search input:focus{border-color:var(--accent)}
.filter-dd-actions{display:flex;justify-content:space-between;padding:8px 12px;border-bottom:1px solid var(--border)}
.filter-dd-action{background:none;border:none;color:var(--accent2);font-size:12px;cursor:pointer;font-weight:600}
.filter-dd-action:hover{text-decoration:underline}
.filter-dd-list{max-height:240px;overflow-y:auto;padding:6px 0}
.filter-dd-item{display:flex;align-items:center;gap:9px;padding:6px 12px;font-size:13px;color:var(--text);cursor:pointer;transition:background .12s}
.filter-dd-item:hover{background:var(--surface2)}
.filter-dd-item input{cursor:pointer;accent-color:var(--accent);flex-shrink:0}
.filter-dd-item-label{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.filter-dd-item-count{color:var(--muted);font-size:11.5px;flex-shrink:0}
.filter-dd-empty{padding:14px;text-align:center;color:var(--muted);font-size:12px}

/* ── Table row accordion (resource detail) ───────────────────────────── */
.aer-table tbody tr.data-row{cursor:pointer}
.aer-table tbody tr.data-row .row-chevron{display:inline-block;transition:transform .2s;color:var(--muted);font-size:11.5px;margin-right:6px}
.aer-table tbody tr.data-row.expanded .row-chevron{transform:rotate(90deg);color:var(--accent2)}
.aer-table tbody tr.data-row.expanded td{background:var(--surface2)}
.detail-row > td{padding:0!important;background:var(--bg2)!important;border-bottom:1px solid var(--border)}
.res-detail{padding:18px 20px;animation:fadein .18s ease}
.res-detail-section{margin-bottom:16px}
.res-detail-section:last-child{margin-bottom:0}
.res-detail-label{font-size:11.5px;font-weight:600;color:var(--muted);margin-bottom:8px}
.res-detail-id{display:flex;align-items:center;gap:8px;background:var(--surface);border:1px solid var(--border);border-radius:8px;padding:9px 12px;font-family:'JetBrains Mono','Cascadia Mono',Consolas,monospace;font-size:12px;color:var(--text);word-break:break-all;line-height:1.5}
.res-detail-text{font-size:13px;color:var(--text);line-height:1.6;background:var(--surface);border:1px solid var(--border);border-radius:8px;padding:10px 13px;overflow-wrap:anywhere}
.res-detail-text ol,.res-detail-text ul{margin:6px 0;padding-left:22px}
.res-detail-text li{margin:3px 0}
.res-detail-text a{color:var(--accent2);word-break:break-all}
.res-detail-text p{margin:6px 0}
.res-detail-text code{background:var(--bg2);padding:1px 5px;border-radius:4px;font-size:12px}
.copy-btn{flex-shrink:0;background:var(--surface2);border:1px solid var(--border);border-radius:6px;padding:3px 9px;font-size:11.5px;color:var(--accent2);cursor:pointer;transition:all .15s;white-space:nowrap}
.copy-btn:hover{border-color:var(--accent);background:color-mix(in srgb,var(--accent) 10%,transparent)}

/* ── Peering / relationship graph ────────────────────────────────────── */
.graph-toolbar{display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap;margin-bottom:12px}
.graph-filters{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
.graph-filter-btn{background:var(--surface2);border:1px solid var(--border);color:var(--text);border-radius:8px;padding:6px 11px;font-size:13px;font-weight:600;cursor:pointer;transition:all .15s}
.graph-filter-btn:hover{border-color:var(--accent);color:var(--accent2)}
.graph-filter-btn.active{border-color:var(--accent);color:var(--accent2);background:color-mix(in srgb,var(--accent) 10%,transparent)}
.graph-wrap{overflow:auto;max-height:700px;cursor:grab;user-select:none;-webkit-user-select:none;border:1px solid var(--border);border-radius:10px;background:var(--bg2)}
.graph-wrap.panning{cursor:grabbing}
.graph-wrap.panning #vnet-graph-svg{pointer-events:none}
#vnet-graph-svg{display:block;margin:auto}
.graph-legend{display:flex;gap:18px;flex-wrap:wrap;margin-top:12px;font-size:12px;color:var(--muted)}
.graph-legend-item{display:flex;align-items:center;gap:7px}
.graph-line{display:inline-block;width:22px;height:0;border-top:1.5px solid var(--line)}
.graph-line.gw{border-top:2px solid var(--warn)}
.graph-dot{display:inline-block;width:11px;height:11px;border-radius:3px}

/* ── Key/value grid (contextual row details) ─────────────────────────── */
.kv-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));gap:14px 28px;align-items:start}
.kv{display:flex;flex-direction:column;gap:4px;min-width:0;padding-right:12px}
.kv-k{font-size:11.5px;color:var(--muted);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.kv-v{font-size:13px;color:var(--text);font-weight:600;overflow-wrap:anywhere;word-break:break-word;white-space:normal;line-height:1.45}

/* ── Tag pills ───────────────────────────────────────────────────────── */
.res-tags{display:flex;flex-wrap:wrap;gap:7px}
.tag-pill{display:inline-flex;align-items:center;max-width:100%;border-radius:16px;font-size:12px;font-weight:500;overflow:hidden;border:1px solid color-mix(in srgb,var(--accent) 30%,transparent)}
.tag-key{padding:3px 8px;font-weight:600;background:color-mix(in srgb,var(--accent) 15%,transparent);color:var(--accent2);flex-shrink:0}
.tag-val{padding:3px 9px;background:var(--surface2);color:var(--text);overflow-wrap:anywhere;min-width:0}
.tags-empty{font-size:12px;color:var(--muted);font-style:italic}

/* ── Generic pills (cloud structure accordion) ───────────────────────── */
.pill-row{display:flex;flex-wrap:wrap;gap:8px}
.pill{display:inline-flex;align-items:center;gap:6px;padding:5px 13px;border-radius:16px;font-size:12px;font-weight:600;border:1px solid}
.pill-yellow{background:color-mix(in srgb,var(--warn) 15%,transparent);color:var(--warn);border-color:color-mix(in srgb,var(--warn) 40%,transparent)}
.pill-blue{background:color-mix(in srgb,var(--accent) 15%,transparent);color:var(--accent2);border-color:color-mix(in srgb,var(--accent) 40%,transparent)}
.pill-cyan{background:color-mix(in srgb,var(--cyan) 15%,transparent);color:var(--cyan);border-color:color-mix(in srgb,var(--cyan) 40%,transparent)}
.pill-purple{background:color-mix(in srgb,var(--purple) 15%,transparent);color:var(--purple);border-color:color-mix(in srgb,var(--purple) 40%,transparent)}
.pill-orange{background:color-mix(in srgb,var(--orange) 15%,transparent);color:var(--orange);border-color:color-mix(in srgb,var(--orange) 40%,transparent)}

/* ── Hierarchy tree diagram (inline SVG org-chart) ───────────────────── */
.tree-toolbar{display:flex;justify-content:space-between;align-items:center;gap:14px;flex-wrap:wrap;margin-bottom:14px}
.tree-legend{display:flex;gap:18px;flex-wrap:wrap}
.tree-legend-item{display:flex;align-items:center;gap:7px;font-size:12px;color:var(--muted)}
.tree-dot{width:11px;height:11px;border-radius:3px;border:1px solid}
.tree-dot.root{background:color-mix(in srgb,var(--accent) 25%,transparent);border-color:var(--accent)}
.tree-dot.mg{background:color-mix(in srgb,var(--purple) 20%,transparent);border-color:color-mix(in srgb,var(--purple) 14%,transparent)}
.tree-dot.sub{background:color-mix(in srgb,var(--warn) 20%,transparent);border-color:color-mix(in srgb,var(--warn) 14%,transparent)}
.tree-controls{display:flex;align-items:center;gap:6px}
.tree-btn{background:var(--surface);border:1px solid var(--border);color:var(--text);border-radius:8px;padding:6px 11px;font-size:13px;font-weight:600;cursor:pointer;line-height:1;transition:background .15s,border-color .15s,color .15s}
.tree-btn:hover:not(:disabled){border-color:var(--accent);color:var(--accent2)}
.tree-btn:disabled{opacity:.45;cursor:not-allowed}
.tree-btn.primary{background:var(--btn);border-color:var(--btn);color:#fff}
.tree-btn.primary:hover:not(:disabled){filter:brightness(1.08);color:#fff}
.tree-zoom-label{font-size:13px;color:var(--muted);min-width:44px;text-align:center;font-variant-numeric:tabular-nums}
.tree-wrap{overflow:auto;padding:14px 6px 28px;max-height:660px;cursor:grab;user-select:none;-webkit-user-select:none}
.tree-wrap.panning{cursor:grabbing}
.tree-wrap.panning #mg-svg{pointer-events:none}
#mg-svg{display:block}
ul.tree{display:flex;justify-content:center;gap:26px;padding:0;margin:0;min-width:min-content}
ul.tree, .tree ul{list-style:none}
.tree ul{position:relative;padding-top:24px;display:flex;justify-content:center;margin:0}
.tree li{list-style:none;position:relative;padding:24px 12px 0;display:flex;flex-direction:column;align-items:center}
.tree li::before,.tree li::after{content:'';position:absolute;top:0;right:50%;border-top:1px solid var(--border);width:50%;height:24px}
.tree li::after{right:auto;left:50%;border-left:1px solid var(--border)}
.tree li:only-child::before,.tree li:only-child::after{display:none}
.tree li:only-child{padding-top:24px}
.tree li:first-child::before,.tree li:last-child::after{border:0 none}
.tree li:last-child::before{border-right:1px solid var(--border);border-radius:0 6px 0 0}
.tree li:first-child::after{border-radius:6px 0 0 0}
.tree ul::before{content:'';position:absolute;top:0;left:50%;border-left:1px solid var(--border);width:0;height:24px}
ul.tree > li{padding-top:0}
ul.tree > li::before,ul.tree > li::after{display:none}
.tree-node{display:inline-flex;align-items:center;gap:7px;border:1px solid var(--border);border-radius:10px;padding:9px 14px;font-size:13px;font-weight:600;white-space:nowrap;background:var(--surface);max-width:220px;overflow:hidden;text-overflow:ellipsis;transition:transform .15s,box-shadow .15s}
.tree-node:hover{transform:translateY(-1px);box-shadow:0 4px 14px light-dark(rgb(11 18 56 / .18),rgb(0 0 0 / .5))}
.tree-node.tree-root{border-color:var(--accent);background:color-mix(in srgb,var(--accent) 12%,transparent);color:var(--accent2);font-weight:600}
.tree-node.tree-mg{border-color:color-mix(in srgb,var(--purple) 14%,transparent);background:color-mix(in srgb,var(--purple) 10%,transparent);color:var(--purple)}
.tree-node.tree-sub{border-color:color-mix(in srgb,var(--warn) 45%,transparent);background:color-mix(in srgb,var(--warn) 10%,transparent);color:var(--warn)}

/* ── Phones ──────────────────────────────────────────────────────────── */
@media (max-width:760px){
  .page-content{padding:18px 14px}.topbar{padding:11px 14px}
  .kpi-grid,.advisor-cards{grid-template-columns:1fr 1fr}
  .charts-row,.bottom-row,.summary-grid{grid-template-columns:1fr}
  .page-header{align-items:flex-start;flex-direction:column}.page-header-chips{margin-left:0;flex-wrap:wrap}
  .bottom-row>*,.charts-row>*{min-width:0}.tree-controls{flex-wrap:wrap}.issue-title{white-space:normal}.issue-sub,.advisor-cat{overflow-wrap:anywhere;min-width:0}
  .advisor-cat-sub{display:none}
  .card{padding:16px 14px}.footer{flex-direction:column;align-items:flex-start;gap:6px;padding:13px 14px}
}

/* ── Footer ──────────────────────────────────────────────────────────── */
.footer{border-top:1px solid var(--border);padding:13px 28px;display:flex;justify-content:space-between;align-items:center;font-size:12px;color:var(--muted);flex-shrink:0}
'@
}
