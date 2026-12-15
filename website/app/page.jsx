import Details from "./Details";

const repo = "https://github.com/GithubAnant/Allot";
export default function Home() {
  return <>
    <header className="mast">
      <a className="brand" href="#" aria-label="Allot home">
        <svg width="43" height="38" viewBox="0 0 100 100" aria-hidden="true"><path fill="#ff4f00" d="M2 80Q0 79 0 76V72Q0 65 8 63C29 59 35 50 44 35C49 26 51 20 56 20C61 20 65 26 69 33Q74 42 82 42H98Q100 42 100 44V78Q100 81 97 80C70 62 38 62 2 80Z"/></svg>Allot
      </a>
      <nav><a href="#product">Overview</a><a href="#install">Install</a><a href="#faq">FAQ</a></nav>
      <a className="navButton" href={repo}>GitHub <span>↗</span></a>
    </header>
    <main>
      <section className="sky">
        <img fetchPriority="high" className="scene" src="/sky.webp" alt="" />
        <div className="intro">
          <div className="specs">macOS 14+ <i/> Apple Silicon &amp; Intel <i/> Free</div>
          <h1>Know what’s left.</h1>
          <p>Claude, Codex and Cursor usage,<br/>one click from your Mac’s menu bar.</p>
          <div className="actions">
            <a href={repo + "/releases/latest/download/Allot.zip"}>Download for Mac <span>↓</span></a>
            <a href={repo}>GitHub <span>↗</span></a>
          </div>
        </div>
      </section>
      <Details/>
    </main>
  </>;
}
