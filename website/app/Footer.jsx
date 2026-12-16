import { AppleIcon, GitHubIcon } from "./BrandIcon";
import styles from "./Footer.module.css";

const repo = "https://github.com/GithubAnant/Allot";

export default function Footer() {
  return <footer className={styles.footer}>
    <img loading="lazy" decoding="async" className={styles.art} src="/horizon.webp" width="2172" height="724" alt=""/>
    <div className={styles.copy}>
      <h2>Your limits,<br/>one click away.</h2>
      <a href={repo + "/releases/latest/download/Allot.zip"} className="cta download">
        <AppleIcon/>Download for Mac
      </a>
    </div>
    <nav aria-label="Allot links">
      <span>Allot</span>
      <a href={repo}><GitHubIcon/>GitHub</a>
      <a href={repo + "/releases"}>Releases</a>
      <a href={repo + "/issues"}>Support</a>
    </nav>
  </footer>;
}
