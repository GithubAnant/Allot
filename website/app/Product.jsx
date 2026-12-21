"use client";

import { useState } from "react";
import Preview from "./Preview";
import styles from "./Product.module.css";

const views = [
  {
    name: "Cost",
    benefit: "Compare estimated API costs across providers and individual models.",
  },
  {
    name: "Tokens",
    benefit: "Compare token counts by model, from today to your full history.",
  },
  {
    name: "Limits",
    benefit: "See how much you have left on each plan and when each limit resets.",
  },
];

export default function Product({children}) {
  const [active, setActive] = useState(views[2]);
  const [open, setOpen] = useState(true);

  return (
    <section id="product" aria-labelledby="product-title" className={styles.product}>
      <div className={styles.copy}>
        <h1 id="product-title">Your usage, at a glance.</h1>
        {children}
      </div>
      <Preview active={active} views={views} onChange={setActive} open={open} setOpen={setOpen}/>
      <div className={styles.benefits} aria-live="polite">
        {views.map(view => (
          <p key={view.name} aria-hidden={active !== view}>{view.benefit}</p>
        ))}
      </div>
    </section>
  );
}
