import { useState } from "react";
import s from "./Preview.module.css";

// Illustrative snapshots only. Prices in cents, token counts in thousands.
const ranges = ["1d", "7d", "30d", "90d", "All"];
const models = [
  ["Claude", "Opus 4.6", [234, 1460, 6292, 16742, 25346], [182, 1420, 6500, 17760, 24360]],
  ["Codex", "GPT-5.4", [126, 1248, 3850, 13460, 20480], [380, 3150, 9490, 32200, 51000]],
  ["Cursor", "Composer 2", [94, 510, 1832, 4730, 6912], [245, 1610, 5400, 15490, 23970]],
  ["Claude", "Sonnet 4.6", [58, 350, 1176, 3060, 4595], [138, 910, 3310, 8930, 11900]],
  ["Codex", "GPT-5.4 mini", [23, 186, 692, 2039, 3140], [154, 1450, 5130, 15620, 22720]],
];
const pools = [
  ["Codex", [["Weekly", 86, "6d 7h"]]],
  ["Claude", [["Weekly", 72, "6d 4h"], ["Weekly · Opus", 61, "6d 4h"]]],
  ["Cursor", [["Cursor Models", 93, "19d 21h"], ["Other Models", 0, "19d 21h"]]],
];
const money = n => "$" + (n / 100).toFixed(2);
const tokens = n => n < 1000 ? n + "K" : +(n / 1000).toFixed(2) + "M";
function Logo({name}) {
  return <img src={`/providers/${name.toLowerCase()}.png`} alt="" width="16" height="16"/>;
}

function Limits() {
  return pools.map(([name, rows]) => <div key={name} className={s.pool}>
    <strong><Logo name={name}/>{name}</strong>
    {rows.map(([label, left, reset]) => <div className={s.limit} key={label}>
      <div>{label}<div><b>{left}%</b> left</div></div>
      <div className={s.track}>
        <div style={{width:left+"%", background:name==="Claude"?"#643c31":"#494949"}}/>
        <span>↻ {reset}</span>
      </div>
    </div>)}
  </div>);
}

function History({cost, period, select}) {
  const rows = models.map(([name, model, usd, count]) => ({name, model, usd:usd[period], count:count[period]}));
  const sum = list => list.reduce((a,b) => ({usd:a.usd+b.usd, count:a.count+b.count}), {usd:0,count:0});
  const total = sum(rows);
  const key = cost ? "usd" : "count";
  const sort = (a,b) => b[key]-a[key];
  const value = row => cost ? money(row.usd) : tokens(row.count);
  const providers = pools.map(([name]) => ({name,...sum(rows.filter(row => row.name===name))}));
  return <>
    <div className={s.summary}>
      <div aria-live="polite">{cost?"Total cost":"Processed tokens"}<b>{value(total)}</b>
        {["Last 24 hours","Last 7 days","Last 30 days","Last 90 days","All time"][period]}
        {cost && " · API estimate"}
      </div>
      <div role="group" aria-label="Time range" className={s.range}>
        {ranges.map((label,i) => <button key={label} aria-pressed={period===i} onClick={()=>select(i)}>{label}</button>)}
      </div>
    </div>
    {providers.sort(sort).map(row => <div key={row.name} className={s.provider}>
      <strong><Logo name={row.name}/>{row.name}<span>{value(row)}</span></strong>
      {+(100*row[key]/total[key]).toFixed(1)}% of {cost?"cost":"tokens"} · {cost?tokens(row.count)+" tokens":money(row.usd)}
    </div>)}
    <strong>Breakdown</strong>
    <div className={s.table}>
      <div><span>Model</span><span>Tokens</span><span>Cost</span></div>
      {rows.sort(sort).map(row => <div key={row.model}>
        <span><Logo name={row.name}/>{row.model}</span><span>{tokens(row.count)}</span><span>{money(row.usd)}</span>
      </div>)}
    </div>
  </>;
}

export default function Preview({active, views, onChange}) {
  const [period, select] = useState(2);
  return <div className={s.desktop}>
    <div className={s.menubar} aria-hidden="true">
      <svg viewBox="0 0 100 100" fill="currentColor"><path d="M2 80V66Q34 61 49 25Q57 12 67 32Q73 43 98 42V80Q50 53 2 80Z"/></svg>
      <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5"><path d="M2 8Q12 0 22 8M5 12Q12 6 19 12M8 16Q12 12 16 16M11 20h2"/></svg>
      <svg viewBox="0 0 26 14" fill="none" stroke="currentColor"><rect x="1" y="1" width="22" height="12" rx="3"/><path d="M3 3h17v8H3zM25 5v4" fill="currentColor"/></svg>
      9:41 AM
    </div>
    <div className={s.panel} role="region" aria-label="Allot menu bar demo with sample data">
      <div className={s.tabs} role="group" aria-label="Menu bar preview">
        {[views[1],views[2],views[0]].map(view => <button key={view.name} aria-label={`Preview ${view.name}`}
          aria-pressed={active===view} onClick={()=>onChange(view)}>{view.name}</button>)}
      </div>
      <div className={s.body}>
        {active.name==="Limits"?<Limits/>:<History cost={active.name==="Cost"} period={period} select={select}/>}
      </div>
      <div className={s.bottom}>Refreshes every 5 min<span>Sample data</span></div>
    </div>
  </div>;
}
