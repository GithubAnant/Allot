"use client";

import { useEffect, useRef, useState } from "react";
import styles from "./Install.module.css";

const command = "xattr -dr com.apple.quarantine /Applications/Allot.app";

export default function Install() {
  const [open, setOpen] = useState(false);
  const [status, setStatus] = useState("Copy command");
  const [showHelp, setShowHelp] = useState(false);
  const help = useRef(null);

  useEffect(() => {
    if (!showHelp) return;
    function dismiss(event) {
      if (event.key === "Escape" || (event.type === "pointerdown" && !help.current?.contains(event.target))) {
        setShowHelp(false);
      }
    }
    document.addEventListener("keydown", dismiss);
    document.addEventListener("pointerdown", dismiss);
    return () => {
      document.removeEventListener("keydown", dismiss);
      document.removeEventListener("pointerdown", dismiss);
    };
  }, [showHelp]);

  async function copy() {
    try {
      await navigator.clipboard.writeText(command);
      setStatus("Copied");
    } catch {
      setStatus("Select the command and copy manually");
    }
    setTimeout(() => setStatus("Copy command"), 2500);
  }

  return <div id="install" className={styles.install}>
    <button type="button" className={styles.toggle} aria-expanded={open} aria-controls="install-steps"
      onClick={() => setOpen(!open)}>
      Mac won’t open Allot?
      <svg width="14" height="14" viewBox="0 0 16 16" fill="none" aria-hidden="true">
        <path d="m3 6 5 5 5-5" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round"/>
      </svg>
    </button>
    <div id="install-steps" className={styles.panel} hidden={!open}>
      <div className={styles.hint}>
        <div ref={help} className={styles.help}
          onPointerLeave={event => { if (event.pointerType === "mouse") setShowHelp(false); }}>
          <span>After verifying the download</span>
          <button type="button" aria-label="Why run this command?" aria-expanded={showHelp}
            aria-describedby="quarantine-help"
            onPointerEnter={event => { if (event.pointerType === "mouse") setShowHelp(true); }}
            onFocus={event => { if (event.target.matches(":focus-visible")) setShowHelp(true); }}
            onBlur={() => setShowHelp(false)}
            onClick={event => setShowHelp(event.nativeEvent.pointerType === "mouse" || !showHelp)}><span>?</span></button>
          <span role="tooltip" id="quarantine-help" hidden={!showHelp}>
            Apple hasn’t verified Allot, so your Mac may block it on first launch.
            This command tells macOS to skip its first-open check for Allot.
            Skip it if Allot opens normally. Verify the download first and never bypass a malware warning.
          </span>
        </div>
        <a href="#setup">Install help</a>
      </div>
      <div className={styles.command}>
        <code>{command}</code>
        <button type="button" onClick={copy} aria-label={status} title={status}>
          <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
            {status === "Copied" ? <path d="m5 12 4 4L19 6"/> : <><rect x="8" y="8" width="13" height="13" rx="3"/><path d="M15 5V4a1 1 0 0 0-1-1H6a3 3 0 0 0-3 3v8a1 1 0 0 0 1 1h1"/></>}
          </svg>
        </button>
      </div>
      {status.startsWith("Select") && <span role="status">{status}</span>}
    </div>
  </div>;
}
