import { useId } from "react";
import s from "./MacDesktop.module.css";

// Apple and GitHub paths from Simple Icons 16.41.0 (CC0).
function AppleIcon() {
  return <svg aria-hidden="true" width="14" height="14" viewBox="0 0 24 24" fill="currentColor"><path d="M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701"/></svg>;
}
export default function MacDesktop({open, toggle, icon, name, wallpaper, children}) {
  const orb = useId();
  return <div className={s.desktop} onKeyDown={event => {
    if (event.key === "Escape" && open) toggle();
  }}>
    <img className={s.wallpaper} src={wallpaper} alt="" />
    <div className={s.stage}>
      <div className={s.menubar}>
        <div className={s.finder} aria-hidden="true">
          <AppleIcon/><b>Finder</b><span>File</span><span>Edit</span><span>View</span><span>Go</span><span>Window</span><span>Help</span>
        </div>
        <button type="button" aria-label={name+" menu bar icon"} aria-expanded={open} onClick={toggle}>
          {icon}
        </button>
        {/* Coordinates measured on Tide's 2400 × 1500 desktop. */}
        <div className={s.status} aria-hidden="true">
          <svg viewBox="0 0 450 72" fill="currentColor">
            <g className={s.extras}>
              <circle cx="48" cy="36" r="12.3" fill="none" stroke="currentColor" strokeWidth="2.2"/>
              <path d="M44 30.5Q44 30 45 30.5L53 35.4Q54 36 53 36.6L45 41.5Q44 42 44 41.5Z"/>
              <path d="m99 30 12 10-6 6V25l6 6-12 10" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinejoin="round" strokeLinecap="round"/>
            </g>
            <rect x="150" y="28" width="32" height="15" rx="4" fill="none" stroke="currentColor" strokeWidth="2"/>
            <rect x="153" y="31" width="26" height="9" rx="2"/>
            <path d="M185 32q5 3.5 0 7Z"/>
            <path d="M227 32Q241 19 255 32l-3 3.2q-11-10-22 0Zm5 5.5q9-8.5 18 0l-3 3.2q-6-5.5-12 0Zm5.1 5.4q3.9-3.8 7.8 0L241 47Z"/>
            <g stroke="currentColor" strokeWidth="2.2" fill="none">
              <circle cx="304" cy="34" r="8"/><path d="m310 40 6 6" strokeLinecap="round"/>
            </g>
            <rect x="358" y="25" width="21" height="9" rx="4.5" fill="none" stroke="currentColor" strokeWidth="1.8"/>
            <circle cx="363" cy="29.5" r="3"/>
            <path fillRule="evenodd" d="M363 37h11a5 5 0 0 1 0 10h-11a5 5 0 0 1 0-10m11 2a3 3 0 1 0 .01 0"/>
            <g transform="translate(432 36)">
              <defs><linearGradient id={orb} x1="0" y1="1" x2=".45" y2="0">
                <stop stopColor="#3ef1fc"/><stop offset=".45" stopColor="#9b6eff"/>
                <stop offset=".75" stopColor="#fc4e91"/><stop offset="1" stopColor="#ffb13d"/>
              </linearGradient></defs>
              <circle r="14" fill={`url(#${orb})`}/>
              <path d="M-9 0C-9-12 8 10 9 0S-7-12-9 0 10 11 9 0" fill="none" stroke="white" strokeWidth="1.6"/>
            </g>
          </svg>
          <time>Tue 8 Dec  2:57 PM</time>
        </div>
      </div>
      <div className={s.popover} aria-hidden={!open} inert={!open}>{children}</div>
    </div>
  </div>;
}
