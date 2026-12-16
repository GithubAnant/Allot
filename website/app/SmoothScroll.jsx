"use client";

import { useEffect } from "react";
import Lenis from "lenis";

export default function SmoothScroll() {
  useEffect(() => {
    const motion = matchMedia("(prefers-reduced-motion: no-preference)");
    let scroll, frame;

    function tick(time) {
      scroll.raf(time);
      frame = scroll.isScrolling === "smooth" ? requestAnimationFrame(tick) : 0;
    }

    function stop() {
      cancelAnimationFrame(frame);
      frame = 0;
      scroll?.destroy();
    }

    function configure() {
      stop();
      if (!motion.matches) return;
      scroll = new Lenis({ lerp: 0.115 });
      // Prime the clock after idle. Touch and anchor navigation stay native.
      scroll.on("virtual-scroll", ({ event }) => {
        if (frame || event.type !== "wheel" || event.ctrlKey) return;
        scroll.raf(performance.now());
        frame = requestAnimationFrame(tick);
      });
    }

    configure();
    motion.addEventListener("change", configure);
    return () => {
      motion.removeEventListener("change", configure);
      stop();
    };
  }, []);
  return null;
}
