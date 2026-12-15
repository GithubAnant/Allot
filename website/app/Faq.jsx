"use client";

import { useEffect, useState } from "react";
import Footer from "./Footer";
import styles from "./Faq.module.css";

const repo = "https://github.com/GithubAnant/Allot";
const questions = [
  ["How do I open Allot on my Mac?", <>Verify the ZIP against <a href={repo + "/releases/latest/download/Allot.zip.sha256"}>its SHA-256 checksum</a>. Unzip it, move Allot to Applications and open it. If macOS can’t verify the developer, choose Privacy &amp; Security → Open Anyway. The optional Terminal command removes quarantine for Allot only. Never bypass a malware warning. Look for Allot in your menu bar.</>],
  ["Which tools can I connect?", "Allot finds your Claude Code and Codex command-line sign-ins and your active Cursor account. Cursor limits work directly. Cursor cost and token totals require imported history."],
  ["Can I track multiple accounts?", "Yes. Open Accounts to add another Claude or Codex sign-in. Each account gets its own usage bar and reset time when available."],
  ["How does Allot estimate cost?", "Allot applies each model’s API rates to your token counts. Your actual subscription bill can differ."],
  ["Does my usage data leave my Mac?", "Allot reads usage history locally and contacts each provider to check your limits. It collects no telemetry and sends no prompts to check usage."],
  ["How do updates work?", "Sparkle checks GitHub for new releases automatically and asks before installing. To check manually, open Accounts and choose Check for Updates."],
];

export default function Faq() {
  const [open, setOpen] = useState(null);
  useEffect(() => {
    function showSetup() { if (location.hash === "#setup") setOpen(0); }
    showSetup();
    window.addEventListener("hashchange", showSetup);
    return () => window.removeEventListener("hashchange", showSetup);
  }, []);
  return (
    <>
      <section className={styles.faq} id="faq" aria-labelledby="faq-title">
        <h2 id="faq-title">Frequently asked<br />questions</h2>
        <div className={styles.list}>
          {questions.map(([question, answer], index) => (
            <div key={question} id={index === 0 ? "setup" : undefined} className={styles.row}>
              <button type="button" aria-expanded={open === index} aria-controls={`answer-${index}`}
                onClick={() => setOpen(open === index ? null : index)}>
                <span className={styles.index} aria-hidden="true">{String(index + 1).padStart(2, "0")}</span>
                {question}
                <span className={styles.expand} aria-hidden="true"/>
              </button>
              <div className={styles.answer} id={`answer-${index}`} inert={open !== index}>
                <div><p>{answer}</p></div>
              </div>
            </div>
          ))}
        </div>
      </section>
      <Footer/>
    </>
  );
}
