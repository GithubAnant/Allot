"use client";

import { useState } from "react";
import styles from "./Install.module.css";

const command = "xattr -dr com.apple.quarantine /Applications/Allot.app";

export default function Install() {
  const [status, setStatus] = useState("Copy command");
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
    <div className={styles.hint}>
      <span>Remove quarantine only after verifying Allot.</span>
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
  </div>;
}
