"use client";

import { useState } from "react";
import Preview from "./Preview";
import styles from "./Product.module.css";

const views = [
  {
    name: "Cost",
    icon: "M12 2v20m4-15H10a2.5 2.5 0 0 0 0 5h4a2.5 2.5 0 0 1 0 5H7",
    benefit: "Compare estimated API costs across providers and individual models.",
  },
  {
    name: "Tokens",
    icon: "m2 7 10-5 10 5-10 5L2 7Zm0 5 10 5 10-5M2 17l10 5 10-5",
    benefit: "Compare token counts by model, from today to your full history.",
  },
  {
    name: "Limits",
    icon: "M3 18a10 10 0 1 1 18 0H3Zm9-4 5-6",
    benefit: "See how much you have left on each plan and when each limit resets.",
  },
];

export default function Product({children}) {
  const [active, setActive] = useState(views[2]);
  const [open, setOpen] = useState(true);
  function show(view) { setOpen(true); setActive(view); }

  return (
    <section id="product" aria-labelledby="product-title" className={styles.product}>
      <div className={styles.copy}>
        <h1 id="product-title">Your usage, at a glance.</h1>
        {children}
        <div className={styles.switcher} style={{"--tab": views.indexOf(active)}} role="group" aria-label="Usage view">
          {views.map(view => (
            <button
              key={view.name}
              type="button"
              aria-pressed={active === view}
              onClick={() => show(view)}
            >
              <svg width="18" height="18" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
                <path d={view.icon}/>
              </svg>
              {view.name}
            </button>
          ))}
        </div>
      </div>
      <Preview active={active} views={views} onChange={show} open={open} setOpen={setOpen}/>
      <div className={styles.benefits} aria-live="polite">
        {views.map(view => (
          <p key={view.name} aria-hidden={active !== view}>{view.benefit}</p>
        ))}
      </div>
    </section>
  );
}
