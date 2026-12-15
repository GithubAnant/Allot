"use client";

import { useEffect, useRef } from "react";

// Only the pinned scene needs scroll samples. Keep scroll work out of React.
export default function ScrollScene({ children, className }) {
  const ref = useRef(null);
  useEffect(() => {
    const root = ref.current;
    const reduce = matchMedia("(prefers-reduced-motion: reduce)");
    let frame = 0, active = false;
    function draw() {
      frame = 0;
      const rect = root.getBoundingClientRect();
      const distance = rect.height - root.firstElementChild.offsetHeight;
      const progress = distance > 0 ? Math.min(1, Math.max(0, -rect.top / distance)) : 0;
      const value = reduce.matches ? 0 : progress;
      root.style.setProperty("--progress", value.toFixed(4));
      root.toggleAttribute("data-past", value > .57);
    }
    function schedule() {
      if (!frame && active) frame = requestAnimationFrame(draw);
    }
    const observer = new IntersectionObserver(([entry]) => {
      active = entry.isIntersecting;
      if (active) {
        window.addEventListener("scroll", schedule, { passive: true });
        schedule();
      } else {
        window.removeEventListener("scroll", schedule);
      }
    }, {rootMargin: "25% 0px"});
    observer.observe(root);
    window.addEventListener("resize", schedule);
    reduce.addEventListener("change", schedule);
    return () => {
      observer.disconnect();
      cancelAnimationFrame(frame);
      window.removeEventListener("scroll", schedule);
      window.removeEventListener("resize", schedule);
      reduce.removeEventListener("change", schedule);
    };
  }, []);
  return <div ref={ref} className={className}>{children}</div>;
}
