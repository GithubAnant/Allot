import { AppleIcon, GitHubIcon } from "./BrandIcon";
import styles from "./Footer.module.css";

const repo = "https://github.com/GithubAnant/Allot";

export default function Footer() {
  return <footer className={styles.footer}>
    <div className={styles.scene}>
      <img loading="lazy" decoding="async" className={styles.art} src="/horizon.webp" width="2172" height="724" alt=""/>
      <div className={styles.copy}>
        <a href="#top" className={styles.name}>Allot</a>
        <a href={repo + "/releases/latest/download/Allot.zip"} className="cta download">
          <AppleIcon/>Download for Mac
        </a>
      </div>
    </div>
    <nav aria-label="Allot links">
      <a href={repo}><GitHubIcon/>GitHub</a>
      <a href={repo + "/releases"}>Releases</a>
      <a href={repo + "/issues"}>Support</a>
      <a href="#top" aria-label="Back to top" className={styles.up}>Back to top
        <svg width="17" height="17" fill="none" stroke="currentColor" strokeWidth="1.8" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 21V3m-8 8 8-8 8 8"/></svg>
      </a>
    </nav>
  </footer>;
}
