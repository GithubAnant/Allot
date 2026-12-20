import "@fontsource-variable/newsreader/index.css";
import "@fontsource-variable/inter/index.css";
import "./site.css";

export const metadata = {
  title: "Allot — Know what’s left.",
  description: "See Claude, Codex and Cursor limits, reset times, token counts and estimated costs in your Mac menu bar.",
  icons: { icon: "/app-icon.png" },
  openGraph: { images: [{url:"/allot-preview.png", width:1200, height:630, alt:"Allot showing AI limits in the Mac menu bar"}] },
  metadataBase: new URL("https://allot.anants.studio")
};

export default function Layout({ children }) {
  return <html lang="en"><body>{children}</body></html>;
}
