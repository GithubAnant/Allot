import MacDesktop from "./MacDesktop";
import { useState } from "react";
import s from "./Preview.module.css";

const ranges = [1,7,30,90,0];
const frames = ["limits", ...["cost","tokens"].flatMap(tab => ranges.map(days => tab+"-"+days))];

export default function Preview({active, views, onChange, open, setOpen}) {
  const [days, select] = useState(30);
  const limits = active.name === "Limits";
  const frame = limits ? "limits" : active.name.toLowerCase()+"-"+days;
  return <MacDesktop name="Allot" open={open} toggle={()=>setOpen(!open)}
    wallpaper="/ocean.webp" icon={<svg viewBox="0 0 100 100" fill="currentColor"><path d="M2 80Q0 79 0 76V72Q0 65 8 63C29 59 35 50 44 35C49 26 51 20 56 20C61 20 65 26 69 33Q74 42 82 42H98Q100 42 100 44V78Q100 81 97 80C70 62 38 62 2 80Z"/></svg>}>
    <div className={s.panel} role="region" aria-label="Allot menu bar demo with sample data">
      {frames.map(name => <img key={name} src={`/preview/${name}.webp`} width="800" height="1330"
        alt={frame===name ? (limits ? "Sample weekly limits remaining for Codex, Claude and Cursor" :
          active.name+" by provider and model, "+(days ? days+" days" : "all time")) : ""} loading="lazy" data-visible={frame===name}/>)}
      <div className={s.tabs} role="group" aria-label="Menu bar preview">
        {[views[1],views[2],views[0]].map(view => <button key={view.name} aria-label={`Preview ${view.name}`}
          aria-pressed={active===view} onClick={()=>onChange(view)}/>)}
      </div>
      {!limits && <div role="group" aria-label="Time range" className={s.range}>
        {ranges.map(n => <button key={n} aria-label={n ? n+"d" : "All"} aria-pressed={days===n} onClick={()=>select(n)}/>)}
      </div>}
      <button className={s.close} aria-label="Close preview" onClick={()=>setOpen(false)}/>
      <button className={s.quit} aria-label="Quit preview" onClick={()=>setOpen(false)}/>
    </div>
  </MacDesktop>;
}
