import s from "./MacDesktop.module.css";

// Apple and GitHub paths from Simple Icons 16.41.0 (CC0).
function AppleIcon() {
  return <svg aria-hidden="true" width="14" height="14" viewBox="0 0 24 24" fill="currentColor"><path d="M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701"/></svg>;
}
export default function MacDesktop({open, toggle, icon, name, wallpaper, children}) {
  return <div className={s.desktop} onKeyDown={event => {
    if (event.key === "Escape" && open) toggle();
  }}>
    <img className={s.wallpaper} src={wallpaper} alt="" />
    <div className={s.menubar}>
    <div className={s.finder} aria-hidden="true">
      <AppleIcon/><b>Finder</b>{["File","Edit","View","Go","Window","Help"].map(item => <span key={item}>{item}</span>)}
    </div>
    <button type="button" aria-label={name+" menu bar icon"} aria-expanded={open} onClick={toggle}>
      {icon}
    </button>
    <div className={s.status} aria-hidden="true">
      <svg width="26" viewBox="0 0 26 14" fill="none" stroke="currentColor"><rect x=".8" y="1" width="22" height="12" rx="3.3" opacity=".7"/><path d="M24.4 5q2 2 0 4" opacity=".75"/><rect x="2.4" y="2.6" width="17" height="8.8" rx="1.7" fill="currentColor" stroke="none"/></svg>
      <svg width="19" viewBox="0 0 20 16" fill="currentColor"><path d="M0 4Q10-4 20 4l-2.1 2.4Q10 .2 2.1 6.4ZM3.4 8Q10 2.8 16.6 8l-2.1 2.4Q10 7 5.5 10.4ZM6.9 12Q10 9.5 13.1 12L10 15.6Z"/></svg>
      <svg width="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" strokeWidth="1.75" strokeLinecap="round"><circle cx="6.5" cy="6.5" r="5.3"/><path d="m10.5 10.5 4.2 4.2"/></svg>
      <svg width="17" viewBox="0 0 18 16" fill="currentColor" fillRule="evenodd"><path d="M4 1h10a3 3 0 0 1 0 6H4a3 3 0 0 1 0-6m0 1.4a1.6 1.6 0 1 0 .01 0M4 9h10a3 3 0 0 1 0 6H4a3 3 0 0 1 0-6m10 1.4a1.6 1.6 0 1 0 .01 0"/></svg>
      <i className={s.siri}/>
      <time><span>Mon Jun 8&nbsp;&nbsp;</span>9:41 AM</time>
    </div>
    </div>
    <div className={s.popover} aria-hidden={!open} inert={!open}>{children}</div>
  </div>;
}
