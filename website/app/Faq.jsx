"use client";

import { useEffect, useState } from "react";
import Footer from "./Footer";
import styles from "./Faq.module.css";

const repo = "https://github.com/GithubAnant/Allot";
const questions = [
  ["How do I install Allot?", <>Check the <a href={repo + "/releases/latest/download/Allot.zip.sha256"}>ZIP checksum</a>, unzip Allot and drag it to Applications. If macOS can’t verify the developer, go to Privacy &amp; Security → Open Anyway. Never bypass a malware warning.</>],
  ["Which tools work?", "Claude Code, Codex, Cursor, Antigravity IDE and OpenCode. Go limits require an active plan."],
  ["Multiple accounts?", "Yes. Add Claude or Codex logins in Accounts to see each one separately."],
  ["Is cost my actual bill?", "No. Allot estimates cost using API prices and provider reports."],
  ["Is my usage private?", "History stays on your Mac. Allot checks limits with providers without sending prompts."],
  ["How do I update?", "Allot checks automatically and asks before installing. Or choose Accounts → Check for Updates."],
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
