"use client";

import { useState } from "react";
import { AppleIcon } from "./BrandIcon";
import styles from "./Install.module.css";

const download = "https://github.com/GithubAnant/Allot/releases/latest/download/Allot.zip";
const command = "xattr -dr com.apple.quarantine /Applications/Allot.app";

export default function Install() {
  const [label, setLabel] = useState("Copy");

  async function copyCommand() {
    try {
      await navigator.clipboard.writeText(command);
      setLabel("Copied");
    } catch {
      setLabel("Select and copy manually");
    }
  }

  return (
    <section id="install" className={styles.install} aria-labelledby="install-title">
      <div>
        <h2 id="install-title">Install Allot<span>.</span></h2>
        <a className="cta download" href={download}>
          <AppleIcon/> Download for Mac
        </a>
        <p className={styles.platform}>Free · macOS 14+ · Apple silicon &amp; Intel</p>
      </div>
      <div className={styles.instructions}>
        <ol>
          <li>Check the ZIP’s SHA-256 against <a href={download + ".sha256"}>Allot.zip.sha256</a>. Stop if they differ.</li>
          <li>Unzip Allot.zip, drag Allot.app to <strong>/Applications</strong>, then open it.</li>
          <li>If macOS can’t verify the developer, go to System Settings → Privacy &amp; Security and click <strong>Open Anyway</strong>.</li>
        </ol>
        <p>Only open trusted, verified builds. Never bypass a malware warning.</p>
        <details onToggle={() => setLabel("Copy")}>
          <summary>Manual setup in Terminal (optional)</summary>
          <p>This removes quarantine from Allot. Use only after verifying the checksum.</p>
          <div className={styles.command}>
            <code>{command}</code>
            <button type="button" onClick={copyCommand} aria-live="polite">{label}</button>
          </div>
        </details>
      </div>
    </section>
  );
}
