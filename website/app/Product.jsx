"use client";

import { useState } from "react";
import styles from "./Product.module.css";

const views = [
  {
    name: "Limits",
    icon: "M3 18a10 10 0 1 1 18 0H3Zm9-4 5-6",
    image: "/limits.png",
    alt: "Remaining allowances and reset times for Codex, Claude and Cursor",
    benefit: "See how much you have left on each plan and when each limit resets.",
  },
  {
    name: "Cost",
    icon: "M12 2v20m4-15H10a2.5 2.5 0 0 0 0 5h4a2.5 2.5 0 0 1 0 5H7",
    image: "/cost.png",
    alt: "Estimated API costs by provider and model over 30 days",
    benefit: "Compare estimated API costs across providers and individual models.",
  },
  {
    name: "Tokens",
    icon: "m2 7 10-5 10 5-10 5L2 7Zm0 5 10 5 10-5M2 17l10 5 10-5",
    image: "/tokens.png",
    alt: "Total tokens processed and a breakdown by provider and model",
    benefit: "Compare token counts by model, from today to your full history.",
  },
];

export default function Product() {
  const [active, setActive] = useState(views[0]);

  return (
    <section id="product" aria-labelledby="product-title" className={styles.product}>
      <div className={styles.copy}>
        <h2 id="product-title">Your usage,<br />at a glance.</h2>
        <div className={styles.switcher} style={{"--tab": views.indexOf(active)}} role="group" aria-label="Usage view">
          {views.map(view => (
            <button
              key={view.name}
              type="button"
              aria-pressed={active === view}
              onClick={() => setActive(view)}
            >
              <svg width="18" height="18" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
                <path d={view.icon}/>
              </svg>
              {view.name}
            </button>
          ))}
        </div>
        <div className={styles.benefits} aria-live="polite">
          {views.map(view => (
            <p key={view.name} aria-hidden={active !== view}>{view.benefit}</p>
          ))}
        </div>
      </div>
      <div className={styles.preview}>
        <svg className={styles.rays} viewBox="0 0 720 720" aria-hidden="true">
          <circle cx="360" cy="360" r="280" fill="#ff590f"/>
          <g stroke="currentColor" strokeWidth="1">
            {Array.from({length:48}, (_,i) => (
              <path key={i} transform={`rotate(${i*7.5} 360 360)`}
                d={`M360 90V${i % 3 === 0 ? 4 : 38}`}/>
            ))}
          </g>
        </svg>
        <div className={styles.menuBar} role="img" aria-label="Allot in the Mac menu bar, above its open usage panel">
          <div className={styles.leftControls}>
            <img src="/menubar/mac-system.png" alt=""/>
          </div>
          <div className={styles.mark}>
            <img src="/menubar/allot-item.png" alt=""/>
          </div>
          <div className={styles.rightControls}>
            <img src="/menubar/mac-status.png" alt=""/>
          </div>
          <img className={styles.clock} src="/menubar/mac-hour.png" alt=""/>
        </div>
        <div className={styles.panel}>
          {views.map(view => (
            <img key={view.name} src={view.image} alt={view.alt}
              aria-hidden={active !== view} fetchPriority="low" />
          ))}
          <div className={styles.tabs} role="group" aria-label="Menu bar preview">
            {[views[1], views[2], views[0]].map(view => (
              <button type="button" key={view.name} aria-label={`Preview ${view.name}`}
                aria-pressed={active === view} onClick={() => setActive(view)}/>
            ))}
          </div>
          <button type="button" className={styles.cycle} aria-label="Show next usage view"
            onClick={() => setActive(views[(views.indexOf(active) + 1) % views.length])}/>
        </div>
      </div>
    </section>
  );
}
