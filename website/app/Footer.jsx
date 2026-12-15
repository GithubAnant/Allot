import { AppleIcon, GitHubIcon } from "./BrandIcon";
import styles from "./Footer.module.css";

const repo = "https://github.com/GithubAnant/Allot";

function Horizon() {
  return <svg className={styles.art} viewBox="0 0 1440 420" fill="none" aria-hidden="true">
    <circle cx="1130" cy="253" r="185" fill="#ff6a21"/>
    <g transform="rotate(-18 1130 245)" stroke="#fff3db" strokeWidth="1.2">
      <ellipse cx="1130" cy="245" rx="314" ry="65"/>
      <circle cx="886" cy="204" r="9" fill="#939ffc"/>
    </g>
    {[[780,97],[880,207],[1354,70],[732,265],[932,57],[1400,179]].map(([x,y]) =>
      <path key={x} transform={`translate(${x} ${y})`} fill="#fff9ee" d="M0-10Q1 0 8 0Q1 0 0 10Q-1 0-8 0Q-1 0 0-10"/>)}
    <path fill="#34355d" d="M0 317C325 257 546 439 879 295S1250 333 1440 174V420H0Z"/>
    <g stroke="#969fe9" strokeWidth="1.1">
      {Array.from({length:17}, (_,i) => {
        const t = (i / 16) ** 1.55;
        const y = n => n + (420 - n) * t;
        return <path key={i} d={`M0 ${y(317)}C325 ${y(257)} 546 ${y(439)} 879 ${y(295)}S1250 ${y(333)} 1440 ${y(174)}`}/>;
      })}
    </g>
  </svg>;
}

export default function Footer() {
  return <footer className={styles.footer}>
    <div className={styles.scene}>
      <Horizon/>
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
