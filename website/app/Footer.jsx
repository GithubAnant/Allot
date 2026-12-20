import Skyline from "./Skyline";
import ScrollScene from "./ScrollScene";
import { AppleIcon, GitHubIcon } from "./BrandIcon";
import styles from "./Footer.module.css";

const repo = "https://github.com/GithubAnant/Allot";

export default function Footer() {
  return <footer className={styles.footer}>
    <ScrollScene className="journey">
      <section className="sky">
        <Skyline/>
        <div className="intro">
          <h2><span>Know</span> <span>what’s</span> <span>left.</span></h2>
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
      </section>
    </ScrollScene>
  </footer>;
}
