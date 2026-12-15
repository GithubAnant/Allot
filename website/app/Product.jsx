"use client";

import { useState } from "react";
import styles from "./Product.module.css";

const views = [
  {
    name: "Limits",
    image: "/limits.png",
    alt: "Remaining allowances and reset times for Codex, Claude and Cursor",
    benefit: "See what’s left on each plan and when it resets before you start your next session.",
  },
  {
    name: "Cost",
    image: "/cost.png",
    alt: "Estimated API costs by provider and model over 30 days",
    benefit: "Compare estimated API costs by provider and model to see where your budget goes.",
  },
  {
    name: "Tokens",
    image: "/tokens.png",
    alt: "Total tokens processed and a breakdown by provider and model",
    benefit: "Find which models use the most tokens across a day, a week or a longer stretch.",
  },
];

export default function Product() {
  const [active, setActive] = useState(views[0]);

  return (
    <section id="product" aria-labelledby="product-title" className={styles.product}>
      <div className={styles.copy}>
        <h2 id="product-title">Your usage,<br />at a glance.</h2>
        <div className={styles.switcher} role="group" aria-label="Usage view">
          {views.map(view => (
            <button
              key={view.name}
              type="button"
              aria-pressed={active === view}
              onClick={() => setActive(view)}
            >
              {view.name}
            </button>
          ))}
        </div>
        <p aria-live="polite">{active.benefit}</p>
      </div>
      <div className={styles.preview}>
        {views.map(view => (
          <img key={view.name} src={view.image} alt={view.alt}
            aria-hidden={active !== view} loading="lazy" />
        ))}
      </div>
    </section>
  );
}
