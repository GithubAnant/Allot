import Install from "./Install";
import Details from "./Details";
import { AppleIcon, GitHubIcon } from "./BrandIcon";

const repo = "https://github.com/GithubAnant/Allot";

export default function Home() {
  return <main id="top">
    <section className="journey" aria-label="Allot for Mac">
      <div className="sky">
        <div className="world">
          <img fetchPriority="high" className="scene" width="1672" height="941" src="/sky.webp" alt="" />
          <svg className="lights" viewBox="0 0 1672 941" aria-hidden="true">
            <path className="signal" d="M1236 581L1247 570 1252 571 1257 569 1273 550 1284 557 1300 538 1311 544 1337 513 1350 522 1361 509 1366 497 1373 497 1403 458" fill="none" stroke="#ffda93" strokeWidth="3" pathLength="1"/>
            <g fill="#fff7db">
              {[[875,99],[744,312],[1048,121],[1372,51],[433,92],[940,223],[1168,270],[823,397]].map(([x,y],i)=>
                <g key={x} transform={`translate(${x} ${y})`}><path className="glint" style={{animationDelay:`-${i*.48}s`}} d="M0-9 Q1 0 7 0 Q1 0 0 9 Q-1 0-7 0 Q-1 0 0-9"/></g>)}
            </g>
          </svg>
        </div>
        <div className="intro">
          <div className="wordmark">
            <svg width="38" height="32" viewBox="0 0 100 100" fill="currentColor" aria-hidden="true"><path d="M2 80Q0 79 0 76V72Q0 65 8 63C29 59 35 50 44 35C49 26 51 20 56 20C61 20 65 26 69 33Q74 42 82 42H98Q100 42 100 44V78Q100 81 97 80C70 62 38 62 2 80Z"/></svg>
            Allot
          </div>
          <h1><span>Know</span> <span>what’s</span> <span>left.</span></h1>
          <p>AI usage in your Mac’s menu bar.<br/>Track limits for Claude, Codex and Cursor.</p>
          <div className="actions">
            <a className="cta download" href={repo + "/releases/latest/download/Allot.zip"}><AppleIcon/>Download for Mac</a>
            <a className="cta github" href={repo}><GitHubIcon/>GitHub</a>
          </div>
          <Install/>
        </div>
      </div>
    </section>
    <Details/>
  </main>;
}
