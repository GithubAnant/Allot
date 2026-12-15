import styles from "./Faq.module.css";

const questions = [
  ["Do I need T3 Code?", "No. Allot picks up existing sign-ins from the Claude Code and Codex command-line tools and the Cursor app. Cursor’s live limits work on their own. Its cost and token history requires T3 Code."],
  ["Can I track multiple accounts?", "Yes. Open Accounts to add another Claude or Codex sign-in. Each account gets its own usage bar and reset time when available."],
  ["Is the cost shown what I’ll pay?", "No. Allot estimates what the same tokens would cost at API rates. Your subscription price stays separate."],
  ["Does my usage data leave my Mac?", "Allot reads usage history locally and contacts each provider to check your limits. It collects no telemetry and sends no prompts to check usage."],
  ["How do updates work?", "Sparkle checks GitHub for new releases automatically and asks before installing. To check manually, open Accounts and choose Check for Updates."],
];

export default function Faq() {
  return (
    <>
      <section className={styles.faq} id="faq" aria-labelledby="faq-title">
        <h2 id="faq-title">Frequently asked<br />questions</h2>
        <div>
          {questions.map(([question, answer]) => (
            <details key={question} name="allot-faq">
              <summary>{question}<span aria-hidden="true" /></summary>
              <p>{answer}</p>
            </details>
          ))}
        </div>
      </section>
      <footer className={styles.footer}>
        <strong>Allot</strong>
        <nav aria-label="Project and provider status">
          <a href="https://github.com/GithubAnant/Allot">GitHub</a>
          <a href="https://status.claude.com/">Claude status</a>
          <a href="https://status.openai.com/">OpenAI status</a>
          <a href="https://status.cursor.com/">Cursor status</a>
        </nav>
      </footer>
    </>
  );
}
