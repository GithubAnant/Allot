import SmoothScroll from "./SmoothScroll";
import Install from "./Install";
import Details from "./Details";
import { AppleIcon, GitHubIcon } from "./BrandIcon";
import ScrollScene from "./ScrollScene";
import Skyline from "./Skyline";

const repo = "https://github.com/GithubAnant/Allot";
const tilts = { Claude: -4, Codex: 3, Cursor: -2.5, Antigravity: 2, OpenCode: -3 };
const line = "See what’s left in Claude, Codex, Cursor, Antigravity and OpenCode right from your Mac’s menu bar.".split(" ");

export default function Home() {
  return <main id="top">
    <SmoothScroll/>
    <ScrollScene className="journey">
      <section className="sky" aria-label="Allot for Mac">
        <Skyline/>
        <div className="wordmark">
          <svg width="38" height="32" viewBox="0 0 100 100" fill="currentColor" aria-hidden="true"><path d="M2 80Q0 79 0 76V72Q0 65 8 63C29 59 35 50 44 35C49 26 51 20 56 20C61 20 65 26 69 33Q74 42 82 42H98Q100 42 100 44V78Q100 81 97 80C70 62 38 62 2 80Z"/></svg>
          Allot
        </div>
        <div className="intro">
          <h1><span>Know</span> <span>what’s</span> <span>left.</span></h1>
          <div className="heroActions">
            <p>Check your AI limits from the menu bar.</p>
            <div className="actions">
              <a className="cta download" href={repo + "/releases/latest/download/Allot.zip"}><AppleIcon/>Download for Mac</a>
              <a className="cta github" href={repo}><GitHubIcon/>GitHub</a>
            </div>
            <Install/>
          </div>
        </div>
        <div className="curtain" aria-hidden="true"/>
      </section>
    </ScrollScene>
    <ScrollScene className="story">
      <section aria-label="Supported tools">
        <p>{line.map((word, i) => {
          const name = word.replace(",", "");
          const tilt = tilts[name];
          return <span className={tilt ? "providerWord" : undefined} key={i} style={{"--word": i / line.length}}>
            {tilt ? <><strong className="provider" style={{rotate: `${tilt}deg`}}>
              <img src={`/providers/${name.toLowerCase()}.png`} alt=""/>
              {name}
            </strong>{word.slice(name.length)}</> : word + " "}
          </span>;
        })}</p>
        <a className="cta" href="#product">Try the preview <span aria-hidden="true">↓</span></a>
      </section>
    </ScrollScene>
    <Details/>
  </main>;
}
